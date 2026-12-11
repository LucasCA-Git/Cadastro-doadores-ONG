import {
  BadRequestException,
  Body,
  Controller,
  Get,
  HttpCode,
  Module,
  Param,
  ParseUUIDPipe,
  Patch,
  Post,
  Query,
  UploadedFile,
  UseInterceptors,
} from '@nestjs/common';
import { FileInterceptor } from '@nestjs/platform-express';
import { randomUUID } from 'crypto';
import { mkdirSync } from 'fs';
import { diskStorage } from 'multer';
import { extname, join } from 'path';
import { Roles, UsuarioAtual, UsuarioLogado } from '../auth/decorators';
import { DisparoService } from './disparo.service';
import { AtualizarEventoDto, CriarEventoDto } from './evento.dto';
import { EventosService } from './eventos.service';

export const PASTA_UPLOADS = join(process.cwd(), 'uploads');
mkdirSync(PASTA_UPLOADS, { recursive: true });

const TIPOS_IMAGEM = ['image/jpeg', 'image/png', 'image/webp'];

@Controller('eventos')
export class EventosController {
  constructor(private readonly service: EventosService) {}

  @Get()
  listar() {
    return this.service.listar();
  }

  @Get(':id')
  obter(@Param('id', ParseUUIDPipe) id: string) {
    return this.service.obter(id);
  }

  @Get(':id/resumo')
  resumo(@Param('id', ParseUUIDPipe) id: string) {
    return this.service.resumo(id);
  }

  @Get(':id/publico')
  publico(@Param('id', ParseUUIDPipe) id: string) {
    return this.service.publico(id);
  }

  @Get(':id/envios')
  envios(
    @Param('id', ParseUUIDPipe) id: string,
    @Query('status') status?: string,
    @Query('ocorrencia') ocorrencia?: string,
  ) {
    return this.service.envios(id, status, ocorrencia);
  }

  @Roles('ADMIN')
  @Post()
  criar(@Body() dto: CriarEventoDto, @UsuarioAtual() u: UsuarioLogado) {
    return this.service.criar(dto, u);
  }

  @Roles('ADMIN')
  @Patch(':id')
  atualizar(
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: AtualizarEventoDto,
    @UsuarioAtual() u: UsuarioLogado,
  ) {
    return this.service.atualizar(id, dto, u);
  }

  @Roles('ADMIN')
  @Post(':id/disparar')
  @HttpCode(202)
  disparar(@Param('id', ParseUUIDPipe) id: string, @UsuarioAtual() u: UsuarioLogado) {
    return this.service.disparar(id, u);
  }
}

/** Upload da imagem do evento (ex.: foto das pessoas beneficiadas). */
@Controller('uploads')
export class UploadsController {
  @Roles('ADMIN')
  @Post()
  @UseInterceptors(
    FileInterceptor('arquivo', {
      storage: diskStorage({
        destination: PASTA_UPLOADS,
        filename: (_req, file, cb) =>
          cb(null, `${randomUUID()}${extname(file.originalname).toLowerCase() || '.jpg'}`),
      }),
      // A Meta aceita imagens de até 5 MB no cabeçalho do template.
      limits: { fileSize: 5 * 1024 * 1024 },
      fileFilter: (_req, file, cb) =>
        TIPOS_IMAGEM.includes(file.mimetype)
          ? cb(null, true)
          : cb(new BadRequestException('Envie uma imagem JPG, PNG ou WEBP.'), false),
    }),
  )
  enviar(@UploadedFile() arquivo?: Express.Multer.File) {
    if (!arquivo) throw new BadRequestException('Nenhum arquivo recebido (campo "arquivo").');
    return { url: `/uploads/${arquivo.filename}` };
  }
}

@Module({
  controllers: [EventosController, UploadsController],
  providers: [EventosService, DisparoService],
  exports: [EventosService],
})
export class EventosModule {}
