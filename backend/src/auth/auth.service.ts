import {
  Injectable,
  Logger,
  OnModuleInit,
  UnauthorizedException,
} from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import * as bcrypt from 'bcryptjs';
import { PrismaService } from '../prisma/prisma.service';

@Injectable()
export class AuthService implements OnModuleInit {
  private readonly logger = new Logger(AuthService.name);

  constructor(
    private readonly prisma: PrismaService,
    private readonly jwt: JwtService,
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
}
