import {
  Body,
  Controller,
  ForbiddenException,
  Get,
  Global,
  Headers,
  HttpCode,
  Logger,
  Module,
  Post,
  Query,
  Req,
  UnauthorizedException,
} from '@nestjs/common';
import type { RawBodyRequest } from '@nestjs/common';
import { StatusEnvio, StatusLembrete } from '@prisma/client';
import { createHmac, timingSafeEqual } from 'crypto';
import type { Request } from 'express';
import { Public } from '../auth/decorators';
import { PrismaService } from '../prisma/prisma.service';
import { WhatsappService } from './whatsapp.service';

const MAPA_STATUS: Record<string, StatusEnvio> = {
  sent: 'ENVIADO',
  delivered: 'ENTREGUE',
  read: 'LIDO',
  failed: 'FALHOU',
};

/** Ordem de avanço: um "entregue" atrasado não pode desfazer um "lido". */
const ORDEM: Record<StatusEnvio, number> = {
  PENDENTE: 0,
  ENVIADO: 1,
  ENTREGUE: 2,
  LIDO: 3,
  FALHOU: 4,
};

interface WebhookMeta {
  entry?: {
    changes?: {
      value?: {
        statuses?: { id: string; status: string; errors?: { title?: string; message?: string }[] }[];
      };
    }[];
  }[];
}

@Controller('webhooks/whatsapp')
export class WhatsappWebhookController {
  private readonly logger = new Logger(WhatsappWebhookController.name);

  constructor(private readonly prisma: PrismaService) {}

  /** Verificação do webhook feita pela Meta ao configurar o app. */
  @Public()
  @Get()
  verificar(
    @Query('hub.mode') modo: string,
    @Query('hub.verify_token') token: string,
    @Query('hub.challenge') desafio: string,
  ) {
    if (modo === 'subscribe' && token && token === process.env.WHATSAPP_VERIFY_TOKEN) {
      return desafio;
    }
    throw new ForbiddenException();
  }

  /** Atualizações de status das mensagens enviadas. */
  @Public()
  @Post()
  @HttpCode(200)
  async receber(
    @Req() req: RawBodyRequest<Request>,
    @Headers('x-hub-signature-256') assinatura: string | undefined,
    @Body() corpo: WebhookMeta,
  ) {
    this.validarAssinatura(req.rawBody, assinatura);

    for (const entry of corpo.entry ?? []) {
      for (const change of entry.changes ?? []) {
        for (const s of change.value?.statuses ?? []) {
          const novo = MAPA_STATUS[s.status];
          if (!novo) continue;
          const erro = s.errors?.[0]?.message ?? s.errors?.[0]?.title ?? 'Falha';
          await this.atualizarLembrete(s.id, novo, erro);
          const envio = await this.prisma.envioMensagem.findUnique({
            where: { waMessageId: s.id },
          });
          if (!envio || ORDEM[novo] <= ORDEM[envio.status]) continue;
          await this.prisma.envioMensagem.update({
            where: { id: envio.id },
            data: {
              status: novo,
              erro: novo === 'FALHOU' ? erro : undefined,
            },
          });
        }
      }
    }
    return { ok: true };
  }

  /** O mesmo webhook traz o status dos lembretes de doação. */
  private async atualizarLembrete(waMessageId: string, novo: StatusEnvio, erro: string) {
    const lembrete = await this.prisma.lembreteDoacao.findUnique({ where: { waMessageId } });
    if (!lembrete) return;
    const status = novo as Extract<StatusLembrete, StatusEnvio>;
    const ordem: Partial<Record<StatusLembrete, number>> = {
      ENVIADO: 1,
      ENTREGUE: 2,
      LIDO: 3,
      FALHOU: 4,
    };
    if ((ordem[status] ?? 0) <= (ordem[lembrete.status] ?? 0)) return;
    await this.prisma.lembreteDoacao.update({
      where: { id: lembrete.id },
      data: { status, erro: status === 'FALHOU' ? erro : undefined },
    });
  }

  private validarAssinatura(raw: Buffer | undefined, assinatura: string | undefined) {
    const segredo = process.env.WHATSAPP_APP_SECRET;
    if (!segredo) {
      this.logger.warn('WHATSAPP_APP_SECRET não definido: assinatura do webhook não verificada.');
      return;
    }
    if (!raw || !assinatura?.startsWith('sha256=')) throw new UnauthorizedException();
    const esperado = Buffer.from(
      'sha256=' + createHmac('sha256', segredo).update(raw).digest('hex'),
    );
    const recebido = Buffer.from(assinatura);
    if (esperado.length !== recebido.length || !timingSafeEqual(esperado, recebido)) {
      throw new UnauthorizedException('Assinatura inválida.');
    }
  }
}

@Global()
@Module({
  controllers: [WhatsappWebhookController],
  providers: [WhatsappService],
  exports: [WhatsappService],
})
export class WhatsappModule {}
