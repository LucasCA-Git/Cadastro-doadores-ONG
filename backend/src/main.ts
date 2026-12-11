import { Logger, ValidationPipe } from '@nestjs/common';
import { NestFactory } from '@nestjs/core';
import { AppModule } from './app.module';

async function bootstrap() {
  // rawBody é necessário para validar a assinatura do webhook da Meta.
  const app = await NestFactory.create(AppModule, { rawBody: true });

  // /cadastro (formulário do QR code) fica fora do /api para o link ser curto.
  app.setGlobalPrefix('api', { exclude: ['cadastro'] });
  // "*" libera qualquer origem; senão, lista separada por vírgula.
  const origens = (process.env.CORS_ORIGINS ?? '*').split(',').map((o) => o.trim());
  app.enableCors({ origin: origens.includes('*') ? true : origens });
  app.useGlobalPipes(
    new ValidationPipe({ whitelist: true, transform: true }),
  );

  const port = Number(process.env.PORT ?? 3000);
  await app.listen(port);
  Logger.log(`API ouvindo em http://localhost:${port}/api`, 'Bootstrap');
}

bootstrap();
