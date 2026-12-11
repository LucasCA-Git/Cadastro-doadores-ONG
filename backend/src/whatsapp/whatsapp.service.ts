import { Injectable, Logger } from '@nestjs/common';
import { randomUUID } from 'crypto';

export interface EnvioTemplate {
  telefone: string;
  template: string;
  idioma: string;
  /** Parâmetros do corpo do template, na ordem ({{1}}, {{2}}, ...). */
  parametros: string[];
  /** URL pública de uma imagem para o cabeçalho do template (template com header IMAGE). */
  imagemUrl?: string;
  /** Texto equivalente, usado só nos logs do modo dry-run. */
  textoPrevia?: string;
}

export class WhatsappErro extends Error {
  constructor(
    message: string,
    /** Erros temporários (limite de taxa, 5xx) podem ser tentados de novo. */
    readonly temporario: boolean,
  ) {
    super(message);
  }
}

/**
 * Cliente mínimo da WhatsApp Cloud API (Meta).
 * Mensagens iniciadas pela ONG precisam de um template aprovado na Meta.
 * Com WHATSAPP_DRY_RUN=true (padrão sem token), nada é enviado: só registra no log.
 */
@Injectable()
export class WhatsappService {
  private readonly logger = new Logger(WhatsappService.name);

  get dryRun(): boolean {
    return (
      process.env.WHATSAPP_DRY_RUN === 'true' ||
      !process.env.WHATSAPP_TOKEN ||
      !process.env.WHATSAPP_PHONE_NUMBER_ID
    );
  }

  /** Mensagens por segundo (a Meta aceita bem mais, mas números novos têm cota baixa). */
  get mensagensPorSegundo(): number {
    return Math.max(1, Number(process.env.WHATSAPP_MSGS_POR_SEGUNDO ?? 5));
  }

  async enviarTemplate(envio: EnvioTemplate): Promise<{ messageId: string }> {
    if (this.dryRun) {
      this.logger.log(
        `[dry-run] para ${envio.telefone} (template ${envio.template})` +
          `${envio.imagemUrl ? ` [imagem ${envio.imagemUrl}]` : ''}: ` +
          `${envio.textoPrevia ?? envio.parametros.join(' | ')}`,
      );
      return { messageId: `dryrun-${randomUUID()}` };
    }

    const versao = process.env.WHATSAPP_API_VERSION ?? 'v21.0';
    const url = `https://graph.facebook.com/${versao}/${process.env.WHATSAPP_PHONE_NUMBER_ID}/messages`;

    let resposta: Response;
    try {
      resposta = await fetch(url, {
        method: 'POST',
        headers: {
          Authorization: `Bearer ${process.env.WHATSAPP_TOKEN}`,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          messaging_product: 'whatsapp',
          to: envio.telefone,
          type: 'template',
          template: {
            name: envio.template,
            language: { code: envio.idioma },
            components: [
              ...(envio.imagemUrl
                ? [{ type: 'header', parameters: [{ type: 'image', image: { link: envio.imagemUrl } }] }]
                : []),
              ...(envio.parametros.length
                ? [
                    {
                      type: 'body',
                      // A Meta não aceita quebras de linha nos parâmetros do template.
                      parameters: envio.parametros.map((p) => ({
                        type: 'text',
                        text: p.replace(/\s*\n\s*/g, ' ').trim(),
                      })),
                    },
                  ]
                : []),
            ],
          },
        }),
      });
    } catch (e) {
      throw new WhatsappErro(`Falha de rede: ${(e as Error).message}`, true);
    }

    const corpo = (await resposta.json().catch(() => ({}))) as {
      messages?: { id: string }[];
      error?: { message?: string; code?: number };
    };
    if (!resposta.ok || !corpo.messages?.[0]?.id) {
      const msg = corpo.error?.message ?? `HTTP ${resposta.status}`;
      // 429/5xx e código 130429 (limite de taxa) são temporários.
      const temporario =
        resposta.status === 429 || resposta.status >= 500 || corpo.error?.code === 130429;
      throw new WhatsappErro(msg, temporario);
    }
    return { messageId: corpo.messages[0].id };
  }
}
