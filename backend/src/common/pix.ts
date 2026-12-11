/**
 * PIX "copia e cola" estático (BR Code, padrão EMV do Banco Central).
 * O mesmo texto vira o QR code que qualquer app de banco lê.
 */

export interface DadosPix {
  /** Chave PIX da ONG: CNPJ, e-mail, telefone (+55...) ou chave aleatória. */
  chave: string;
  /** Nome do recebedor (até 25 caracteres, sem acento). */
  nome: string;
  /** Cidade do recebedor (até 15 caracteres, sem acento). */
  cidade: string;
  /** Valor fixo em reais; sem valor, a pessoa digita no app do banco. */
  valor?: number;
  /** Identificador da cobrança (até 25 letras/números). "***" = sem identificador. */
  txid?: string;
}

const campo = (id: string, valor: string) => `${id}${valor.length.toString().padStart(2, '0')}${valor}`;

/** Remove acentos e caracteres fora do padrão EMV, e corta no tamanho máximo. */
function limpar(texto: string, max: number) {
  return texto
    .normalize('NFD')
    .replace(/[̀-ͯ]/g, '')
    .replace(/[^A-Za-z0-9 .\-@+]/g, '')
    .trim()
    .slice(0, max)
    .toUpperCase();
}

/** CRC16-CCITT (polinômio 0x1021, valor inicial 0xFFFF), exigido no fim do BR Code. */
export function crc16(texto: string) {
  let crc = 0xffff;
  for (const byte of Buffer.from(texto, 'utf8')) {
    crc ^= byte << 8;
    for (let i = 0; i < 8; i++) {
      crc = crc & 0x8000 ? ((crc << 1) ^ 0x1021) & 0xffff : (crc << 1) & 0xffff;
    }
  }
  return crc.toString(16).toUpperCase().padStart(4, '0');
}

export function gerarPixCopiaECola(d: DadosPix) {
  const txid = (d.txid ?? '***').replace(/[^A-Za-z0-9*]/g, '').slice(0, 25) || '***';
  const conta = campo('00', 'br.gov.bcb.pix') + campo('01', d.chave.trim());
  let payload =
    campo('00', '01') +
    campo('26', conta) +
    campo('52', '0000') +
    campo('53', '986') +
    (d.valor && d.valor > 0 ? campo('54', d.valor.toFixed(2)) : '') +
    campo('58', 'BR') +
    campo('59', limpar(d.nome, 25)) +
    campo('60', limpar(d.cidade, 15)) +
    campo('62', campo('05', txid)) +
    '6304';
  payload += crc16(payload);
  return payload;
}

/** Lê a configuração do PIX do .env; null se a ONG ainda não informou a chave. */
export function pixDoAmbiente(): Omit<DadosPix, 'valor' | 'txid'> | null {
  const chave = process.env.PIX_CHAVE?.trim();
  if (!chave) return null;
  return {
    chave,
    nome: process.env.PIX_NOME || 'MISSAO SANTO ANGELUS',
    cidade: process.env.PIX_CIDADE || 'RECIFE',
  };
}
