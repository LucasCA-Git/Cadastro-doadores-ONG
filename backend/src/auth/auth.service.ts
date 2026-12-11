import {
  BadRequestException,
  Injectable,
  Logger,
  OnModuleInit,
  UnauthorizedException,
} from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import * as bcrypt from 'bcryptjs';
import { createHash, randomInt } from 'crypto';
import { AuditService } from '../audit/audit.service';
import { PrismaService } from '../prisma/prisma.service';
import { EmailService } from './email.service';

/** Validade do código de recuperação. */
const VALIDADE_CODIGO_MIN = 15;
/** Tentativas erradas antes de o código ser descartado. */
const MAX_TENTATIVAS = 5;
/** Códigos que um mesmo usuário pode pedir por hora. */
const MAX_PEDIDOS_HORA = 3;

const hashCodigo = (codigo: string) => createHash('sha256').update(codigo).digest('hex');

@Injectable()
export class AuthService implements OnModuleInit {
  private readonly logger = new Logger(AuthService.name);

  constructor(
    private readonly prisma: PrismaService,
    private readonly jwt: JwtService,
    private readonly email: EmailService,
    private readonly audit: AuditService,
  ) {}

  /** Cria o primeiro admin a partir do .env se ainda não houver usuários. */
  async onModuleInit() {
    const email = process.env.ADMIN_EMAIL;
    const senha = process.env.ADMIN_PASSWORD;
    if (!email || !senha) return;
    if ((await this.prisma.usuario.count()) > 0) return;

    await this.prisma.usuario.create({
      data: {
        nome: 'Administrador',
        email: email.toLowerCase(),
        senhaHash: await bcrypt.hash(senha, 10),
        papel: 'ADMIN',
      },
    });
    this.logger.log(`Admin inicial criado: ${email}`);
  }

  async login(email: string, senha: string) {
    const usuario = await this.prisma.usuario.findUnique({
      where: { email: email.toLowerCase() },
    });
    if (!usuario?.ativo || !(await bcrypt.compare(senha, usuario.senhaHash))) {
      throw new UnauthorizedException('E-mail ou senha inválidos.');
    }
    const token = await this.jwt.signAsync({
      sub: usuario.id,
      nome: usuario.nome,
      papel: usuario.papel,
    });
    return {
      token,
      usuario: { id: usuario.id, nome: usuario.nome, papel: usuario.papel },
    };
  }

  /**
   * Gera um código de 6 dígitos e envia por e-mail.
   * A resposta é sempre a mesma, exista ou não o e-mail (evita descobrir contas).
   */
  async esqueciSenha(email: string) {
    const resposta = {
      mensagem: 'Se o e-mail estiver cadastrado, você receberá um código para redefinir a senha.',
    };
    const usuario = await this.prisma.usuario.findUnique({
      where: { email: email.toLowerCase() },
    });
    if (!usuario?.ativo) return resposta;

    const umaHoraAtras = new Date(Date.now() - 60 * 60 * 1000);
    const pedidos = await this.prisma.recuperacaoSenha.count({
      where: { usuarioId: usuario.id, criadoEm: { gte: umaHoraAtras } },
    });
    if (pedidos >= MAX_PEDIDOS_HORA) {
      this.logger.warn(`Limite de códigos de recuperação atingido para ${usuario.email}`);
      return resposta;
    }

    const codigo = randomInt(0, 1_000_000).toString().padStart(6, '0');
    await this.prisma.$transaction([
      // Só o código mais recente vale.
      this.prisma.recuperacaoSenha.updateMany({
        where: { usuarioId: usuario.id, usadoEm: null },
        data: { usadoEm: new Date() },
      }),
      this.prisma.recuperacaoSenha.create({
        data: {
          usuarioId: usuario.id,
          codigoHash: hashCodigo(codigo),
          expiraEm: new Date(Date.now() + VALIDADE_CODIGO_MIN * 60 * 1000),
        },
      }),
    ]);

    try {
      await this.email.enviar(
        usuario.email,
        'Santo Angelus — código para redefinir a senha',
        `Olá, ${usuario.nome}!\n\n` +
          `Seu código para redefinir a senha é: ${codigo}\n\n` +
          `Ele vale por ${VALIDADE_CODIGO_MIN} minutos. ` +
          'Se você não pediu, ignore este e-mail: sua senha continua a mesma.',
      );
    } catch (e) {
      this.logger.error(`Falha ao enviar o código para ${usuario.email}: ${(e as Error).message}`);
    }
    return resposta;
  }

  /** Confere o código e troca a senha; sessões abertas deixam de valer. */
  async redefinirSenha(email: string, codigo: string, novaSenha: string) {
    const invalido = new BadRequestException('Código inválido ou expirado. Peça um novo código.');
    const usuario = await this.prisma.usuario.findUnique({
      where: { email: email.toLowerCase() },
    });
    if (!usuario?.ativo) throw invalido;

    const pedido = await this.prisma.recuperacaoSenha.findFirst({
      where: { usuarioId: usuario.id, usadoEm: null, expiraEm: { gt: new Date() } },
      orderBy: { criadoEm: 'desc' },
    });
    if (!pedido || pedido.tentativas >= MAX_TENTATIVAS) throw invalido;

    if (pedido.codigoHash !== hashCodigo(codigo.trim())) {
      const tentativas = pedido.tentativas + 1;
      await this.prisma.recuperacaoSenha.update({
        where: { id: pedido.id },
        data: {
          tentativas,
          usadoEm: tentativas >= MAX_TENTATIVAS ? new Date() : undefined,
        },
      });
      throw invalido;
    }

    // usadoEm: null no filtro impede usar o mesmo código duas vezes ao mesmo tempo.
    const { count } = await this.prisma.recuperacaoSenha.updateMany({
      where: { id: pedido.id, usadoEm: null },
      data: { usadoEm: new Date() },
    });
    if (count === 0) throw invalido;

    await this.prisma.usuario.update({
      where: { id: usuario.id },
      data: { senhaHash: await bcrypt.hash(novaSenha, 10), senhaAlteradaEm: new Date() },
    });
    await this.audit.registrar({
      entidade: 'Usuario',
      entidadeId: usuario.id,
      acao: 'REDEFINIR_SENHA',
      usuarioId: usuario.id,
      depois: { via: 'codigo_email' },
    });
    return { mensagem: 'Senha alterada. Entre com a nova senha.' };
  }
}
