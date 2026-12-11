import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { Prisma, TipoDoacao } from '@prisma/client';
import { AuditService } from '../audit/audit.service';
import { LembretesService } from '../lembretes/lembretes.service';
import { UsuarioLogado } from '../auth/decorators';
import { PrismaService } from '../prisma/prisma.service';
import {
  AtualizarDoacaoDto,
  CriarDoacaoDto,
  FiltroDoacoesDto,
} from './doacao.dto';

const INCLUDE = {
  doador: { select: { id: true, nome: true, telefone: true } },
  evento: { select: { id: true, nome: true } },
  criadoPor: { select: { id: true, nome: true } },
  confirmadoPor: { select: { id: true, nome: true } },
} satisfies Prisma.DoacaoInclude;

@Injectable()
export class DoacoesService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly audit: AuditService,
    private readonly lembretes: LembretesService,
  ) {}

  async listar(f: FiltroDoacoesDto) {
    const where: Prisma.DoacaoWhereInput = {
      doadorId: f.doadorId,
      eventoId: f.eventoId,
      status: f.status,
      tipo: f.tipo,
    };
    if (f.de || f.ate) {
      where.dataDoacao = {
        gte: f.de ? new Date(f.de) : undefined,
        lte: f.ate ? new Date(f.ate) : undefined,
      };
    }
    const [itens, total] = await this.prisma.$transaction([
      this.prisma.doacao.findMany({
        where,
        include: INCLUDE,
        orderBy: [{ dataDoacao: 'desc' }, { criadoEm: 'desc' }],
        skip: (f.pagina - 1) * f.porPagina,
        take: f.porPagina,
      }),
      this.prisma.doacao.count({ where }),
    ]);
    return { itens, total, pagina: f.pagina, porPagina: f.porPagina };
  }

  async obter(id: string) {
    const doacao = await this.prisma.doacao.findUnique({
      where: { id },
      include: INCLUDE,
    });
    if (!doacao) throw new NotFoundException('Doação não encontrada.');
    return doacao;
  }

  async criar(dto: CriarDoacaoDto, usuario: UsuarioLogado) {
    this.validarConteudo(dto.tipo, dto.valor, dto.descricaoItens);
    await this.garantirRelacionamentos(dto.doadorId, dto.eventoId);
    const { confirmar, ...dados } = dto;
    const agora = new Date();

    const criada = await this.prisma.$transaction(async (tx) => {
      const doacao = await tx.doacao.create({
        data: {
          ...dados,
          dataDoacao: new Date(dto.dataDoacao),
          criadoPorId: usuario.id,
          status: confirmar ? 'CONFIRMADA' : 'PENDENTE',
          confirmadoPorId: confirmar ? usuario.id : null,
          confirmadoEm: confirmar ? agora : null,
        },
        include: INCLUDE,
      });
      await this.audit.registrar(
        {
          entidade: 'Doacao',
          entidadeId: doacao.id,
          acao: confirmar ? 'CRIAR_CONFIRMADA' : 'CRIAR',
          usuarioId: usuario.id,
          depois: doacao,
        },
        tx,
      );
      return doacao;
    });
    // A contagem do próximo lembrete parte da última doação confirmada.
    if (confirmar) await this.lembretes.recalcular(criada.doadorId);
    return criada;
  }

  async atualizar(id: string, dto: AtualizarDoacaoDto, usuario: UsuarioLogado) {
    const antes = await this.obter(id);
    if (antes.status !== 'PENDENTE') {
      throw new ConflictException(
        'Só doações pendentes podem ser editadas. Cancele e registre de novo.',
      );
    }
    const tipo = dto.tipo ?? antes.tipo;
    const valor = dto.valor ?? (antes.valor ? Number(antes.valor) : undefined);
    this.validarConteudo(tipo, valor, dto.descricaoItens ?? antes.descricaoItens ?? undefined);
    await this.garantirRelacionamentos(dto.doadorId, dto.eventoId);

    return this.prisma.$transaction(async (tx) => {
      const depois = await tx.doacao.update({
        where: { id },
        data: {
          ...dto,
          dataDoacao: dto.dataDoacao ? new Date(dto.dataDoacao) : undefined,
        },
        include: INCLUDE,
      });
      await this.audit.registrar(
        { entidade: 'Doacao', entidadeId: id, acao: 'ATUALIZAR', usuarioId: usuario.id, antes, depois },
        tx,
      );
      return depois;
    });
  }

  async confirmar(id: string, usuario: UsuarioLogado) {
    const antes = await this.obter(id);
    if (antes.status !== 'PENDENTE') {
      throw new ConflictException(`Doação já está ${antes.status.toLowerCase()}.`);
    }
    const confirmada = await this.prisma.$transaction(async (tx) => {
      // updateMany com status no filtro evita confirmar duas vezes em cliques simultâneos.
      const r = await tx.doacao.updateMany({
        where: { id, status: 'PENDENTE' },
        data: { status: 'CONFIRMADA', confirmadoPorId: usuario.id, confirmadoEm: new Date() },
      });
      if (r.count === 0) throw new ConflictException('Doação alterada por outra pessoa.');
      const depois = await tx.doacao.findUniqueOrThrow({ where: { id }, include: INCLUDE });
      await this.audit.registrar(
        { entidade: 'Doacao', entidadeId: id, acao: 'CONFIRMAR', usuarioId: usuario.id, antes, depois },
        tx,
      );
      return depois;
    });
    await this.lembretes.recalcular(confirmada.doadorId);
    return confirmada;
  }

  async cancelar(id: string, motivo: string, usuario: UsuarioLogado) {
    const antes = await this.obter(id);
    if (antes.status === 'CANCELADA') {
      throw new ConflictException('Doação já está cancelada.');
    }
    if (antes.status === 'CONFIRMADA' && usuario.papel !== 'ADMIN') {
      throw new ForbiddenException('Só administradores cancelam doações confirmadas.');
    }
    const cancelada = await this.prisma.$transaction(async (tx) => {
      const r = await tx.doacao.updateMany({
        where: { id, status: antes.status },
        data: { status: 'CANCELADA', motivoCancelamento: motivo },
      });
      if (r.count === 0) throw new ConflictException('Doação alterada por outra pessoa.');
      const depois = await tx.doacao.findUniqueOrThrow({ where: { id }, include: INCLUDE });
      await this.audit.registrar(
        { entidade: 'Doacao', entidadeId: id, acao: 'CANCELAR', usuarioId: usuario.id, antes, depois },
        tx,
      );
      return depois;
    });
    if (antes.status === 'CONFIRMADA') await this.lembretes.recalcular(cancelada.doadorId);
    return cancelada;
  }

  async historico(id: string) {
    await this.obter(id);
    return this.audit.historico('Doacao', id);
  }

  private validarConteudo(tipo: TipoDoacao, valor?: number, itens?: string) {
    if (tipo === 'FINANCEIRA' && !(valor && valor > 0)) {
      throw new BadRequestException('Doação financeira precisa de valor maior que zero.');
    }
    if (tipo === 'ITENS_BENS' && !itens?.trim()) {
      throw new BadRequestException('Descreva os itens doados.');
    }
  }

  private async garantirRelacionamentos(doadorId?: string, eventoId?: string) {
    if (doadorId && !(await this.prisma.doador.findUnique({ where: { id: doadorId } }))) {
      throw new BadRequestException('Doador não encontrado.');
    }
    if (eventoId && !(await this.prisma.evento.findUnique({ where: { id: eventoId } }))) {
      throw new BadRequestException('Evento não encontrado.');
    }
  }
}
