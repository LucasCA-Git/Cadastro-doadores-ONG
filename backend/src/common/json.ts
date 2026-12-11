import { Prisma } from '@prisma/client';

/** Converte um objeto (com Decimal/Date) em JSON puro para gravar na auditoria. */
export function paraJson(valor: unknown): Prisma.InputJsonValue {
  return JSON.parse(JSON.stringify(valor ?? null)) as Prisma.InputJsonValue;
}

/** Converte Decimal | bigint | string | null em number. */
export function num(valor: unknown): number {
  if (valor === null || valor === undefined) return 0;
  if (typeof valor === 'number') return valor;
  if (typeof valor === 'bigint') return Number(valor);
  return Number(String(valor));
}
