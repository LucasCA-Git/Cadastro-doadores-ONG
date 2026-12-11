export type Periodicidade =
  | 'SEM_DOACOES'
  | 'UNICA'
  | 'SEMANAL'
  | 'QUINZENAL'
  | 'MENSAL'
  | 'TRIMESTRAL'
  | 'SEMESTRAL'
  | 'ANUAL'
  | 'ESPORADICA';

const DIA_MS = 24 * 60 * 60 * 1000;

/**
 * Deduz a periodicidade real de um doador a partir das datas das doações
 * confirmadas, usando a mediana dos intervalos (resiste a um mês atrasado).
 */
export function calcularPeriodicidade(datas: Date[]): Periodicidade {
  if (datas.length === 0) return 'SEM_DOACOES';
  if (datas.length === 1) return 'UNICA';

  const ordenadas = [...datas].sort((a, b) => a.getTime() - b.getTime());
  const intervalos: number[] = [];
  for (let i = 1; i < ordenadas.length; i++) {
    intervalos.push(
      (ordenadas[i].getTime() - ordenadas[i - 1].getTime()) / DIA_MS,
    );
  }
  intervalos.sort((a, b) => a - b);
  const meio = Math.floor(intervalos.length / 2);
  const mediana =
    intervalos.length % 2
      ? intervalos[meio]
      : (intervalos[meio - 1] + intervalos[meio]) / 2;

  if (mediana <= 10) return 'SEMANAL';
  if (mediana <= 20) return 'QUINZENAL';
  if (mediana <= 45) return 'MENSAL';
  if (mediana <= 120) return 'TRIMESTRAL';
  if (mediana <= 240) return 'SEMESTRAL';
  if (mediana <= 400) return 'ANUAL';
  return 'ESPORADICA';
}
