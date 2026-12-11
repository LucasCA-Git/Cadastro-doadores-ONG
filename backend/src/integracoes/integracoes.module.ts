import {
  Body,
  CanActivate,
  Controller,
  ExecutionContext,
  HttpCode,
  Injectable,
  Module,
  Post,
  UnauthorizedException,
  UseGuards,
} from '@nestjs/common';
import { timingSafeEqual } from 'crypto';
import { Public } from '../auth/decorators';
import { RespostaFormsDto } from './google-forms.dto';
import { GoogleFormsService } from './google-forms.service';

/**
 * Confere o segredo compartilhado com o Apps Script.
 * Por ser um guard, roda antes da validação do corpo: quem não tem o
 * segredo recebe 401 sem ver as regras de validação.
 */
@Injectable()
export class SegredoFormsGuard implements CanActivate {
  canActivate(ctx: ExecutionContext): boolean {
    const recebido: string | undefined = ctx
      .switchToHttp()
      .getRequest()
      .headers['x-webhook-secret'];
    const esperado = process.env.FORMS_WEBHOOK_SECRET;
    if (recebido && esperado) {
      const a = Buffer.from(recebido);
      const b = Buffer.from(esperado);
      if (a.length === b.length && timingSafeEqual(a, b)) return true;
    }
    throw new UnauthorizedException('Segredo do webhook inválido.');
  }
}

@Controller('integracoes')
export class IntegracoesController {
  constructor(private readonly forms: GoogleFormsService) {}

  /** Chamado pelo Apps Script a cada envio do formulário de cadastro. */
  @Public()
  @UseGuards(SegredoFormsGuard)
  @Post('google-forms')
  @HttpCode(200)
  googleForms(@Body() dto: RespostaFormsDto) {
    return this.forms.receber(dto);
  }
}

@Module({
  controllers: [IntegracoesController],
  providers: [GoogleFormsService],
})
export class IntegracoesModule {}
