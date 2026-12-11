import {
  BadRequestException,
  ConflictException,
  Injectable,
  Logger,
  NotFoundException,
} from '@nestjs/common';
import { Evento, Prisma, StatusEnvio } from '@prisma/client';
import { AuditService } from '../audit/audit.service';
import { UsuarioLogado } from '../auth/decorators';
import { dataLocalIso, proximoEnvioEvento } from '../common/agenda';
import { num } from '../common/json';
import { PrismaService } from '../prisma/prisma.service';
import { WhatsappService } from '../whatsapp/whatsapp.service';
import { DisparoService, montarMensagem } from './disparo.service';
import { AtualizarEventoDto, CriarEventoDto } from './evento.dto';

@Injectable()
export class EventosService {
  private readonly logger = new Logger(EventosService.name);

  constructor(
    private readonly prisma: PrismaService,
    private readonly audit: AuditService,
    private readonly disparo: DisparoService,
    private readonly whatsapp: WhatsappService,
  ) {}

  listar() {
    return this.prisma.evento.findMany({
      orderBy: { dataEvento: 'desc' },
      include: { _count: { select: { envios: true, doacoes: true } } },
    });
  }

  async obter(id: string) {
    const evento = await this.prisma.evento.findUnique({ where: { id } });
    if (!evento) throw new NotFoundException('Evento não encontrado.');
    return evento;
  }

  /** Converte o DTO nos dados do Prisma e calcula o próximo envio automático. */
  private montarDados(
    dto: CriarEventoDto | AtualizarEventoDto,
    atual?: Evento,
  ): Prisma.EventoUncheckedUpdateInput {
    const { datasEnvio, dataEvento, ...resto } = dto;
    const dados: Prisma.EventoUncheckedUpdateInput = { ...resto };
    if (dataEvento) dados.dataEvento = new Date(dataEvento);
    if (datasEnvio) dados.datasEnvio = datasEnvio.map((d) => new Date(d));

    const agenda = {
      recorrencia: dto.recorrencia ?? atual?.recorrencia ?? 'NENHUMA',
      diaSemana: dto.diaSemana !== undefined ? dto.diaSemana : atual?.diaSemana ?? null,
      horaEnvio: dto.horaEnvio ?? atual?.horaEnvio ?? '09:00',
      datasEnvio: datasEnvio ? datasEnvio.map((d) => new Date(d)) : atual?.datasEnvio ?? [],
    };
    const automacao = dto.automacaoAtiva ?? atual?.automacaoAtiva ?? false;

    if (agenda.recorrencia === 'SEMANAL' && agenda.diaSemana === null) {
      throw new BadRequestException('Escolha o dia da semana do envio.');
    }
    if (['ANUAL', 'DATAS'].includes(agenda.recorrencia) && agenda.datasEnvio.length === 0) {
      throw new BadRequestException('Informe ao menos uma data de envio.');
    }

    if (automacao && agenda.recorrencia !== 'NENHUMA') {
      const proximo = proximoEnvioEvento(agenda, new Date());
      if (!proximo) throw new BadRequestException('Nenhuma data de envio futura para agendar.');
      dados.proximoEnvio = proximo;
    } else {
      dados.automacaoAtiva = automacao && agenda.recorrencia !== 'NENHUMA';
      dados.proximoEnvio = null;
    }
    return dados;
  }

  async criar(dto: CriarEventoDto, u: UsuarioLogado) {
    const evento = await this.prisma.evento.create({
      data: this.montarDados(dto) as Prisma.EventoUncheckedCreateInput,
    });
    await this.audit.registrar({
      entidade: 'Evento',
      entidadeId: evento.id,
      acao: 'CRIAR',
      usuarioId: u.id,
      depois: evento,
    });
    return evento;
  }

  async atualizar(id: string, dto: AtualizarEventoDto, u: UsuarioLogado) {
    const antes = await this.obter(id);
    if (dto.status === 'ENVIANDO') {
      throw new BadRequestException('Use o botão Disparar para iniciar o envio.');
    }
    const dados = this.montarDados(dto, antes);
    if (dto.status === 'CANCELADO') {
      dados.automacaoAtiva = false;
      dados.proximoEnvio = null;
    }
    const depois = await this.prisma.evento.update({ where: { id }, data: dados });
    await this.audit.registrar({
      entidade: 'Evento',
      entidadeId: id,
      acao: dto.status === 'CANCELADO' ? 'CANCELAR' : 'ATUALIZAR',
      usuarioId: u.id,
      antes,
      depois,
    });
    return depois;
  }

  /** Doadores que recebem o convite: com consentimento e dentro dos filtros. */
  private filtroPublico(evento: Evento): Prisma.DoadorWhereInput {
    return {
      consentimentoWhatsapp: true,
      ativo: evento.filtroApenasAtivos ? true : undefined,
      tipoDoacao: evento.filtroTipoDoacao ?? undefined,
      frequencia: evento.filtroFrequencia ?? undefined,
    };
  }

  /** Evento único: "unica". Recorrente: a data (AAAA-MM-DD) do envio. */
  private ocorrenciaAtual(evento: Evento, quando = new Date()) {
    return evento.recorrencia === 'NENHUMA' ? 'unica' : dataLocalIso(quando);
  }

