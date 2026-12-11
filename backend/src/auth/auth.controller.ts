import { Body, Controller, Get, HttpCode, Post } from '@nestjs/common';
import { IsEmail, IsString, Matches, MaxLength, MinLength } from 'class-validator';
import { AuthService } from './auth.service';
import { Public, UsuarioAtual, UsuarioLogado } from './decorators';

class LoginDto {
  @IsEmail()
  email: string;

  @IsString()
  @MinLength(6)
  senha: string;
}

class EsqueciSenhaDto {
  @IsEmail()
  email: string;
}

class RedefinirSenhaDto {
  @IsEmail()
  email: string;

  @Matches(/^\d{6}$/, { message: 'O código tem 6 números.' })
  codigo: string;

  @IsString()
  @MinLength(8, { message: 'A nova senha precisa de pelo menos 8 caracteres.' })
  @MaxLength(72)
  novaSenha: string;
}

@Controller('auth')
export class AuthController {
  constructor(private readonly auth: AuthService) {}

  @Public()
  @Post('login')
  @HttpCode(200)
  login(@Body() dto: LoginDto) {
    return this.auth.login(dto.email, dto.senha);
  }

  /** Envia um código de 6 dígitos para o e-mail (resposta sempre igual). */
  @Public()
  @Post('esqueci-senha')
  @HttpCode(200)
  esqueciSenha(@Body() dto: EsqueciSenhaDto) {
    return this.auth.esqueciSenha(dto.email);
  }

  @Public()
  @Post('redefinir-senha')
  @HttpCode(200)
  redefinirSenha(@Body() dto: RedefinirSenhaDto) {
    return this.auth.redefinirSenha(dto.email, dto.codigo, dto.novaSenha);
  }

  @Get('me')
  me(@UsuarioAtual() usuario: UsuarioLogado) {
    return usuario;
  }
}
