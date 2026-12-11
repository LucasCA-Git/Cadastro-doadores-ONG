import { BadRequestException, Injectable, Logger } from '@nestjs/common';
import { FrequenciaDoacao, Prisma, TipoDoacao } from '@prisma/client';
import { AuditService } from '../audit/audit.service';
import { normalizarTelefone } from '../common/telefone';
import { PrismaService } from '../prisma/prisma.service';
import { RespostaFormsDto } from './google-forms.dto';

/** Remove acentos e passa para minúsculas, para casar os rótulos do formulário. */
function chave(texto?: string | null) {
  return (texto ?? '')
    .normalize('NFD')
    .replace(/[̀-ͯ]/g, '')
    .toLowerCase()
    .trim();
}

export function mapearTipo(rotulo?: string | null): TipoDoacao {
  const k = chave(rotulo);
  if (k.includes('iten') || k.includes('bens') || k.includes('aliment')) return 'ITENS_BENS';
  if (k.includes('servi') || k.includes('volunt')) return 'SERVICOS_VOLUNTARIADO';
  return 'FINANCEIRA';
}

export function mapearFrequencia(rotulo?: string | null): FrequenciaDoacao {
  const k = chave(rotulo);
  if (k.includes('seman')) return 'SEMANAL';
  if (k.includes('mens')) return 'MENSAL';
  if (k.includes('trimes')) return 'TRIMESTRAL';
  if (k.includes('anual') || k.includes('ano')) return 'ANUAL';
  return 'UNICA';
}

export function mapearConsentimento(valor: unknown): boolean {
  if (typeof valor === 'boolean') return valor;
  const k = chave(String(valor ?? ''));
  return k.startsWith('sim') || k === 'true' || k.includes('aceito') || k.includes('autorizo');
}

function mapearValor(valor: unknown): number | undefined {
  if (valor === undefined || valor === null || valor === '') return undefined;
  if (typeof valor === 'number') return valor;
  // "R$ 1.234,56" -> 1234.56
  const limpo = String(valor).replace(/[^\d,.-]/g, '').replace(/\./g, '').replace(',', '.');
  const n = Number(limpo);
  return Number.isFinite(n) && n >= 0 ? Math.round(n * 100) / 100 : undefined;
}

@Injectable()
export class GoogleFormsService {
  private readonly logger = new Logger(GoogleFormsService.name);

  constructor(
    private readonly prisma: PrismaService,
    private readonly audit: AuditService,
  ) {}

  /**
   * Cadastra (ou atualiza) o doador a partir de uma resposta do formulário.
   * Idempotente por `responseId` e deduplicado por telefone.
   */
  async receber(dto: RespostaFormsDto) {
    const jaProcessada = await this.prisma.doador.findUnique({
      where: { formsResponseId: dto.responseId },
    });
    if (jaProcessada) return { doadorId: jaProcessada.id, status: 'ja_processada' };

    const telefone = normalizarTelefone(dto.telefone);
    if (!telefone) throw new BadRequestException('Telefone inválido no formulário.');

    const consentimento = mapearConsentimento(dto.consentimentoWhatsapp);
    const dados = {
      nome: dto.nome.trim(),
      email: dto.email?.trim() || undefined,
      endereco: dto.endereco?.trim() || undefined,
      tipoDoacao: mapearTipo(dto.tipoDoacao),
      frequencia: mapearFrequencia(dto.frequencia),
      valorEstimado: mapearValor(dto.valorEstimado),
      observacoes: dto.observacoes?.trim() || undefined,
      consentimentoWhatsapp: consentimento,
      consentimentoEm: consentimento ? new Date() : null,
      formsResponseId: dto.responseId,
    } satisfies Prisma.DoadorUncheckedUpdateInput;

    const existente = await this.prisma.doador.findUnique({ where: { telefone } });
    if (existente) {
      const depois = await this.prisma.doador.update({
        where: { id: existente.id },
        data: { ...dados, ativo: true },
      });
      await this.audit.registrar({
        entidade: 'Doador',
        entidadeId: existente.id,
        acao: 'ATUALIZAR_VIA_FORMS',
        antes: existente,
        depois,
      });
      return { doadorId: existente.id, status: 'atualizado' };
    }

    const novo = await this.prisma.doador.create({
      data: { ...dados, telefone, origem: 'GOOGLE_FORMS' },
    });
    await this.audit.registrar({
      entidade: 'Doador',
      entidadeId: novo.id,
      acao: 'CRIAR_VIA_FORMS',
      depois: novo,
    });
    this.logger.log(`Novo doador via Google Forms: ${novo.id}`);
    return { doadorId: novo.id, status: 'criado' };
  }
}
