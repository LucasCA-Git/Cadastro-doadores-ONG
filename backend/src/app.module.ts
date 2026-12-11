import { Module } from '@nestjs/common';
import { ConfigModule } from '@nestjs/config';
import { APP_GUARD } from '@nestjs/core';
import { ScheduleModule } from '@nestjs/schedule';
import { ServeStaticModule } from '@nestjs/serve-static';
import { AuditModule } from './audit/audit.module';
import { AutomacaoModule } from './automacao/automacao.module';
import { CadastroModule } from './cadastro/cadastro.module';
import { PASTA_UPLOADS } from './eventos/eventos.module';
import { LembretesModule } from './lembretes/lembretes.module';
import { AuthGuard } from './auth/auth.guard';
import { AuthModule } from './auth/auth.module';
import { DashboardModule } from './dashboard/dashboard.module';
import { DoacoesModule } from './doacoes/doacoes.module';
import { DoadoresModule } from './doadores/doadores.module';
import { EventosModule } from './eventos/eventos.module';
import { HealthController } from './health.controller';
import { IntegracoesModule } from './integracoes/integracoes.module';
import { PrismaModule } from './prisma/prisma.module';
import { WhatsappModule } from './whatsapp/whatsapp.module';

@Module({
  imports: [
    ConfigModule.forRoot({ isGlobal: true }),
    ScheduleModule.forRoot(),
    // Imagens dos eventos: GET /uploads/<arquivo> (precisa ser público para a Meta baixar).
    ServeStaticModule.forRoot({ rootPath: PASTA_UPLOADS, serveRoot: '/uploads' }),
    PrismaModule,
    AuditModule,
    AuthModule,
    DoadoresModule,
    DoacoesModule,
    DashboardModule,
    IntegracoesModule,
    WhatsappModule,
    EventosModule,
    LembretesModule,
    AutomacaoModule,
    CadastroModule,
  ],
  controllers: [HealthController],
  providers: [{ provide: APP_GUARD, useClass: AuthGuard }],
})
export class AppModule {}
