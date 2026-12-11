import { PartialType, OmitType } from '@nestjs/mapped-types';
import { FormaPagamento, StatusDoacao, TipoDoacao } from '@prisma/client';
import { Type } from 'class-transformer';
import {
  IsBoolean,
  IsDateString,
  IsEnum,
  IsInt,
  IsNumber,
  IsOptional,
  IsPositive,
  IsString,
  IsUUID,
  Max,
  Min,
  MinLength,
} from 'class-validator';

export class CriarDoacaoDto {
  @IsUUID()
  doadorId: string;

  @IsOptional()
  @IsUUID()
  eventoId?: string;

  @IsEnum(TipoDoacao)
  tipo: TipoDoacao;

  @IsOptional()
  @IsNumber({ maxDecimalPlaces: 2 })
  @IsPositive()
  valor?: number;

  @IsOptional()
  @IsString()
  descricaoItens?: string;

  @IsOptional()
  @IsEnum(FormaPagamento)
  formaPagamento?: FormaPagamento;

  /** Data em que a doação aconteceu (ISO 8601). */
  @IsDateString()
  dataDoacao: string;

  @IsOptional()
  @IsString()
  observacoes?: string;

  @IsOptional()
  @IsString()
  comprovanteUrl?: string;

  /** Atalho para quem recebeu a doação em mãos: já registra como confirmada. */
  @IsOptional()
  @IsBoolean()
  confirmar?: boolean;
}

export class AtualizarDoacaoDto extends PartialType(
  OmitType(CriarDoacaoDto, ['confirmar'] as const),
) {}

export class CancelarDoacaoDto {
  @IsString()
  @MinLength(3)
  motivo: string;
}

export class FiltroDoacoesDto {
  @IsOptional() @IsUUID() doadorId?: string;
  @IsOptional() @IsUUID() eventoId?: string;
  @IsOptional() @IsEnum(StatusDoacao) status?: StatusDoacao;
  @IsOptional() @IsEnum(TipoDoacao) tipo?: TipoDoacao;
  @IsOptional() @IsDateString() de?: string;
  @IsOptional() @IsDateString() ate?: string;

  @IsOptional() @Type(() => Number) @IsInt() @Min(1)
  pagina = 1;

  @IsOptional() @Type(() => Number) @IsInt() @Min(1) @Max(200)
  porPagina = 50;
}
