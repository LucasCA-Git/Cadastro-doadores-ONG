import { calcularPeriodicidade } from './periodicidade';
import { normalizarTelefone } from './telefone';

describe('normalizarTelefone', () => {
  it('aceita formatos comuns brasileiros', () => {
    expect(normalizarTelefone('(81) 99999-1111')).toBe('5581999991111');
    expect(normalizarTelefone('+55 81 99999-1111')).toBe('5581999991111');
    expect(normalizarTelefone('081 3333-4444')).toBe('558133334444');
    expect(normalizarTelefone('005581999991111')).toBe('5581999991111');
  });

  it('rejeita números inválidos', () => {
    expect(normalizarTelefone('')).toBeNull();
    expect(normalizarTelefone('12345')).toBeNull();
    expect(normalizarTelefone(undefined)).toBeNull();
  });
});

describe('calcularPeriodicidade', () => {
  const d = (s: string) => new Date(`${s}T12:00:00Z`);

  it('identifica casos sem histórico', () => {
    expect(calcularPeriodicidade([])).toBe('SEM_DOACOES');
    expect(calcularPeriodicidade([d('2026-01-01')])).toBe('UNICA');
  });

  it('identifica doador mensal mesmo com um mês atrasado', () => {
    const datas = ['2026-01-05', '2026-02-05', '2026-03-28', '2026-04-05', '2026-05-05'].map(d);
    expect(calcularPeriodicidade(datas)).toBe('MENSAL');
  });

  it('identifica semanal e anual', () => {
    expect(calcularPeriodicidade(['2026-01-04', '2026-01-11', '2026-01-18'].map(d))).toBe('SEMANAL');
    expect(calcularPeriodicidade(['2024-12-20', '2025-12-18', '2026-12-21'].map(d))).toBe('ANUAL');
  });
});
