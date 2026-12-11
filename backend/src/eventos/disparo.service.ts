import { Injectable, Logger, OnApplicationBootstrap } from '@nestjs/common';
import { Evento } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { WhatsappErro, WhatsappService } from '../whatsapp/whatsapp.service';

const MAX_TENTATIVAS = 3;
const LOTE = 20;
const pausa = (ms: number) => new Promise((r) => setTimeout(r, ms));

/** Imagens enviadas pelo app ficam em /uploads; a Meta precisa da URL pública completa. */
export function urlPublica(caminho: string | null): string | undefined {
  if (!caminho) return undefined;
  if (/^https?:\/\//.test(caminho)) return caminho;
  const base = (process.env.PUBLIC_URL ?? '').replace(/\/$/, '');
  return `${base}${caminho}`;
}

export function montarMensagem(modelo: string, nome: string, evento: string) {
  const primeiroNome = nome.trim().split(/\s+/)[0] ?? nome;
  return modelo
    .replace(/\{\{\s*nome\s*\}\}/gi, primeiroNome)
    .replace(/\{\{\s*evento\s*\}\}/gi, evento);
}

/**
 * Fila de disparo em processo. O estado vive na tabela EnvioMensagem
 * (PENDENTE → ENVIADO/FALHOU), então se a API reiniciar no meio de um
 * disparo, o onApplicationBootstrap retoma os eventos ENVIANDO.
 */
@Injectable()
export class DisparoService implements OnApplicationBootstrap {
  private readonly logger = new Logger(DisparoService.name);
  private readonly emExecucao = new Set<string>();

  constructor(
    private readonly prisma: PrismaService,
    private readonly whatsapp: WhatsappService,
  ) {}

  async onApplicationBootstrap() {
    const pendentes = await this.prisma.evento.findMany({
      where: { status: 'ENVIANDO' },
      select: { id: true },
    });
    pendentes.forEach((e) => this.iniciar(e.id));
  }

  /** Dispara o processamento sem bloquear a requisição HTTP. */
  iniciar(eventoId: string) {
    if (this.emExecucao.has(eventoId)) return;
    this.emExecucao.add(eventoId);
    this.processar(eventoId)
      .catch((e) => this.logger.error(`Disparo ${eventoId} interrompido: ${e}`))
      .finally(() => this.emExecucao.delete(eventoId));
  }

  private async processar(eventoId: string) {
    const intervalo = 1000 / this.whatsapp.mensagensPorSegundo;

    for (;;) {
      const evento = await this.prisma.evento.findUnique({ where: { id: eventoId } });
      if (!evento || evento.status !== 'ENVIANDO') return; // cancelado no meio

      const lote = await this.prisma.envioMensagem.findMany({
        where: { eventoId, status: 'PENDENTE', tentativas: { lt: MAX_TENTATIVAS } },
        include: { doador: { select: { nome: true } } },
        take: LOTE,
        orderBy: { criadoEm: 'asc' },
      });

      if (lote.length === 0) {
        await this.prisma.evento.update({
          where: { id: eventoId },
          data: { status: 'CONCLUIDO' },
        });
        this.logger.log(`Disparo do evento ${evento.nome} concluído.`);
        return;
      }

      for (const envio of lote) {
        await this.enviarUm(evento, envio.id, envio.telefone, envio.doador.nome, envio.tentativas);
        await pausa(intervalo);
      }
    }
  }

  private async enviarUm(
    evento: Evento,
    envioId: string,
    telefone: string,
    nome: string,
    tentativas: number,
  ) {
    const primeiroNome = nome.trim().split(/\s+/)[0] ?? nome;
    const pedido = montarMensagem(evento.mensagem, nome, evento.nome);
    try {
      const { messageId } = await this.whatsapp.enviarTemplate({
        telefone,
        template: evento.whatsappTemplate ?? 'dry_run',
        idioma: evento.idiomaTemplate,
        // Template: {{1}} nome, {{2}} evento e, se houver oração, {{3}} oração.
        parametros: evento.oracao
          ? [primeiroNome, evento.nome, evento.oracao]
          : [primeiroNome, evento.nome],
        imagemUrl: urlPublica(evento.imagemUrl),
        textoPrevia: evento.oracao ? `${evento.oracao} | ${pedido}` : pedido,
      });
      await this.prisma.envioMensagem.update({
        where: { id: envioId },
        data: {
          status: 'ENVIADO',
          waMessageId: messageId,
          enviadoEm: new Date(),
          tentativas: tentativas + 1,
          erro: null,
        },
      });
    } catch (e) {
      const temporario = e instanceof WhatsappErro && e.temporario;
      const esgotou = !temporario || tentativas + 1 >= MAX_TENTATIVAS;
      await this.prisma.envioMensagem.update({
        where: { id: envioId },
        data: {
          status: esgotou ? 'FALHOU' : 'PENDENTE',
          tentativas: tentativas + 1,
          erro: (e as Error).message.slice(0, 500),
        },
      });
      if (temporario) await pausa(2000);
    }
  }
}
