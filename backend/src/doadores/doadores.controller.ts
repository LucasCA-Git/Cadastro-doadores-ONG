import {
  Body,
  Controller,
  Delete,
  Get,
  HttpCode,
  Param,
  ParseUUIDPipe,
  Patch,
  Post,
  Query,
} from '@nestjs/common';
import { FrequenciaDoacao } from '@prisma/client';
import { Roles, UsuarioAtual, UsuarioLogado } from '../auth/decorators';
import { AlterarFrequenciaDto, AtualizarDoadorDto, CriarDoadorDto } from './doador.dto';
import { DoadoresService } from './doadores.service';

@Controller('doadores')
export class DoadoresController {
  constructor(private readonly service: DoadoresService) {}

  @Get()
  listar(@Query('busca') busca?: string, @Query('ativo') ativo?: string) {
    const filtroAtivo = ativo === undefined ? undefined : ativo === 'true';
    return this.service.listar(busca, filtroAtivo);
  }

  @Get(':id')
  obter(@Param('id', ParseUUIDPipe) id: string) {
    return this.service.obter(id);
  }

  @Get(':id/resumo')
  resumo(@Param('id', ParseUUIDPipe) id: string) {
    return this.service.resumo(id);
  }

  /** Prévia: GET /api/doadores/:id/agenda?frequencia=MENSAL */
  @Get(':id/agenda')
  agenda(@Param('id', ParseUUIDPipe) id: string, @Query('frequencia') frequencia?: string) {
    const f = frequencia && frequencia in FrequenciaDoacao ? (frequencia as FrequenciaDoacao) : undefined;
    return this.service.agenda(id, f);
  }

  @Roles('ADMIN')
  @Post(':id/frequencia')
  @HttpCode(200)
  alterarFrequencia(
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: AlterarFrequenciaDto,
    @UsuarioAtual() u: UsuarioLogado,
  ) {
    return this.service.alterarFrequencia(id, dto.frequencia, dto.lembreteAutomatico, u);
  }

  @Post()
  criar(@Body() dto: CriarDoadorDto, @UsuarioAtual() u: UsuarioLogado) {
    return this.service.criar(dto, u);
  }

  @Patch(':id')
  atualizar(
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: AtualizarDoadorDto,
    @UsuarioAtual() u: UsuarioLogado,
  ) {
    return this.service.atualizar(id, dto, u);
  }

  @Delete(':id')
  inativar(@Param('id', ParseUUIDPipe) id: string, @UsuarioAtual() u: UsuarioLogado) {
    return this.service.inativar(id, u.id);
  }
}
