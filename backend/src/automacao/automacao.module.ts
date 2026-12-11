import { Controller, HttpCode, Injectable, Logger, Module, Post } from '@nestjs/common';
import { Cron } from '@nestjs/schedule';
import { Roles } from '../auth/decorators';
import { EventosModule } from '../eventos/eventos.module';
import { EventosService } from '../eventos/eventos.service';
import { LembretesModule } from '../lembretes/lembretes.module';
import { LembretesService } from '../lembretes/lembretes.service';

/**
 * Automação de envios (roda dentro da API, a cada 10 minutos):
 *  1. eventos agendados (todo domingo, Natal, datas específicas);
 *  2. lembretes de doação recorrente vencidos (semanal, mensal...).
 * Desligue com AUTOMACAO_ATIVA=false (ex.: em uma segunda réplica da API).
 */
@Injectable()
export class AutomacaoService {
  private readonly logger = new Logger(AutomacaoService.name);
  private rodando = false;

  constructor(
    private readonly lembretes: LembretesService,
    private readonly eventos: EventosService,
  ) {}

  @Cron('0 */10 * * * *')
  async agendado() {
    if (process.env.AUTOMACAO_ATIVA === 'false') return;
    await this.executar();
  }

  async executar() {
    if (this.rodando) return { emExecucao: true };
    this.rodando = true;
    try {
      const agora = new Date();
      const eventos = await this.eventos.executarAgendados(agora);
      const { gerados, enviados } = await this.lembretes.processar(agora);
      if (eventos || gerados || enviados) {
        this.logger.log(
          `Automação: ${eventos} evento(s) disparado(s), ${gerados} lembrete(s) gerado(s), ${enviados} enviado(s).`,
        );
      }
      return { eventosDisparados: eventos, lembretesGerados: gerados, lembretesEnviados: enviados };
    } catch (e) {
      this.logger.error(`Automação falhou: ${(e as Error).message}`);
      throw e;
    } finally {
      this.rodando = false;
    }
  }
}

@Controller('automacao')
export class AutomacaoController {
  constructor(private readonly service: AutomacaoService) {}

  /** Roda a automação agora, sem esperar o próximo ciclo de 10 minutos. */
  @Roles('ADMIN')
  @Post('executar')
  @HttpCode(200)
  executar() {
    return this.service.executar();
  }
}

@Module({
  imports: [LembretesModule, EventosModule],
  controllers: [AutomacaoController],
  providers: [AutomacaoService],
})
export class AutomacaoModule {}
