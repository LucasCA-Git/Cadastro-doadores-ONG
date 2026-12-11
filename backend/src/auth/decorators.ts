import {
  createParamDecorator,
  ExecutionContext,
  SetMetadata,
} from '@nestjs/common';
import { Papel } from '@prisma/client';

export const IS_PUBLIC = 'isPublic';
export const ROLES = 'roles';

/** Rota sem login (health, webhooks). */
export const Public = () => SetMetadata(IS_PUBLIC, true);

/** Restringe a rota a determinados papéis. */
export const Roles = (...papeis: Papel[]) => SetMetadata(ROLES, papeis);

export interface UsuarioLogado {
  id: string;
  nome: string;
  papel: Papel;
}

export const UsuarioAtual = createParamDecorator(
  (_: unknown, ctx: ExecutionContext): UsuarioLogado =>
    ctx.switchToHttp().getRequest().user,
);
