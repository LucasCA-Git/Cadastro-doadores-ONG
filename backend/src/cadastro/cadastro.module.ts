import { Body, Controller, Get, Header, HttpCode, Ip, Module, Post, Query, Res } from '@nestjs/common';
import { Response } from 'express';
import { Public } from '../auth/decorators';
import { CadastroPublicoDto } from './cadastro.dto';
import { CadastroService } from './cadastro.service';
import { PAGINA_CADASTRO } from './pagina';

const lerNumero = (v?: string) => {
  const n = Number(v);
  return Number.isFinite(n) && n > 0 ? n : undefined;
};

/** Página aberta pelo QR code: GET /cadastro (fora do prefixo /api). */
@Controller()
export class PaginaCadastroController {
  @Public()
  @Get('cadastro')
  @Header('Content-Type', 'text/html; charset=utf-8')
  @Header('Cache-Control', 'no-cache')
  pagina() {
    return PAGINA_CADASTRO;
  }
}

/** API pública usada pela página e pelo app. */
@Controller('publico')
export class CadastroPublicoController {
  constructor(private readonly service: CadastroService) {}

  @Public()
  @Get('config')
  config() {
    return this.service.config();
  }

  @Public()
  @Post('cadastro')
  @HttpCode(201)
  cadastrar(@Body() dto: CadastroPublicoDto, @Ip() ip: string) {
    return this.service.cadastrar(dto, ip);
  }

  /** QR code que leva ao formulário (para imprimir e colar na igreja, eventos...). */
  @Public()
  @Get('cadastro/qrcode.png')
  async qrcodeFormulario(
    @Res() res: Response,
    @Query('largura') largura?: string,
    @Query('baixar') baixar?: string,
  ) {
    const png = await this.service.qrcodeFormulario(lerNumero(largura));
    res.type('png');
    if (baixar) res.attachment('qrcode-cadastro-santo-angelus.png');
    res.send(png);
  }

  /** QR code do PIX da ONG (opcionalmente com valor). */
  @Public()
  @Get('pix/qrcode.png')
  async qrcodePix(
    @Res() res: Response,
    @Query('valor') valor?: string,
    @Query('largura') largura?: string,
  ) {
    const png = await this.service.qrcodePix(lerNumero(valor), lerNumero(largura));
    res.type('png').send(png);
  }
}

@Module({
  controllers: [PaginaCadastroController, CadastroPublicoController],
  providers: [CadastroService],
})
export class CadastroModule {}
