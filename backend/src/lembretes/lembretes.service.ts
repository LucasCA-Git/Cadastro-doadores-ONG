import { ConflictException, Injectable, Logger, NotFoundException } from '@nestjs/common';
import { FrequenciaDoacao, Prisma, StatusLembrete } from '@prisma/client';
import { AuditService } from '../audit/audit.service';
import { UsuarioLogado } from '../auth/decorators';
import { somarFrequencia } from '../common/agenda';
import { PrismaService } from '../prisma/prisma.service';
import { WhatsappErro, WhatsappService } from '../whatsapp/whatsapp.service';

type Db = Prisma.TransactionClient | PrismaService;

const ROTULO_FREQUENCIA: Record<FrequenciaDoacao, string> = {
  UNICA: 'única',
  SEMANAL: 'semanal',
  MENSAL: 'mensal',
  TRIMESTRAL: 'trimestral',
  ANUAL: 'anual',
};

const MENSAGEM_PADRAO =
  'Olá, {{nome}}! Passando para lembrar da sua doação {{frequencia}} para a ' +
  'Missão Católica Santo Angelus. Sua ajuda é sustento para o corpo e para a alma. Deus abençoe!';

const pausa = (ms: number) => new Promise((r) => setTimeout(r, ms));

/**
 * Lembretes de doação recorrente.
 *
 * A contagem parte da última doação CONFIRMADA: João doou hoje e é semanal,
 * então o lembrete vence daqui a 7 dias. Se o admin aprovou o envio automático
 * do doador (`lembreteAutomatico`), o lembrete já nasce APROVADO e sai sozinho;
 * senão, fica AGUARDANDO_APROVACAO na fila do admin.
 */
@Injectable()
export class LembretesService {
  private readonly logger = new Logger(LembretesService.name);

  constructor(
    private readonly prisma: PrismaService,
    private readonly whatsapp: WhatsappService,
    private readonly audit: AuditService,
  ) {}

  /** Recalcula o próximo lembrete do doador (após doação, cancelamento ou troca de frequência). */
  async recalcular(doadorId: string, db: Db = this.prisma) {
    const doador = await db.doador.findUnique({
      where: { id: doadorId },
      select: { frequencia: true },
    });
    if (!doador) return null;

    const ultima = await db.doacao.findFirst({
      where: { doadorId, status: 'CONFIRMADA' },
      orderBy: { dataDoacao: 'desc' },
      select: { dataDoacao: true },
    });
    const proximo = ultima ? somarFrequencia(ultima.dataDoacao, doador.frequencia) : null;

    await db.doador.update({ where: { id: doadorId }, data: { proximoLembrete: proximo } });

    // Lembretes que ainda não saíram e venceram antes da nova contagem perderam o sentido
    // (o doador acabou de doar ou mudou de frequência).
    await db.lembreteDoacao.updateMany({
      where: {
        doadorId,
        status: { in: ['AGUARDANDO_APROVACAO', 'APROVADO'] },
        ...(proximo ? { dataPrevista: { lt: proximo } } : {}),
      },
      data: { status: 'IGNORADO', erro: 'Recontagem após nova doação ou mudança de frequência' },
    });
    return proximo;
  }

  /** Cria os lembretes vencidos e avança a próxima data de cada doador. */
  async gerarVencidos(agora = new Date()) {
    const doadores = await this.prisma.doador.findMany({
      where: {
        ativo: true,
        consentimentoWhatsapp: true,
        frequencia: { not: 'UNICA' },
        proximoLembrete: { lte: agora },
      },
    });

    let criados = 0;
    for (const d of doadores) {
      const automatico = d.lembreteAutomatico;
      const r = await this.prisma.lembreteDoacao.createMany({
        data: [
          {
            doadorId: d.id,
            dataPrevista: d.proximoLembrete!,
            frequencia: d.frequencia,
            status: automatico ? 'APROVADO' : 'AGUARDANDO_APROVACAO',
            aprovadoEm: automatico ? agora : null,
          },
        ],
        skipDuplicates: true,
      });
      criados += r.count;

      // Sem nova doação, o próximo lembrete é um período depois deste
      // (pulando períodos já passados, para não acumular mensagens).
      let proximo: Date | null = d.proximoLembrete!;
      while (proximo && proximo <= agora) proximo = somarFrequencia(proximo, d.frequencia);
      await this.prisma.doador.update({ where: { id: d.id }, data: { proximoLembrete: proximo } });
    }
    return criados;
  }

