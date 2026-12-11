-- CreateEnum
CREATE TYPE "StatusLembrete" AS ENUM ('AGUARDANDO_APROVACAO', 'APROVADO', 'ENVIADO', 'ENTREGUE', 'LIDO', 'FALHOU', 'IGNORADO');

-- CreateEnum
CREATE TYPE "RecorrenciaEvento" AS ENUM ('NENHUMA', 'SEMANAL', 'ANUAL', 'DATAS');

-- DropIndex
DROP INDEX "EnvioMensagem_eventoId_doadorId_key";

-- AlterTable
ALTER TABLE "Doador" ADD COLUMN     "lembreteAutomatico" BOOLEAN NOT NULL DEFAULT false,
ADD COLUMN     "proximoLembrete" TIMESTAMP(3);

-- AlterTable
ALTER TABLE "Evento" ADD COLUMN     "automacaoAtiva" BOOLEAN NOT NULL DEFAULT false,
ADD COLUMN     "datasEnvio" TIMESTAMP(3)[],
ADD COLUMN     "diaSemana" INTEGER,
ADD COLUMN     "horaEnvio" TEXT NOT NULL DEFAULT '09:00',
ADD COLUMN     "imagemUrl" TEXT,
ADD COLUMN     "oracao" TEXT,
ADD COLUMN     "proximoEnvio" TIMESTAMP(3),
ADD COLUMN     "recorrencia" "RecorrenciaEvento" NOT NULL DEFAULT 'NENHUMA';

-- AlterTable
ALTER TABLE "EnvioMensagem" ADD COLUMN     "ocorrencia" TEXT NOT NULL DEFAULT 'unica';

-- CreateTable
CREATE TABLE "LembreteDoacao" (
    "id" TEXT NOT NULL,
    "doadorId" TEXT NOT NULL,
    "dataPrevista" TIMESTAMP(3) NOT NULL,
    "frequencia" "FrequenciaDoacao" NOT NULL,
    "status" "StatusLembrete" NOT NULL DEFAULT 'AGUARDANDO_APROVACAO',
    "waMessageId" TEXT,
    "erro" TEXT,
    "aprovadoPorId" TEXT,
    "aprovadoEm" TIMESTAMP(3),
    "enviadoEm" TIMESTAMP(3),
    "criadoEm" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "atualizadoEm" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "LembreteDoacao_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE UNIQUE INDEX "LembreteDoacao_waMessageId_key" ON "LembreteDoacao"("waMessageId");

-- CreateIndex
CREATE INDEX "LembreteDoacao_status_idx" ON "LembreteDoacao"("status");

-- CreateIndex
CREATE UNIQUE INDEX "LembreteDoacao_doadorId_dataPrevista_key" ON "LembreteDoacao"("doadorId", "dataPrevista");

-- CreateIndex
CREATE INDEX "Doador_proximoLembrete_idx" ON "Doador"("proximoLembrete");

-- CreateIndex
CREATE UNIQUE INDEX "EnvioMensagem_eventoId_doadorId_ocorrencia_key" ON "EnvioMensagem"("eventoId", "doadorId", "ocorrencia");

-- AddForeignKey
ALTER TABLE "LembreteDoacao" ADD CONSTRAINT "LembreteDoacao_doadorId_fkey" FOREIGN KEY ("doadorId") REFERENCES "Doador"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

