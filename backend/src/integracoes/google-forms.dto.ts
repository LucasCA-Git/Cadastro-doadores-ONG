import { IsOptional, IsString, MaxLength, MinLength } from 'class-validator';

/**
 * Corpo enviado pelo Apps Script (integrations/google-forms/Code.gs).
 * Os campos de escolha chegam como o rótulo do formulário
 * (ex.: "Mensal", "Itens / Bens", "Sim, autorizo") e são mapeados na API.
 */
export class RespostaFormsDto {
  @IsString()
  @MinLength(1)
  responseId: string;

  @IsString()
  @MinLength(2)
  @MaxLength(150)
  nome: string;

  @IsString()
  telefone: string;

  @IsOptional() @IsString() email?: string;
  @IsOptional() @IsString() endereco?: string;
  @IsOptional() @IsString() tipoDoacao?: string;
  @IsOptional() @IsString() frequencia?: string;
  @IsOptional() valorEstimado?: string | number;
  @IsOptional() consentimentoWhatsapp?: string | boolean;
  @IsOptional() @IsString() observacoes?: string;
}
