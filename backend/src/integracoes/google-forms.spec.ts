import {
  mapearConsentimento,
  mapearFrequencia,
  mapearTipo,
} from './google-forms.service';

describe('mapeamento das respostas do Google Forms', () => {
  it('mapeia o tipo de doação pelos rótulos do formulário', () => {
    expect(mapearTipo('Financeira (PIX, dinheiro)')).toBe('FINANCEIRA');
    expect(mapearTipo('Itens / Bens')).toBe('ITENS_BENS');
    expect(mapearTipo('Alimentos')).toBe('ITENS_BENS');
    expect(mapearTipo('Serviços / Voluntariado')).toBe('SERVICOS_VOLUNTARIADO');
    expect(mapearTipo(undefined)).toBe('FINANCEIRA');
  });

  it('mapeia a frequência', () => {
    expect(mapearFrequencia('Mensal')).toBe('MENSAL');
    expect(mapearFrequencia('Semanal')).toBe('SEMANAL');
    expect(mapearFrequencia('Uma vez por ano')).toBe('ANUAL');
    expect(mapearFrequencia('Única')).toBe('UNICA');
  });

  it('só considera consentimento explícito', () => {
    expect(mapearConsentimento('Sim, autorizo contato pelo WhatsApp')).toBe(true);
    expect(mapearConsentimento(true)).toBe(true);
    expect(mapearConsentimento('Não')).toBe(false);
    expect(mapearConsentimento(undefined)).toBe(false);
  });
});
