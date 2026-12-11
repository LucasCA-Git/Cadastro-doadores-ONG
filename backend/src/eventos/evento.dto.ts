import { PartialType } from '@nestjs/mapped-types';
import {
  FrequenciaDoacao,
  RecorrenciaEvento,
  StatusEvento,
  TipoDoacao,
} from '@prisma/client';
import {
  IsArray,
  IsBoolean,
  IsDateString,
  IsEnum,
  IsInt,
  IsNumber,
  IsOptional,
  IsPositive,
  IsString,
  Matches,
  Max,
  MaxLength,
  Min,
  MinLength,
} from 'class-validator';

export class CriarEventoDto {
  @IsString()
  @MinLength(3)
  @MaxLength(120)
  nome: string;

  @IsOptional()
  @IsString()
  descricao?: string;

  @IsDateString()
  dataEvento: string;

  /** Texto do pedido. Aceita {{nome}} e {{evento}}. */
  @IsString()
  @MinLength(10)
  @MaxLength(1000)
  mensagem: string;

  /** Oração enviada antes do pedido (parâmetro {{3}} do template). */
  @IsOptional()
  @IsString()
  @MaxLength(900)
  oracao?: string | null;

  /** Imagem do cabeçalho: caminho devolvido por POST /api/uploads ou URL pública. */
  @IsOptional()
  @IsString()
  imagemUrl?: string | null;

  /** Nome do template aprovado na Meta (ex.: convite_evento_doacao). */
  @IsOptional()
  @Matches(/^[a-z0-9_]+$/, { message: 'Template: só letras minúsculas, números e _' })
  whatsappTemplate?: string;

  @IsOptional()
  @IsString()
  idiomaTemplate?: string;

  @IsOptional()
  @IsNumber({ maxDecimalPlaces: 2 })
  @IsPositive()
  metaValor?: number;

  @IsOptional() @IsBoolean() filtroApenasAtivos?: boolean;
  @IsOptional() @IsEnum(TipoDoacao) filtroTipoDoacao?: TipoDoacao | null;
  @IsOptional() @IsEnum(FrequenciaDoacao) filtroFrequencia?: FrequenciaDoacao | null;

  // ---- Agendamento automático ----

  @IsOptional()
  @IsEnum(RecorrenciaEvento)
  recorrencia?: RecorrenciaEvento;

  /** 0 = domingo ... 6 = sábado (para SEMANAL). */
  @IsOptional()
  @IsInt()
  @Min(0)
  @Max(6)
  diaSemana?: number | null;

  /** HH:mm, horário de Brasília. */
  @IsOptional()
  @Matches(/^([01]\d|2[0-3]):[0-5]\d$/, { message: 'Horário no formato HH:mm' })
  horaEnvio?: string;

  /** Datas de envio (DATAS) ou dia/mês de referência (ANUAL). ISO 8601. */
  @IsOptional()
  @IsArray()
  @IsDateString({}, { each: true })
  datasEnvio?: string[];

  @IsOptional()
  @IsBoolean()
  automacaoAtiva?: boolean;
}

export class AtualizarEventoDto extends PartialType(CriarEventoDto) {
  @IsOptional()
  @IsEnum(StatusEvento)
  status?: StatusEvento;
}
