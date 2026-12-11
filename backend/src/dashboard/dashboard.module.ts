import { Controller, Get, Module, Query } from '@nestjs/common';
import { DashboardService } from './dashboard.service';

@Controller('dashboard')
export class DashboardController {
  constructor(private readonly service: DashboardService) {}

  /** GET /api/dashboard?de=2026-01-01&ate=2026-12-31&agrupamento=mes */
  @Get()
  resumo(
    @Query('de') de?: string,
    @Query('ate') ate?: string,
    @Query('agrupamento') agrupamento?: string,
  ) {
    return this.service.resumo({ de, ate, agrupamento });
  }
}

@Module({
  controllers: [DashboardController],
  providers: [DashboardService],
})
export class DashboardModule {}
