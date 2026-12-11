/**
 * Dados de exemplo para apresentar o dashboard. Rode com: npm run seed
 * Não use em produção.
 */
import { FormaPagamento, PrismaClient, TipoDoacao } from '@prisma/client';
import { proximoEnvioEvento, somarFrequencia } from '../src/common/agenda';

const prisma = new PrismaClient();

const doadores = [
  { nome: 'Maria de Fátima Souza', telefone: '5581999991111', tipoDoacao: 'FINANCEIRA', frequencia: 'MENSAL', valor: 50 },
  { nome: 'Supermercado Bom Preço', telefone: '5581988882222', tipoDoacao: 'ITENS_BENS', frequencia: 'MENSAL', valor: 0 },
  { nome: 'João Pedro Alves', telefone: '5581977773333', tipoDoacao: 'SERVICOS_VOLUNTARIADO', frequencia: 'UNICA', valor: 0 },
  { nome: 'Ana Beatriz Lima', telefone: '5581966664444', tipoDoacao: 'FINANCEIRA', frequencia: 'SEMANAL', valor: 20 },
  { nome: 'Carlos Henrique Melo', telefone: '5581955555555', tipoDoacao: 'FINANCEIRA', frequencia: 'ANUAL', valor: 600 },
] as const;

async function main() {
  if ((await prisma.doador.count()) > 0) {
    console.log('Banco já possui doadores; seed ignorado.');
    return;
  }

  const hoje = new Date();
  for (const [i, d] of doadores.entries()) {
    const doador = await prisma.doador.create({
      data: {
        nome: d.nome,
        telefone: d.telefone,
        tipoDoacao: d.tipoDoacao,
        frequencia: d.frequencia,
        valorEstimado: d.valor || null,
        consentimentoWhatsapp: i !== 2,
        consentimentoEm: i !== 2 ? hoje : null,
        origem: i % 2 ? 'GOOGLE_FORMS' : 'APP',
        // Ana já tem o envio automático de lembretes aprovado pelo admin.
        lembreteAutomatico: i === 3,
      },
    });

    const passoDias = { MENSAL: 30, SEMANAL: 7, ANUAL: 365, UNICA: 9999 }[d.frequencia];
    let ultimaConfirmada: Date | null = null;
    for (let dias = 5; dias < 400; dias += passoDias) {
      const data = new Date(hoje.getTime() - dias * 86_400_000);
      const tipo: TipoDoacao = d.tipoDoacao;
      await prisma.doacao.create({
        data: {
          doadorId: doador.id,
          tipo,
          valor: tipo === 'FINANCEIRA' ? d.valor : null,
          descricaoItens: tipo === 'ITENS_BENS' ? 'Cesta básica (10 kg)' : null,
          formaPagamento: tipo === 'FINANCEIRA' ? ('PIX' as FormaPagamento) : null,
          dataDoacao: data,
          status: dias < 10 ? 'PENDENTE' : 'CONFIRMADA',
          confirmadoEm: dias < 10 ? null : data,
        },
      });
      if (dias >= 10 && (!ultimaConfirmada || data > ultimaConfirmada)) ultimaConfirmada = data;
    }
    // Próximo lembrete = última doação confirmada + frequência.
    await prisma.doador.update({
      where: { id: doador.id },
      data: { proximoLembrete: ultimaConfirmada ? somarFrequencia(ultimaConfirmada, d.frequencia) : null },
    });
  }

  const agenda = { recorrencia: 'SEMANAL' as const, diaSemana: 0, horaEnvio: '09:00', datasEnvio: [] };
  await prisma.evento.create({
    data: {
      ...agenda,
      automacaoAtiva: true,
      proximoEnvio: proximoEnvioEvento(agenda, hoje),
      oracao: 'Senhor, abençoa cada mão que se estende para ajudar o próximo. Amém.',
      nome: 'Domingo da Misericórdia',
      descricao: 'Arrecadação para a Sopa Santa Dulce e São Francisco.',
      dataEvento: new Date(hoje.getTime() + 10 * 86_400_000),
      mensagem:
        'Olá, {{nome}}! Neste {{evento}} a Missão Santo Angelus conta com você. Sua doação vira sustento para o corpo e para a alma. 🙏',
      whatsappTemplate: 'convite_evento_doacao',
      metaValor: 3000,
    },
  });

  console.log('Seed concluído.');
}

main()
  .catch((e) => {
    console.error(e);
    process.exit(1);
  })
  .finally(() => prisma.$disconnect());
