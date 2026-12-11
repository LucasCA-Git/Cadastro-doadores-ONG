import {
  CanActivate,
  ExecutionContext,
  ForbiddenException,
  Injectable,
  UnauthorizedException,
} from '@nestjs/common';
import { Reflector } from '@nestjs/core';
import { JwtService } from '@nestjs/jwt';
import { Papel } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { IS_PUBLIC, ROLES, UsuarioLogado } from './decorators';

@Injectable()
export class AuthGuard implements CanActivate {
  constructor(
    private readonly reflector: Reflector,
    private readonly jwt: JwtService,
    private readonly prisma: PrismaService,
  ) {}

  async canActivate(ctx: ExecutionContext): Promise<boolean> {
    const alvo = [ctx.getHandler(), ctx.getClass()];
    if (this.reflector.getAllAndOverride<boolean>(IS_PUBLIC, alvo)) return true;

    const req = ctx.switchToHttp().getRequest();
    const [tipo, token] = (req.headers.authorization ?? '').split(' ');
    if (tipo !== 'Bearer' || !token) {
      throw new UnauthorizedException('Faça login para continuar.');
    }

    let payload: { sub: string; nome: string; papel: Papel; iat: number };
    try {
      payload = await this.jwt.verifyAsync(token);
    } catch {
      throw new UnauthorizedException('Sessão expirada. Faça login novamente.');
    }
    // Usuário desativado ou senha trocada depois do login: a sessão cai.
    const conta = await this.prisma.usuario.findUnique({
      where: { id: payload.sub },
      select: { ativo: true, senhaAlteradaEm: true },
    });
    const alterada = conta?.senhaAlteradaEm
      ? Math.floor(conta.senhaAlteradaEm.getTime() / 1000)
      : 0;
    if (!conta?.ativo || payload.iat < alterada) {
      throw new UnauthorizedException('Sessão expirada. Faça login novamente.');
    }

    const usuario: UsuarioLogado = {
      id: payload.sub,
      nome: payload.nome,
      papel: payload.papel,
    };
    req.user = usuario;

    const papeis = this.reflector.getAllAndOverride<Papel[]>(ROLES, alvo);
    if (papeis?.length && !papeis.includes(usuario.papel)) {
      throw new ForbiddenException('Ação permitida apenas para administradores.');
    }
    return true;
  }
}
