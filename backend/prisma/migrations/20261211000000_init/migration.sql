-- CreateEnum
CREATE TYPE "Papel" AS ENUM ('ADMIN', 'OPERADOR');

-- CreateEnum
CREATE TYPE "TipoDoacao" AS ENUM ('FINANCEIRA', 'ITENS_BENS', 'SERVICOS_VOLUNTARIADO');

-- CreateEnum
CREATE TYPE "FrequenciaDoacao" AS ENUM ('UNICA', 'SEMANAL', 'MENSAL', 'TRIMESTRAL', 'ANUAL');

-- CreateEnum
CREATE TYPE "OrigemCadastro" AS ENUM ('APP', 'GOOGLE_FORMS');

-- CreateEnum
CREATE TYPE "StatusDoacao" AS ENUM ('PENDENTE', 'CONFIRMADA', 'CANCELADA');

-- CreateEnum
CREATE TYPE "FormaPagamento" AS ENUM ('PIX', 'DINHEIRO', 'CARTAO', 'TRANSFERENCIA', 'BOLETO', 'OUTRO');

-- CreateEnum
CREATE TYPE "StatusEvento" AS ENUM ('RASCUNHO', 'ENVIANDO', 'CONCLUIDO', 'CANCELADO');

-- CreateEnum
CREATE TYPE "StatusEnvio" AS ENUM ('PENDENTE', 'ENVIADO', 'ENTREGUE', 'LIDO', 'FALHOU');

