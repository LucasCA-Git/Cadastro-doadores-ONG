import { Injectable } from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { paraJson } from '../common/json';
import { PrismaService } from '../prisma/prisma.service';

type Db = Prisma.TransactionClient | PrismaService;

@Injectable()
export class AuditService {
  constructor(private readonly prisma: PrismaService) {}

  /** Grava um registro de auditoria. Passe `tx` para gravar na mesma transação. */
  registrar(
    params: {
      entidade: string;
      entidadeId: string;
      acao: string;
      usuarioId?: string | null;
      antes?: unknown;
      depois?: unknown;
    },
    tx: Db = this.prisma,
  ) {
    return tx.auditLog.create({
      data: {
        entidade: params.entidade,
        entidadeId: params.entidadeId,
        acao: params.acao,
        usuarioId: params.usuarioId ?? null,
        antes: params.antes === undefined ? undefined : paraJson(params.antes),
        depois: params.depois === undefined ? undefined : paraJson(params.depois),
      },
    });
  }

  historico(entidade: string, entidadeId: string) {
    return this.prisma.auditLog.findMany({
      where: { entidade, entidadeId },
      orderBy: { criadoEm: 'asc' },
      include: { usuario: { select: { id: true, nome: true } } },
    });
  }
}
