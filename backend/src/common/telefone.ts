/**
 * Normaliza um telefone brasileiro para o formato usado pela WhatsApp
 * Cloud API: 55 + DDD + número, só dígitos (ex.: 5581999991111).
 *
 * Retorna `null` quando o número não parece um telefone brasileiro válido.
 */
export function normalizarTelefone(raw: string | null | undefined): string | null {
  let d = (raw ?? '').replace(/\D/g, '');
  if (d.startsWith('00')) d = d.slice(2);
  d = d.replace(/^0+/, '');
  if (d.length === 10 || d.length === 11) d = `55${d}`;
  return /^55[1-9]\d{9,10}$/.test(d) ? d : null;
}
