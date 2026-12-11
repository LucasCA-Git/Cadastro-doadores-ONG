import { crc16, gerarPixCopiaECola } from './pix';

describe('PIX copia e cola', () => {
  it('CRC16-CCITT confere com o valor de referência', () => {
    // Vetor clássico do CRC-16/CCITT-FALSE.
    expect(crc16('123456789')).toBe('29B1');
  });

  it('monta o BR Code com os campos obrigatórios e CRC válido', () => {
    const pix = gerarPixCopiaECola({
      chave: '12345678000199',
      nome: 'Missão Católica Santo Angelus',
      cidade: 'São José dos Pinhais',
      valor: 50,
    });
    expect(pix.startsWith('000201')).toBe(true);
    expect(pix).toContain('0014br.gov.bcb.pix011412345678000199');
    expect(pix).toContain('540550.00');
    // Nome cortado em 25 caracteres, sem acento.
    expect(pix).toContain('5925MISSAO CATOLICA SANTO ANG6015');
    expect(pix).toContain('6015SAO JOSE DOS PI');
    const semCrc = pix.slice(0, -4);
    expect(semCrc.endsWith('6304')).toBe(true);
    expect(pix.slice(-4)).toBe(crc16(semCrc));
  });

  it('sem valor, o campo 54 não aparece (a pessoa digita no banco)', () => {
    const pix = gerarPixCopiaECola({ chave: 'pix@ong.org', nome: 'ONG', cidade: 'Recife' });
    expect(pix).not.toMatch(/54\d{2}\d+\.\d{2}5802BR/);
    expect(pix).toContain('5802BR');
  });
});
