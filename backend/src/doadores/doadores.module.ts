import { Module } from '@nestjs/common';
import { LembretesModule } from '../lembretes/lembretes.module';
import { DoadoresController } from './doadores.controller';
import { DoadoresService } from './doadores.service';

@Module({
  imports: [LembretesModule],
  controllers: [DoadoresController],
  providers: [DoadoresService],
  exports: [DoadoresService],
})
export class DoadoresModule {}
