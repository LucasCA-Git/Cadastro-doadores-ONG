import { FrequenciaDoacao, TipoDoacao } from '@prisma/client';
import { Transform } from 'class-transformer';
import {
  IsBoolean,
  IsEmail,
  IsEnum,
  IsNumber,
  IsOptional,
  IsString,
  Max,
  MaxLength,
  MinLength,
} from 'class-validator';

const vazioParaUndefined = ({ value }: { value: unknown }) =>
  value === '' || value === null ? undefined : value;

/** Dados que a pessoa preenche no formulário público (QR code). */
export class CadastroPublicoDto {
  @IsString()
  @MinLength(3, { message: 'Informe seu nome completo.' })
  @MaxLength(120)
  nome: string;

  @IsString()
  @MinLength(10, { message: 'Informe o WhatsApp com DDD.' })
  @MaxLength(25)
  telefone: string;

  @Transform(vazioParaUndefined)
  @IsOptional()
  @IsEmail({}, { message: 'E-mail inválido.' })
  email?: string;

  @Transform(vazioParaUndefined)
  @IsOptional()
  @IsString()
  @MaxLength(250)
  endereco?: string;

  @IsEnum(TipoDoacao, { message: 'Escolha como quer ajudar.' })
  tipoDoacao: TipoDoacao;

  @IsEnum(FrequenciaDoacao, { message: 'Escolha a frequência.' })
  frequencia: FrequenciaDoacao;

  /** Valor que pretende doar (doação financeira). */
  @Transform(vazioParaUndefined)
  @IsOptional()
  @IsNumber({ maxDecimalPlaces: 2 }, { message: 'Valor inválido.' })
  @Max(1_000_000)
  valor?: number;

  /** O que pretende doar (itens: cesta básica, roupas...). */
  @Transform(vazioParaUndefined)
  @IsOptional()
  @IsString()
  @MaxLength(300)
  itens?: string;

  @IsBoolean()
  consentimentoWhatsapp: boolean;

  @Transform(vazioParaUndefined)
  @IsOptional()
  @IsString()
  @MaxLength(500)
  observacoes?: string;

  /** Armadilha para robôs: fica escondido na página e deve chegar vazio. */
  @IsOptional()
  @IsString()
  site?: string;
}
