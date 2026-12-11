import { Injectable, Logger } from '@nestjs/common';
import { createTransport, Transporter } from 'nodemailer';

/**
 * Envio de e-mails (por enquanto só o código de recuperação de senha).
 * Sem SMTP_HOST no .env, o e-mail é escrito no log da API (modo local).
 */
@Injectable()
export class EmailService {
  private readonly logger = new Logger(EmailService.name);
  private readonly transporte: Transporter | null;

  constructor() {
    const host = process.env.SMTP_HOST;
    this.transporte = host
      ? createTransport({
          host,
          port: Number(process.env.SMTP_PORT ?? 587),
          secure: Number(process.env.SMTP_PORT ?? 587) === 465,
          auth: process.env.SMTP_USER
            ? { user: process.env.SMTP_USER, pass: process.env.SMTP_PASS }
            : undefined,
        })
      : null;
  }

  get configurado() {
    return this.transporte !== null;
  }

  async enviar(para: string, assunto: string, texto: string) {
    if (!this.transporte) {
      this.logger.warn(`[SEM SMTP] E-mail para ${para} | ${assunto}\n${texto}`);
      return;
    }
    await this.transporte.sendMail({
      from: process.env.SMTP_FROM ?? process.env.SMTP_USER,
      to: para,
      subject: assunto,
      text: texto,
    });
  }
}
