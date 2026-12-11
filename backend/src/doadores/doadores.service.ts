import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { FrequenciaDoacao, Prisma } from '@prisma/client';
import { AuditService } from '../audit/audit.service';
import { UsuarioLogado } from '../auth/decorators';
import { proximasDatas, somarFrequencia } from '../common/agenda';
import { num } from '../common/json';
import { calcularPeriodicidade } from '../common/periodicidade';
import { normalizarTelefone } from '../common/telefone';
import { LembretesService } from '../lembretes/lembretes.service';
import { PrismaService } from '../prisma/prisma.service';
import { AtualizarDoadorDto, CriarDoadorDto } from './doador.dto';

@Injectable()
export class DoadoresService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly audit: AuditService,
    private readonly lembretes: LembretesService,
  ) {}

  listar(busca?: string, ativo?: boolean) {
    const where: Prisma.DoadorWhereInput = {};
    if (ativo !== undefined) where.ativo = ativo;
    if (busca?.trim()) {
      const termo = busca.trim();
      const digitos = termo.replace(/\D/g, '');
      where.OR = [
        { nome: { contains: termo, mode: 'insensitive' } },
        ...(digitos.length >= 4 ? [{ telefone: { contains: digitos } }] : []),
      ];
    }
    return this.prisma.doador.findMany({ where, orderBy: { nome: 'asc' } });
  }

  async obter(id: string) {
    const doador = await this.prisma.doador.findUnique({ where: { id } });
    if (!doador) throw new NotFoundException('Doador não encontrado.');
    return doador;
  }

  async criar(dto: CriarDoadorDto, u: UsuarioLogado) {
    this.exigirAdminParaAutomacao(dto.lembreteAutomatico, u);
    const usuarioId = u.id;
    const telefone = this.telefoneValido(dto.telefone);
    try {
      const doador = await this.prisma.doador.create({
        data: {
          ...dto,
          telefone,
          origem: 'APP',
          consentimentoEm: dto.consentimentoWhatsapp ? new Date() : null,
        },
      });
      await this.audit.registrar({
        entidade: 'Doador',
        entidadeId: doador.id,
        acao: 'CRIAR',
        usuarioId,
        depois: doador,
      });
      return doador;
    } catch (e) {
      throw this.traduzirErro(e);
    }
  }

  async atualizar(id: string, dto: AtualizarDoadorDto, u: UsuarioLogado) {
    this.exigirAdminParaAutomacao(dto.lembreteAutomatico, u);
    const usuarioId = u.id;
    const antes = await this.obter(id);
    const data: Prisma.DoadorUpdateInput = { ...dto };
    if (dto.telefone !== undefined) data.telefone = this.telefoneValido(dto.telefone);
    if (dto.consentimentoWhatsapp && !antes.consentimentoWhatsapp) {
      data.consentimentoEm = new Date();
    }
    try {
      const depois = await this.prisma.doador.update({ where: { id }, data });
      await this.audit.registrar({
        entidade: 'Doador',
        entidadeId: id,
        acao: 'ATUALIZAR',
        usuarioId,
        antes,
        depois,
      });
      if (dto.frequencia && dto.frequencia !== antes.frequencia) {
        await this.lembretes.recalcular(id);
        return this.obter(id);
      }
      return depois;
    } catch (e) {
      throw this.traduzirErro(e);
    }
  }

  /** Doadores não são apagados para preservar o histórico de doações: são inativados. */
  async inativar(id: string, usuarioId: string) {
    const antes = await this.obter(id);
    const depois = await this.prisma.doador.update({
      where: { id },
      data: { ativo: false },
    });
    await this.audit.registrar({
      entidade: 'Doador',
      entidadeId: id,
      acao: 'INATIVAR',
      usuarioId,
      antes,
      depois,
    });
    return depois;
  }

  /** Primeira/última doação, total e periodicidade observada do doador. */
  async resumo(id: string) {
    await this.obter(id);
    const doacoes = await this.prisma.doacao.findMany({
      where: { doadorId: id, status: 'CONFIRMADA' },
      select: { dataDoacao: true, valor: true },
      orderBy: { dataDoacao: 'asc' },
    });
    const datas = doacoes.map((d) => d.dataDoacao);
    const pendentes = await this.prisma.doacao.count({
      where: { doadorId: id, status: 'PENDENTE' },
    });
    return {
      primeiraDoacao: datas[0] ?? null,
      ultimaDoacao: datas[datas.length - 1] ?? null,
      quantidade: doacoes.length,
      totalDoado: doacoes.reduce((s, d) => s + num(d.valor), 0),
      periodicidade: calcularPeriodicidade(datas),
      pendentes,
    };
  }

  /**
   * Prévia para o admin antes de aprovar uma troca de frequência:
   * última doação, próximo lembrete atual e como fica com a nova frequência.
   */
  async agenda(id: string, frequencia?: FrequenciaDoacao) {
    const doador = await this.obter(id);
    const nova = frequencia ?? doador.frequencia;
    const ultima = await this.prisma.doacao.findFirst({
      where: { doadorId: id, status: 'CONFIRMADA' },
      orderBy: { dataDoacao: 'desc' },
      select: { dataDoacao: true },
    });
    const base = ultima?.dataDoacao ?? null;
    const agora = new Date();
    const proximoNovo = base ? somarFrequencia(base, nova) : null;
    return {
      frequenciaAtual: doador.frequencia,
      frequenciaNova: nova,
      ultimaDoacao: base,
      proximoLembreteAtual: doador.proximoLembrete,
      proximoLembreteNovo: proximoNovo,
      /** Com a nova frequência o doador já está atrasado: o lembrete sai no próximo ciclo. */
      atrasado: proximoNovo !== null && proximoNovo <= agora,
      /** Datas seguintes (sempre futuras), se ele não doar antes. */
      proximasDatas: base ? proximasDatas(base, nova, 4, agora) : [],
      lembreteAutomatico: doador.lembreteAutomatico,
      podeReceber: doador.ativo && doador.consentimentoWhatsapp,
    };
  }

  /** Admin aprova a troca de frequência: atualiza o doador e já recalcula a data. */
  async alterarFrequencia(
    id: string,
    frequencia: FrequenciaDoacao,
    lembreteAutomatico: boolean | undefined,
    u: UsuarioLogado,
  ) {
    const antes = await this.obter(id);
    await this.prisma.doador.update({
      where: { id },
      data: { frequencia, lembreteAutomatico },
    });
    await this.lembretes.recalcular(id);
    const depois = await this.obter(id);
    await this.audit.registrar({
      entidade: 'Doador',
      entidadeId: id,
      acao: 'ALTERAR_FREQUENCIA',
      usuarioId: u.id,
      antes: { frequencia: antes.frequencia, proximoLembrete: antes.proximoLembrete, lembreteAutomatico: antes.lembreteAutomatico },
      depois: { frequencia: depois.frequencia, proximoLembrete: depois.proximoLembrete, lembreteAutomatico: depois.lembreteAutomatico },
    });
    return depois;
  }

  private exigirAdminParaAutomacao(valor: boolean | undefined, u: UsuarioLogado) {
    if (valor !== undefined && u.papel !== 'ADMIN') {
      throw new ForbiddenException('Só o administrador aprova o envio automático de lembretes.');
    }
  }

  private telefoneValido(raw: string) {
    const tel = normalizarTelefone(raw);
    if (!tel) throw new BadRequestException('Telefone inválido. Use DDD + número.');
    return tel;
  }

  private traduzirErro(e: unknown) {
    if (e instanceof Prisma.PrismaClientKnownRequestError && e.code === 'P2002') {
      return new ConflictException('Já existe um doador com este telefone.');
    }
    return e;
  }
}
