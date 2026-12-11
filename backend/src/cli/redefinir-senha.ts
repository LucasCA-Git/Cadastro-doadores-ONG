/**
 * Redefine a senha de um usuário direto no servidor, sem e-mail.
 * Use quando o admin perdeu a senha e o SMTP não está configurado.
 *
 *   Docker:  docker compose exec api node dist/cli/redefinir-senha.js email@ong.org NovaSenha123
 *   Local:   npm run redefinir-senha -- email@ong.org NovaSenha123
 *
 * Também reativa o usuário e encerra as sessões abertas dele.
 */
import { PrismaClient } from '@prisma/client';
import * as bcrypt from 'bcryptjs';

async function main() {
  const [email, senha] = process.argv.slice(2);
  if (!email || !senha) {
    console.error('Uso: redefinir-senha <email> <nova-senha>');
    process.exit(1);
  }
  if (senha.length < 8) {
    console.error('A nova senha precisa de pelo menos 8 caracteres.');
    process.exit(1);
  }

  const prisma = new PrismaClient();
  try {
    const usuario = await prisma.usuario.findUnique({ where: { email: email.toLowerCase() } });
    if (!usuario) {
      console.error(`Nenhum usuário com o e-mail ${email}.`);
      process.exit(1);
    }
    await prisma.usuario.update({
      where: { id: usuario.id },
      data: { senhaHash: await bcrypt.hash(senha, 10), senhaAlteradaEm: new Date(), ativo: true },
    });
    await prisma.auditLog.create({
      data: {
        entidade: 'Usuario',
        entidadeId: usuario.id,
        acao: 'REDEFINIR_SENHA',
        depois: { via: 'linha_de_comando' },
      },
    });
    console.log(`Senha de ${usuario.email} (${usuario.papel}) redefinida.`);
  } finally {
    await prisma.$disconnect();
  }
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
