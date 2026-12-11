import { dataLocalIso, proximasDatas, proximoEnvioEvento, somarFrequencia } from './agenda';

describe('somarFrequencia', () => {
  const base = new Date('2026-01-31T15:00:00Z');

  it('soma semana, mês, trimestre e ano', () => {
    expect(somarFrequencia(base, 'SEMANAL')!.toISOString()).toBe('2026-02-07T15:00:00.000Z');
    // 31/01 + 1 mês cai no último dia de fevereiro
    expect(somarFrequencia(base, 'MENSAL')!.toISOString()).toBe('2026-02-28T15:00:00.000Z');
    expect(somarFrequencia(base, 'TRIMESTRAL')!.toISOString()).toBe('2026-04-30T15:00:00.000Z');
    expect(somarFrequencia(base, 'ANUAL')!.toISOString()).toBe('2027-01-31T15:00:00.000Z');
    expect(somarFrequencia(base, 'UNICA')).toBeNull();
  });

  it('lista as próximas datas para a prévia', () => {
    const datas = proximasDatas(new Date('2026-12-11T12:00:00Z'), 'SEMANAL', 3).map(dataLocalIso);
    expect(datas).toEqual(['2026-12-18', '2026-12-25', '2027-01-01']);
  });

  it('na prévia, pula as datas que já passaram', () => {
    const base = new Date('2026-11-06T12:00:00Z');
    const hoje = new Date('2026-12-11T15:00:00Z');
    const datas = proximasDatas(base, 'SEMANAL', 2, hoje).map(dataLocalIso);
    expect(datas).toEqual(['2026-12-18', '2026-12-25']);
  });
});

describe('proximoEnvioEvento (horário de Brasília)', () => {
  const sexta = new Date('2026-12-11T15:00:00Z'); // sexta, 12:00 em Brasília

  it('semanal: próximo domingo às 09:00 de Brasília (12:00 UTC)', () => {
    const r = proximoEnvioEvento(
      { recorrencia: 'SEMANAL', diaSemana: 0, horaEnvio: '09:00', datasEnvio: [] },
      sexta,
    );
    expect(r!.toISOString()).toBe('2026-12-13T12:00:00.000Z');
  });

  it('semanal: no próprio dia depois do horário vai para a semana seguinte', () => {
    const domingo10h = new Date('2026-12-13T13:00:00Z');
    const r = proximoEnvioEvento(
      { recorrencia: 'SEMANAL', diaSemana: 0, horaEnvio: '09:00', datasEnvio: [] },
      domingo10h,
    );
    expect(r!.toISOString()).toBe('2026-12-20T12:00:00.000Z');
  });

  it('anual: Natal deste ano e, depois dele, o do ano seguinte', () => {
    const agenda = {
      recorrencia: 'ANUAL' as const,
      diaSemana: null,
      horaEnvio: '08:00',
      datasEnvio: [new Date('2020-12-25T12:00:00Z')],
    };
    expect(proximoEnvioEvento(agenda, sexta)!.toISOString()).toBe('2026-12-25T11:00:00.000Z');
    expect(proximoEnvioEvento(agenda, new Date('2026-12-26T00:00:00Z'))!.toISOString()).toBe(
      '2027-12-25T11:00:00.000Z',
    );
  });

  it('datas específicas: a próxima futura, e null quando acabam', () => {
    const agenda = {
      recorrencia: 'DATAS' as const,
      diaSemana: null,
      horaEnvio: '10:30',
      datasEnvio: [new Date('2026-12-01T12:00:00Z'), new Date('2026-12-20T12:00:00Z')],
    };
    expect(proximoEnvioEvento(agenda, sexta)!.toISOString()).toBe('2026-12-20T13:30:00.000Z');
    expect(proximoEnvioEvento(agenda, new Date('2026-12-21T00:00:00Z'))).toBeNull();
  });

  it('sem recorrência não agenda', () => {
    expect(
      proximoEnvioEvento({ recorrencia: 'NENHUMA', diaSemana: null, horaEnvio: '09:00', datasEnvio: [] }, sexta),
    ).toBeNull();
  });
});
