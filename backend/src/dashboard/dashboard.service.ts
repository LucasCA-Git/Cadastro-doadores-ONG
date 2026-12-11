import { BadRequestException, Injectable } from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { num } from '../common/json';
import { PrismaService } from '../prisma/prisma.service';

export type Agrupamento = 'dia' | 'semana' | 'mes' | 'ano';

const UNIDADE: Record<Agrupamento, string> = {
  dia: 'day',
  semana: 'week',
  mes: 'month',
  ano: 'year',
};

/** Dias sem doar para um doador recorrente entrar na lista de atenção. */
const DIAS_ALERTA_INATIVIDADE = 45;

@Injectable()
export class DashboardService {
  constructor(private readonly prisma: PrismaService) {}

  async resumo(params: { de?: string; ate?: string; agrupamento?: string }) {
    const agrupamento = (params.agrupamento ?? 'mes') as Agrupamento;
    if (!UNIDADE[agrupamento]) {
      throw new BadRequestException('agrupamento deve ser dia, semana, mes ou ano.');
    }
    const ate = params.ate ? new Date(params.ate) : new Date();
    const de = params.de
      ? new Date(params.de)
      : new Date(ate.getFullYear() - 1, ate.getMonth(), ate.getDate());

    const periodo: Prisma.DoacaoWhereInput = { dataDoacao: { gte: de, lte: ate } };
    const confirmadas: Prisma.DoacaoWhereInput = { ...periodo, status: 'CONFIRMADA' };

    const [totais, doadoresUnicos, porTipo, porStatus, top, novosCadastros, serie, primeiraDoacao, atencao] =
      await Promise.all([
        this.prisma.doacao.aggregate({ where: confirmadas, _sum: { valor: true }, _count: true }),
        this.prisma.doacao.groupBy({ by: ['doadorId'], where: confirmadas }),
        this.prisma.doacao.groupBy({
          by: ['tipo'],
          where: confirmadas,
          _sum: { valor: true },
          _count: true,
        }),
        this.prisma.doacao.groupBy({
          by: ['status'],
          where: periodo,
          _sum: { valor: true },
          _count: true,
        }),
        this.prisma.doacao.groupBy({
          by: ['doadorId'],
          // Ranking por valor: só doações com valor (itens/serviços ficam de fora).
          where: { ...confirmadas, valor: { not: null } },
          _sum: { valor: true },
          _count: true,
          orderBy: { _sum: { valor: 'desc' } },
          take: 5,
        }),
        this.prisma.doador.count({ where: { dataCadastro: { gte: de, lte: ate } } }),
        this.serie(UNIDADE[agrupamento], de, ate),
        this.primeirosDoadores(de, ate),
        this.doadoresSemDoar(),
      ]);

    const nomes = await this.prisma.doador.findMany({
      where: { id: { in: top.map((t) => t.doadorId) } },
      select: { id: true, nome: true },
    });
    const nomePorId = new Map(nomes.map((n) => [n.id, n.nome]));

    const arrecadado = num(totais._sum.valor);
    const quantidade = totais._count;

    return {
      periodo: { de, ate, agrupamento },
      totais: {
        arrecadado,
        quantidade,
        doadoresUnicos: doadoresUnicos.length,
        ticketMedio: quantidade ? arrecadado / quantidade : 0,
        novosCadastros,
        primeirasDoacoes: primeiraDoacao,
      },
      serie,
      porTipo: porTipo.map((t) => ({
        tipo: t.tipo,
        quantidade: t._count,
        valor: num(t._sum.valor),
      })),
      porStatus: porStatus.map((s) => ({
        status: s.status,
        quantidade: s._count,
        valor: num(s._sum.valor),
      })),
      topDoadores: top.map((t) => ({
        doadorId: t.doadorId,
        nome: nomePorId.get(t.doadorId) ?? '—',
        quantidade: t._count,
        valor: num(t._sum.valor),
      })),
      doadoresSemDoar: atencao,
      diasAlertaInatividade: DIAS_ALERTA_INATIVIDADE,
    };
  }

  private async serie(unidade: string, de: Date, ate: Date) {
    const linhas = await this.prisma.$queryRaw<
      { periodo: Date; valor: Prisma.Decimal | null; quantidade: bigint }[]
    >`
      SELECT date_trunc(${unidade}, "dataDoacao") AS periodo,
             SUM("valor") AS valor,
             COUNT(*) AS quantidade
        FROM "Doacao"
       WHERE "status" = 'CONFIRMADA'
         AND "dataDoacao" BETWEEN ${de} AND ${ate}
       GROUP BY 1
       ORDER BY 1`;
    return linhas.map((l) => ({
      periodo: l.periodo,
      valor: num(l.valor),
      quantidade: num(l.quantidade),
    }));
  }

  /** Doadores cuja primeira doação confirmada caiu no período. */
  private async primeirosDoadores(de: Date, ate: Date) {
    const [r] = await this.prisma.$queryRaw<{ total: bigint }[]>`
      SELECT COUNT(*) AS total FROM (
        SELECT MIN("dataDoacao") AS primeira
          FROM "Doacao"
         WHERE "status" = 'CONFIRMADA'
         GROUP BY "doadorId"
      ) t
      WHERE t.primeira BETWEEN ${de} AND ${ate}`;
    return num(r?.total);
  }

  /** Doadores ativos e recorrentes sem doação confirmada recente. */
  private async doadoresSemDoar() {
    const limite = new Date(Date.now() - DIAS_ALERTA_INATIVIDADE * 86_400_000);
    const linhas = await this.prisma.$queryRaw<
      { id: string; nome: string; telefone: string; frequencia: string; ultima: Date | null }[]
    >`
      SELECT d."id", d."nome", d."telefone", d."frequencia"::text AS frequencia,
             MAX(x."dataDoacao") AS ultima
        FROM "Doador" d
        LEFT JOIN "Doacao" x ON x."doadorId" = d."id" AND x."status" = 'CONFIRMADA'
       WHERE d."ativo" = true AND d."frequencia" <> 'UNICA'
       GROUP BY d."id"
      HAVING MAX(x."dataDoacao") IS NULL OR MAX(x."dataDoacao") < ${limite}
       ORDER BY ultima ASC NULLS FIRST
       LIMIT 20`;
    return linhas;
  }
}
