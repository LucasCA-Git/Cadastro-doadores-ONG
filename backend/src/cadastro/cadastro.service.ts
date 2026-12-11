import { BadRequestException, HttpException, HttpStatus, Injectable, Logger } from '@nestjs/common';
import * as QRCode from 'qrcode';
import { AuditService } from '../audit/audit.service';
import { gerarPixCopiaECola, pixDoAmbiente } from '../common/pix';
import { normalizarTelefone } from '../common/telefone';
import { PrismaService } from '../prisma/prisma.service';
import { CadastroPublicoDto } from './cadastro.dto';

/** Envios aceitos por IP numa janela de 10 minutos (contra spam). */
const LIMITE_POR_IP = 5;
const JANELA_MS = 10 * 60 * 1000;

@Injectable()
export class CadastroService {
  private readonly logger = new Logger(CadastroService.name);
  private readonly enviosPorIp = new Map<string, number[]>();

  constructor(
    private readonly prisma: PrismaService,
    private readonly audit: AuditService,
  ) {}

  /** Endereço público do formulário (é o que vai no QR code impresso). */
  get urlFormulario() {
    if (process.env.CADASTRO_URL) return process.env.CADASTRO_URL;
    const base = (process.env.PUBLIC_URL ?? 'http://localhost:3000').replace(/\/$/, '');
    return `${base}/cadastro`;
  }

  /** O que a página pública precisa para se montar. */
  config() {
    const pix = pixDoAmbiente();
    return {
      titulo: process.env.CADASTRO_TITULO || 'Missão Católica Santo Angelus',
      lema: '"Ser o sustento para o corpo e para a alma"',
      urlFormulario: this.urlFormulario,
      pix: pix
        ? { chave: pix.chave, nome: pix.nome, copiaECola: gerarPixCopiaECola(pix) }
        : null,
    };
  }

  /** QR code em PNG. `largura` em pixels (maior para imprimir). */
  qrcodePng(texto: string, largura = 600) {
    return QRCode.toBuffer(texto, {
      type: 'png',
      width: Math.min(Math.max(largura, 200), 2000),
      margin: 2,
      errorCorrectionLevel: 'M',
      color: { dark: '#5C1A28', light: '#FFFFFF' },
    });
  }

  qrcodeFormulario(largura?: number) {
    return this.qrcodePng(this.urlFormulario, largura);
  }

  qrcodePix(valor?: number, largura?: number) {
    const pix = pixDoAmbiente();
    if (!pix) throw new BadRequestException('A chave PIX ainda não foi configurada.');
    return this.qrcodePng(gerarPixCopiaECola({ ...pix, valor }), largura);
  }

  private limitarPorIp(ip: string) {
    const agora = Date.now();
    const recentes = (this.enviosPorIp.get(ip) ?? []).filter((t) => agora - t < JANELA_MS);
    if (recentes.length >= LIMITE_POR_IP) {
      throw new HttpException(
        'Muitos envios seguidos. Aguarde alguns minutos e tente de novo.',
        HttpStatus.TOO_MANY_REQUESTS,
      );
    }
    recentes.push(agora);
    this.enviosPorIp.set(ip, recentes);
    // Limpeza simples para o mapa não crescer sem fim.
    if (this.enviosPorIp.size > 5000) this.enviosPorIp.clear();
  }

  /**
   * Cadastro vindo do QR code. Telefone novo vira doador; telefone já
   * cadastrado não tem os dados sobrescritos (qualquer um pode digitar um
   * número), só ganha a doação informada como pendente para o admin conferir.
   */
  async cadastrar(dto: CadastroPublicoDto, ip: string) {
    const resposta = {
      mensagem: 'Obrigado por fazer parte da missão. Em breve entraremos em contato. Deus abençoe!',
    };
    // Campo invisível: só robôs preenchem. Finge sucesso e ignora.
    if (dto.site) return resposta;
    this.limitarPorIp(ip);

    const telefone = normalizarTelefone(dto.telefone);
    if (!telefone) throw new BadRequestException('Telefone inválido. Informe DDD + número.');
    if (dto.tipoDoacao === 'FINANCEIRA' && dto.valor !== undefined && dto.valor <= 0) {
      throw new BadRequestException('Informe um valor maior que zero.');
    }

    let doador = await this.prisma.doador.findUnique({ where: { telefone } });
    const jaExistia = Boolean(doador);
    if (!doador) {
      doador = await this.prisma.doador.create({
        data: {
          nome: dto.nome.trim(),
          telefone,
          email: dto.email?.trim() || null,
          endereco: dto.endereco?.trim() || null,
          tipoDoacao: dto.tipoDoacao,
          frequencia: dto.frequencia,
          valorEstimado: dto.tipoDoacao === 'FINANCEIRA' ? dto.valor ?? null : null,
          observacoes: dto.observacoes?.trim() || null,
          consentimentoWhatsapp: dto.consentimentoWhatsapp,
          consentimentoEm: dto.consentimentoWhatsapp ? new Date() : null,
          origem: 'FORMULARIO_WEB',
        },
      });
    }

    // A doação que a pessoa disse que vai fazer entra como PENDENTE:
    // só conta no dashboard depois que o admin confirmar o recebimento.
    const temValor = dto.tipoDoacao === 'FINANCEIRA' && (dto.valor ?? 0) > 0;
    const temItens = dto.tipoDoacao === 'ITENS_BENS' && Boolean(dto.itens?.trim());
    let doacaoId: string | null = null;
    if (temValor || temItens) {
      const doacao = await this.prisma.doacao.create({
        data: {
          doadorId: doador.id,
          tipo: dto.tipoDoacao,
          valor: temValor ? dto.valor : null,
          formaPagamento: temValor ? 'PIX' : null,
          descricaoItens: temItens ? dto.itens!.trim() : null,
          dataDoacao: new Date(),
          observacoes: 'Informada no formulário de cadastro (QR code). Confira o recebimento.',
        },
      });
      doacaoId = doacao.id;
    }

    await this.audit.registrar({
      entidade: 'Doador',
      entidadeId: doador.id,
      acao: jaExistia ? 'CADASTRO_WEB_REPETIDO' : 'CRIAR_VIA_FORMULARIO_WEB',
      depois: jaExistia ? { doacaoId, nomeInformado: dto.nome.trim() } : { ...doador, doacaoId },
    });
    this.logger.log(
      `${jaExistia ? 'Telefone já cadastrado' : 'Novo doador'} pelo formulário web: ${doador.id}`,
    );
    return resposta;
  }
}