-- CreateTable
CREATE TABLE "Usuario" (
    "id" TEXT NOT NULL,
    "nome" TEXT NOT NULL,
    "email" TEXT NOT NULL,
    "senhaHash" TEXT NOT NULL,
    "papel" "Papel" NOT NULL DEFAULT 'OPERADOR',
    "ativo" BOOLEAN NOT NULL DEFAULT true,
    "criadoEm" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "Usuario_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "Doador" (
    "id" TEXT NOT NULL,
    "nome" TEXT NOT NULL,
    "telefone" TEXT NOT NULL,
    "email" TEXT,
    "endereco" TEXT,
    "tipoDoacao" "TipoDoacao" NOT NULL,
    "frequencia" "FrequenciaDoacao" NOT NULL,
    "valorEstimado" DECIMAL(12,2),
    "ativo" BOOLEAN NOT NULL DEFAULT true,
    "observacoes" TEXT,
    "origem" "OrigemCadastro" NOT NULL DEFAULT 'APP',
    "consentimentoWhatsapp" BOOLEAN NOT NULL DEFAULT false,
    "consentimentoEm" TIMESTAMP(3),
    "formsResponseId" TEXT,
    "dataCadastro" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "atualizadoEm" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "Doador_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "Doacao" (
    "id" TEXT NOT NULL,
    "doadorId" TEXT NOT NULL,
    "eventoId" TEXT,
    "tipo" "TipoDoacao" NOT NULL,
    "valor" DECIMAL(12,2),
    "descricaoItens" TEXT,
    "formaPagamento" "FormaPagamento",
    "dataDoacao" TIMESTAMP(3) NOT NULL,
    "status" "StatusDoacao" NOT NULL DEFAULT 'PENDENTE',
    "observacoes" TEXT,
    "comprovanteUrl" TEXT,
    "criadoPorId" TEXT,
    "confirmadoPorId" TEXT,
    "confirmadoEm" TIMESTAMP(3),
    "motivoCancelamento" TEXT,
    "criadoEm" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "atualizadoEm" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "Doacao_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "Evento" (
    "id" TEXT NOT NULL,
    "nome" TEXT NOT NULL,
    "descricao" TEXT,
    "dataEvento" TIMESTAMP(3) NOT NULL,
    "mensagem" TEXT NOT NULL,
    "whatsappTemplate" TEXT,
    "idiomaTemplate" TEXT NOT NULL DEFAULT 'pt_BR',
    "metaValor" DECIMAL(12,2),
    "status" "StatusEvento" NOT NULL DEFAULT 'RASCUNHO',
    "filtroApenasAtivos" BOOLEAN NOT NULL DEFAULT true,
    "filtroTipoDoacao" "TipoDoacao",
    "filtroFrequencia" "FrequenciaDoacao",
    "disparadoEm" TIMESTAMP(3),
    "criadoEm" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "atualizadoEm" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "Evento_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "EnvioMensagem" (
    "id" TEXT NOT NULL,
    "eventoId" TEXT NOT NULL,
    "doadorId" TEXT NOT NULL,
    "telefone" TEXT NOT NULL,
    "status" "StatusEnvio" NOT NULL DEFAULT 'PENDENTE',
    "waMessageId" TEXT,
    "erro" TEXT,
    "tentativas" INTEGER NOT NULL DEFAULT 0,
    "enviadoEm" TIMESTAMP(3),
    "atualizadoEm" TIMESTAMP(3) NOT NULL,
    "criadoEm" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "EnvioMensagem_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "AuditLog" (
    "id" TEXT NOT NULL,
    "entidade" TEXT NOT NULL,
    "entidadeId" TEXT NOT NULL,
    "acao" TEXT NOT NULL,
    "usuarioId" TEXT,
    "antes" JSONB,
    "depois" JSONB,
    "criadoEm" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "AuditLog_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE UNIQUE INDEX "Usuario_email_key" ON "Usuario"("email");

-- CreateIndex
CREATE UNIQUE INDEX "Doador_telefone_key" ON "Doador"("telefone");

-- CreateIndex
CREATE UNIQUE INDEX "Doador_formsResponseId_key" ON "Doador"("formsResponseId");

-- CreateIndex
CREATE INDEX "Doador_ativo_idx" ON "Doador"("ativo");

-- CreateIndex
CREATE INDEX "Doacao_doadorId_dataDoacao_idx" ON "Doacao"("doadorId", "dataDoacao");

-- CreateIndex
CREATE INDEX "Doacao_status_dataDoacao_idx" ON "Doacao"("status", "dataDoacao");

-- CreateIndex
CREATE INDEX "Doacao_eventoId_idx" ON "Doacao"("eventoId");

-- CreateIndex
CREATE UNIQUE INDEX "EnvioMensagem_waMessageId_key" ON "EnvioMensagem"("waMessageId");

-- CreateIndex
CREATE INDEX "EnvioMensagem_status_idx" ON "EnvioMensagem"("status");

-- CreateIndex
CREATE UNIQUE INDEX "EnvioMensagem_eventoId_doadorId_key" ON "EnvioMensagem"("eventoId", "doadorId");

-- CreateIndex
CREATE INDEX "AuditLog_entidade_entidadeId_idx" ON "AuditLog"("entidade", "entidadeId");

-- AddForeignKey
ALTER TABLE "Doacao" ADD CONSTRAINT "Doacao_doadorId_fkey" FOREIGN KEY ("doadorId") REFERENCES "Doador"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "Doacao" ADD CONSTRAINT "Doacao_eventoId_fkey" FOREIGN KEY ("eventoId") REFERENCES "Evento"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "Doacao" ADD CONSTRAINT "Doacao_criadoPorId_fkey" FOREIGN KEY ("criadoPorId") REFERENCES "Usuario"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "Doacao" ADD CONSTRAINT "Doacao_confirmadoPorId_fkey" FOREIGN KEY ("confirmadoPorId") REFERENCES "Usuario"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "EnvioMensagem" ADD CONSTRAINT "EnvioMensagem_eventoId_fkey" FOREIGN KEY ("eventoId") REFERENCES "Evento"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "EnvioMensagem" ADD CONSTRAINT "EnvioMensagem_doadorId_fkey" FOREIGN KEY ("doadorId") REFERENCES "Doador"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "AuditLog" ADD CONSTRAINT "AuditLog_usuarioId_fkey" FOREIGN KEY ("usuarioId") REFERENCES "Usuario"("id") ON DELETE SET NULL ON UPDATE CASCADE;

