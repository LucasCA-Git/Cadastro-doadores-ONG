import { Module } from '@nestjs/common';
import { LembretesModule } from '../lembretes/lembretes.module';
import { DoacoesController } from './doacoes.controller';
import { DoacoesService } from './doacoes.service';

@Module({
  imports: [LembretesModule],
  controllers: [DoacoesController],
  providers: [DoacoesService],
})
export class DoacoesModule {}
