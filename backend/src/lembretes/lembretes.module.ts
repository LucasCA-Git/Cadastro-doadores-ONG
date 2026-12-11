import {
  Controller,
  Get,
  HttpCode,
  Module,
  Param,
  ParseUUIDPipe,
  Post,
  Query,
} from '@nestjs/common';
import { Roles, UsuarioAtual, UsuarioLogado } from '../auth/decorators';
import { LembretesService } from './lembretes.service';

@Controller('lembretes')
export class LembretesController {
  constructor(private readonly service: LembretesService) {}

  /** GET /api/lembretes?status=AGUARDANDO_APROVACAO */
  @Get()
  listar(@Query('status') status?: string) {
    return this.service.listar(status);
  }

  @Get('pendentes/total')
  async pendentes() {
    return { total: await this.service.contarPendentes() };
  }

  @Roles('ADMIN')
  @Post('aprovar-todos')
  @HttpCode(200)
  aprovarTodos(@UsuarioAtual() u: UsuarioLogado) {
    return this.service.aprovarTodos(u);
  }

  /** Roda a automação agora (normalmente roda sozinha a cada 10 minutos). */
  @Roles('ADMIN')
  @Post('processar')
  @HttpCode(200)
  processar() {
    return this.service.processar();
  }

  @Roles('ADMIN')
  @Post(':id/aprovar')
  @HttpCode(200)
  aprovar(@Param('id', ParseUUIDPipe) id: string, @UsuarioAtual() u: UsuarioLogado) {
    return this.service.decidir(id, true, u);
  }

  @Roles('ADMIN')
  @Post(':id/ignorar')
  @HttpCode(200)
  ignorar(@Param('id', ParseUUIDPipe) id: string, @UsuarioAtual() u: UsuarioLogado) {
    return this.service.decidir(id, false, u);
  }
}

@Module({
  controllers: [LembretesController],
  providers: [LembretesService],
  exports: [LembretesService],
})
export class LembretesModule {}
