import {
  Body,
  Controller,
  Get,
  HttpCode,
  Param,
  ParseUUIDPipe,
  Patch,
  Post,
  Query,
} from '@nestjs/common';
import { UsuarioAtual, UsuarioLogado } from '../auth/decorators';
import {
  AtualizarDoacaoDto,
  CancelarDoacaoDto,
  CriarDoacaoDto,
  FiltroDoacoesDto,
} from './doacao.dto';
import { DoacoesService } from './doacoes.service';

@Controller('doacoes')
export class DoacoesController {
  constructor(private readonly service: DoacoesService) {}

  @Get()
  listar(@Query() filtro: FiltroDoacoesDto) {
    return this.service.listar(filtro);
  }

  @Get(':id')
  obter(@Param('id', ParseUUIDPipe) id: string) {
    return this.service.obter(id);
  }

  @Get(':id/historico')
  historico(@Param('id', ParseUUIDPipe) id: string) {
    return this.service.historico(id);
  }

  @Post()
  criar(@Body() dto: CriarDoacaoDto, @UsuarioAtual() u: UsuarioLogado) {
    return this.service.criar(dto, u);
  }

  @Patch(':id')
  atualizar(
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: AtualizarDoacaoDto,
    @UsuarioAtual() u: UsuarioLogado,
  ) {
    return this.service.atualizar(id, dto, u);
  }

  @Post(':id/confirmar')
  @HttpCode(200)
  confirmar(@Param('id', ParseUUIDPipe) id: string, @UsuarioAtual() u: UsuarioLogado) {
    return this.service.confirmar(id, u);
  }

  @Post(':id/cancelar')
  @HttpCode(200)
  cancelar(
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: CancelarDoacaoDto,
    @UsuarioAtual() u: UsuarioLogado,
  ) {
    return this.service.cancelar(id, dto.motivo, u);
  }
}
