import { FrequenciaDoacao, RecorrenciaEvento } from '@prisma/client';

/**
 * Datas no horário de Brasília. O Brasil não tem horário de verão desde
 * 2019, então o fuso é fixo em UTC-3.
 */
const FUSO_MS = 3 * 60 * 60 * 1000;
const DIA_MS = 24 * 60 * 60 * 1000;

/** Converte um instante UTC numa "data local" (use os getters UTC dela). */
const paraLocal = (d: Date) => new Date(d.getTime() - FUSO_MS);
/** Converte de volta a "data local" (getters UTC) para o instante UTC real. */
const deLocal = (d: Date) => new Date(d.getTime() + FUSO_MS);

/** Data local (AAAA-MM-DD) de um instante — usada como chave de ocorrência. */
export function dataLocalIso(d: Date): string {
  return paraLocal(d).toISOString().slice(0, 10);
}

function somarMeses(d: Date, meses: number): Date {
  const r = new Date(d.getTime());
  const dia = r.getUTCDate();
  r.setUTCDate(1);
  r.setUTCMonth(r.getUTCMonth() + meses);
  // 31/01 + 1 mês = 28/02 (ou 29), não 03/03.
  const ultimoDia = new Date(Date.UTC(r.getUTCFullYear(), r.getUTCMonth() + 1, 0)).getUTCDate();
  r.setUTCDate(Math.min(dia, ultimoDia));
  return r;
}

/** Soma um período da frequência. Doação ÚNICA não tem próxima data. */
export function somarFrequencia(d: Date, f: FrequenciaDoacao): Date | null {
  switch (f) {
    case 'SEMANAL':
      return new Date(d.getTime() + 7 * DIA_MS);
    case 'MENSAL':
      return somarMeses(d, 1);
    case 'TRIMESTRAL':
      return somarMeses(d, 3);
    case 'ANUAL':
      return somarMeses(d, 12);
    case 'UNICA':
      return null;
  }
}

/**
 * Próximas `n` datas de lembrete (a partir de `aPartirDe`) seguindo a contagem
 * que começa na doação `base`. Usado na prévia do admin.
 */
export function proximasDatas(
  base: Date,
  f: FrequenciaDoacao,
  n = 3,
  aPartirDe: Date = base,
): Date[] {
  const datas: Date[] = [];
  let atual: Date | null = base;
  // Limite de segurança: 10 anos de semanas.
  for (let i = 0; i < 600 && datas.length < n; i++) {
    atual = atual && somarFrequencia(atual, f);
    if (!atual) break;
    if (atual > aPartirDe) datas.push(atual);
  }
  return datas;
}

export interface AgendaEvento {
  recorrencia: RecorrenciaEvento;
  diaSemana: number | null;
  horaEnvio: string;
  datasEnvio: Date[];
}

function aplicarHora(localDia: Date, hora: string): Date {
  const [h, m] = hora.split(':').map(Number);
  const r = new Date(localDia.getTime());
  r.setUTCHours(h || 0, m || 0, 0, 0);
  return r;
}

/**
 * Próximo envio automático de um evento estritamente depois de `depoisDe`.
 * - SEMANAL: todo `diaSemana` (0 = domingo) no horário.
 * - ANUAL: todo ano no dia/mês de cada data em `datasEnvio` (ex.: Natal).
 * - DATAS: cada data de `datasEnvio`, uma vez.
 */
export function proximoEnvioEvento(a: AgendaEvento, depoisDe: Date): Date | null {
  const agoraLocal = paraLocal(depoisDe);
  const candidatos: Date[] = [];

  if (a.recorrencia === 'SEMANAL' && a.diaSemana !== null && a.diaSemana >= 0) {
    for (let i = 0; i <= 7; i++) {
      const dia = new Date(agoraLocal.getTime() + i * DIA_MS);
      if (dia.getUTCDay() === a.diaSemana) candidatos.push(aplicarHora(dia, a.horaEnvio));
    }
  }

  if (a.recorrencia === 'ANUAL') {
    const ano = agoraLocal.getUTCFullYear();
    for (const d of a.datasEnvio) {
      const ref = paraLocal(d);
      for (const y of [ano, ano + 1]) {
        candidatos.push(
          aplicarHora(new Date(Date.UTC(y, ref.getUTCMonth(), ref.getUTCDate())), a.horaEnvio),
        );
      }
    }
  }

  if (a.recorrencia === 'DATAS') {
    for (const d of a.datasEnvio) {
      const ref = paraLocal(d);
      candidatos.push(
        aplicarHora(
          new Date(Date.UTC(ref.getUTCFullYear(), ref.getUTCMonth(), ref.getUTCDate())),
          a.horaEnvio,
        ),
      );
    }
  }

  const futuros = candidatos
    .map(deLocal)
    .filter((c) => c.getTime() > depoisDe.getTime())
    .sort((x, y) => x.getTime() - y.getTime());
  return futuros[0] ?? null;
}