  async publico(id: string) {
    const evento = await this.obter(id);
    const where = this.filtroPublico(evento);
    const ocorrencia = this.ocorrenciaAtual(evento);
    const [total, jaEnviados, amostra, semConsentimento] = await Promise.all([
      this.prisma.doador.count({ where }),
      this.prisma.envioMensagem.count({ where: { eventoId: id, ocorrencia } }),
      this.prisma.doador.findMany({
        where,
        select: { id: true, nome: true, telefone: true },
        orderBy: { nome: 'asc' },
        take: 50,
      }),
      this.prisma.doador.count({
        where: { ...where, consentimentoWhatsapp: false },
      }),
    ]);
    const exemplo = amostra[0]?.nome ?? 'Maria';
    const pedido = montarMensagem(evento.mensagem, exemplo, evento.nome);
    return {
      total,
      jaEnviados,
      novos: Math.max(0, total - jaEnviados),
      semConsentimento,
      amostra,
      ocorrencia,
      imagemUrl: evento.imagemUrl,
      previaMensagem: evento.oracao ? `${evento.oracao}\n\n${pedido}` : pedido,
      modoSimulacao: this.whatsapp.dryRun,
    };
  }

  /**
   * Enfileira um envio por doador do público e inicia o disparo.
   * Dentro da mesma ocorrência ninguém recebe duas vezes
   * (restrição única eventoId + doadorId + ocorrencia).
   */
  async disparar(id: string, u: UsuarioLogado | null, ocorrencia?: string) {
    const evento = await this.obter(id);
    if (evento.status === 'CANCELADO') {
      throw new ConflictException('Evento cancelado não pode ser disparado.');
    }
    if (!this.whatsapp.dryRun && !evento.whatsappTemplate) {
      throw new BadRequestException(
        'Informe o nome do template aprovado na Meta antes de disparar.',
      );
    }
    if (!this.whatsapp.dryRun && evento.imagemUrl && !evento.imagemUrl.startsWith('http') && !process.env.PUBLIC_URL) {
      throw new BadRequestException(
        'Defina PUBLIC_URL na API para a Meta conseguir baixar a imagem do evento.',
      );
    }
    const chave = ocorrencia ?? this.ocorrenciaAtual(evento);

    const doadores = await this.prisma.doador.findMany({
      where: this.filtroPublico(evento),
      select: { id: true, telefone: true },
    });
    const { count } = await this.prisma.envioMensagem.createMany({
      data: doadores.map((d) => ({
        eventoId: id,
        doadorId: d.id,
        telefone: d.telefone,
        ocorrencia: chave,
      })),
      skipDuplicates: true,
    });

    await this.prisma.evento.update({
      where: { id },
      data: { status: 'ENVIANDO', disparadoEm: new Date() },
    });
    await this.audit.registrar({
      entidade: 'Evento',
      entidadeId: id,
      acao: u ? 'DISPARAR' : 'DISPARAR_AGENDADO',
      usuarioId: u?.id,
      depois: { ocorrencia: chave, enfileirados: count, publico: doadores.length, simulacao: this.whatsapp.dryRun },
    });
    this.disparo.iniciar(id);
    return { enfileirados: count, publico: doadores.length, ocorrencia: chave, modoSimulacao: this.whatsapp.dryRun };
  }

  /** Chamado pela automação: dispara os eventos cuja data agendada chegou. */
  async executarAgendados(agora = new Date()) {
    const vencidos = await this.prisma.evento.findMany({
      where: { automacaoAtiva: true, status: { not: 'CANCELADO' }, proximoEnvio: { lte: agora } },
    });
    for (const e of vencidos) {
      try {
        await this.disparar(e.id, null, dataLocalIso(e.proximoEnvio!));
      } catch (err) {
        this.logger.error(`Envio agendado do evento ${e.nome} falhou: ${(err as Error).message}`);
      }
      const proximo = proximoEnvioEvento(e, agora);
      await this.prisma.evento.update({
        where: { id: e.id },
        data: { proximoEnvio: proximo, automacaoAtiva: proximo !== null },
      });
    }
    return vencidos.length;
  }

  async envios(id: string, status?: string, ocorrencia?: string) {
    await this.obter(id);
    return this.prisma.envioMensagem.findMany({
      where: {
        eventoId: id,
        status: status && status in StatusEnvio ? (status as StatusEnvio) : undefined,
        ocorrencia: ocorrencia || undefined,
      },
      include: { doador: { select: { id: true, nome: true } } },
      orderBy: { criadoEm: 'desc' },
      take: 500,
    });
  }

  async resumo(id: string) {
    const evento = await this.obter(id);
    const [porStatus, doacoes, ocorrencias] = await Promise.all([
      this.prisma.envioMensagem.groupBy({
        by: ['status'],
        where: { eventoId: id },
        _count: true,
      }),
      this.prisma.doacao.aggregate({
        where: { eventoId: id, status: 'CONFIRMADA' },
        _sum: { valor: true },
        _count: true,
      }),
      this.prisma.envioMensagem.groupBy({
        by: ['ocorrencia'],
        where: { eventoId: id },
        _count: true,
        orderBy: { ocorrencia: 'desc' },
        take: 12,
      }),
    ]);
    const envios = Object.fromEntries(porStatus.map((s) => [s.status, s._count]));
    const arrecadado = num(doacoes._sum.valor);
    const meta = evento.metaValor ? num(evento.metaValor) : null;
    return {
      evento,
      envios: {
        PENDENTE: envios.PENDENTE ?? 0,
        ENVIADO: envios.ENVIADO ?? 0,
        ENTREGUE: envios.ENTREGUE ?? 0,
        LIDO: envios.LIDO ?? 0,
        FALHOU: envios.FALHOU ?? 0,
      },
      ocorrencias: ocorrencias.map((o) => ({ ocorrencia: o.ocorrencia, envios: o._count })),
      doacoes: { quantidade: doacoes._count, arrecadado },
      meta,
      percentualMeta: meta ? Math.min(100, (arrecadado / meta) * 100) : null,
    };
  }
}