  /** Envia os lembretes aprovados pelo WhatsApp. */
  async enviarAprovados() {
    const intervalo = 1000 / this.whatsapp.mensagensPorSegundo;
    const template = process.env.WHATSAPP_TEMPLATE_LEMBRETE ?? 'lembrete_doacao';
    const modelo = process.env.LEMBRETE_MENSAGEM ?? MENSAGEM_PADRAO;
    let enviados = 0;

    const fila = await this.prisma.lembreteDoacao.findMany({
      where: { status: 'APROVADO' },
      include: { doador: { select: { nome: true, telefone: true, ativo: true, consentimentoWhatsapp: true } } },
      orderBy: { dataPrevista: 'asc' },
      take: 200,
    });

    for (const l of fila) {
      if (!l.doador.ativo || !l.doador.consentimentoWhatsapp) {
        await this.prisma.lembreteDoacao.update({
          where: { id: l.id },
          data: { status: 'IGNORADO', erro: 'Doador inativo ou sem autorização' },
        });
        continue;
      }
      const primeiroNome = l.doador.nome.trim().split(/\s+/)[0];
      const frequencia = ROTULO_FREQUENCIA[l.frequencia];
      try {
        const { messageId } = await this.whatsapp.enviarTemplate({
          telefone: l.doador.telefone,
          template,
          idioma: 'pt_BR',
          parametros: [primeiroNome, frequencia],
          textoPrevia: modelo
            .replace(/\{\{\s*nome\s*\}\}/gi, primeiroNome)
            .replace(/\{\{\s*frequencia\s*\}\}/gi, frequencia),
        });
        await this.prisma.lembreteDoacao.update({
          where: { id: l.id },
          data: { status: 'ENVIADO', waMessageId: messageId, enviadoEm: new Date(), erro: null },
        });
        enviados++;
      } catch (e) {
        // Erro temporário: continua APROVADO e sai na próxima rodada.
        const temporario = e instanceof WhatsappErro && e.temporario;
        await this.prisma.lembreteDoacao.update({
          where: { id: l.id },
          data: {
            status: temporario ? 'APROVADO' : 'FALHOU',
            erro: (e as Error).message.slice(0, 500),
          },
        });
      }
      await pausa(intervalo);
    }
    return enviados;
  }

  async processar(agora = new Date()) {
    const gerados = await this.gerarVencidos(agora);
    const enviados = await this.enviarAprovados();
    if (gerados || enviados) {
      this.logger.log(`Lembretes: ${gerados} gerados, ${enviados} enviados.`);
    }
    return { gerados, enviados };
  }

  listar(status?: string) {
    const filtro =
      status && status in StatusLembrete ? (status as StatusLembrete) : undefined;
    return this.prisma.lembreteDoacao.findMany({
      where: { status: filtro },
      include: {
        doador: {
          select: { id: true, nome: true, telefone: true, frequencia: true, lembreteAutomatico: true },
        },
      },
      orderBy: { dataPrevista: filtro === 'AGUARDANDO_APROVACAO' ? 'asc' : 'desc' },
      take: 300,
    });
  }

  async contarPendentes() {
    return this.prisma.lembreteDoacao.count({ where: { status: 'AGUARDANDO_APROVACAO' } });
  }

  async decidir(id: string, aprovar: boolean, u: UsuarioLogado) {
    const l = await this.prisma.lembreteDoacao.findUnique({ where: { id } });
    if (!l) throw new NotFoundException('Lembrete não encontrado.');
    if (l.status !== 'AGUARDANDO_APROVACAO') {
      throw new ConflictException('Este lembrete já foi decidido.');
    }
    const depois = await this.prisma.lembreteDoacao.update({
      where: { id },
      data: aprovar
        ? { status: 'APROVADO', aprovadoPorId: u.id, aprovadoEm: new Date() }
        : { status: 'IGNORADO', aprovadoPorId: u.id, aprovadoEm: new Date(), erro: 'Ignorado pelo admin' },
    });
    await this.audit.registrar({
      entidade: 'LembreteDoacao',
      entidadeId: id,
      acao: aprovar ? 'APROVAR' : 'IGNORAR',
      usuarioId: u.id,
      antes: l,
      depois,
    });
    if (aprovar) void this.enviarAprovados();
    return depois;
  }

  async aprovarTodos(u: UsuarioLogado) {
    const { count } = await this.prisma.lembreteDoacao.updateMany({
      where: { status: 'AGUARDANDO_APROVACAO' },
      data: { status: 'APROVADO', aprovadoPorId: u.id, aprovadoEm: new Date() },
    });
    await this.audit.registrar({
      entidade: 'LembreteDoacao',
      entidadeId: '*',
      acao: 'APROVAR_TODOS',
      usuarioId: u.id,
      depois: { aprovados: count },
    });
    void this.enviarAprovados();
    return { aprovados: count };
  }
}
