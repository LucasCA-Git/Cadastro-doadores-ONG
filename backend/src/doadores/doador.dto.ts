import { PartialType } from '@nestjs/mapped-types';
import { FrequenciaDoacao, TipoDoacao } from '@prisma/client';
import { Transform } from 'class-transformer';
import {
  IsBoolean,
  IsEmail,
  IsEnum,
  IsNumber,
  IsOptional,
  IsString,
  MaxLength,
  Min,
  MinLength,
} from 'class-validator';

const vazioParaUndefined = ({ value }: { value: unknown }) =>
  value === '' || value === null ? undefined : value;

export class CriarDoadorDto {
  @IsString()
  @MinLength(2)
  @MaxLength(150)
  nome: string;

  @IsString()
  telefone: string;

  @IsOptional()
  @Transform(vazioParaUndefined)
  @IsEmail()
  email?: string;

  @IsOptional()
  @IsString()
  endereco?: string;

  @IsEnum(TipoDoacao)
  tipoDoacao: TipoDoacao;

  @IsEnum(FrequenciaDoacao)
  frequencia: FrequenciaDoacao;

  @IsOptional()
  @IsNumber({ maxDecimalPlaces: 2 })
  @Min(0)
  valorEstimado?: number;

  @IsOptional()
  @IsBoolean()
  ativo?: boolean;

  @IsOptional()
  @IsString()
  observacoes?: string;

  @IsOptional()
  @IsBoolean()
  consentimentoWhatsapp?: boolean;

  /** Só admin: lembretes deste doador saem sem passar pela fila de aprovação. */
  @IsOptional()
  @IsBoolean()
  lembreteAutomatico?: boolean;
}

export class AtualizarDoadorDto extends PartialType(CriarDoadorDto) {}

/** Troca de frequência aprovada pelo admin (ex.: João passa de semanal para mensal). */
export class AlterarFrequenciaDto {
  @IsEnum(FrequenciaDoacao)
  frequencia: FrequenciaDoacao;

  @IsOptional()
  @IsBoolean()
  lembreteAutomatico?: boolean;
}
