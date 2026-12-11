/**
 * Santo Angelus — envia cada resposta do formulário de cadastro de doadores
 * para a API (POST /api/integracoes/google-forms).
 *
 * Instalação (no Google Forms):
 *   1. Menu ⋮ > Editor de scripts. Cole este arquivo inteiro.
 *   2. Em "Configurações do projeto" > "Propriedades do script", crie:
 *        API_URL        = https://SEU-DOMINIO/api/integracoes/google-forms
 *        WEBHOOK_SECRET = (o mesmo valor de FORMS_WEBHOOK_SECRET do backend)
 *   3. Em "Acionadores" (ícone de relógio), adicione:
 *        Função: aoEnviarFormulario · Evento: Do formulário · Ao enviar formulário
 *   4. Rode `testarConexao` uma vez para autorizar o script.
 *
 * Os títulos das perguntas do formulário devem bater com MAPA_PERGUNTAS
 * (sem diferenciar maiúsculas/acentos). Ajuste o mapa se mudar os títulos.
 */

var MAPA_PERGUNTAS = {
  'nome completo': 'nome',
  'telefone (whatsapp)': 'telefone',
  'e-mail': 'email',
  'endereco': 'endereco',
  'como deseja ajudar?': 'tipoDoacao',
  'com que frequencia?': 'frequencia',
  'valor estimado (r$)': 'valorEstimado',
  'autoriza contato pelo whatsapp?': 'consentimentoWhatsapp',
  'observacoes': 'observacoes'
};

function normalizar_(texto) {
  return String(texto || '')
    .normalize('NFD')
    .replace(/[̀-ͯ]/g, '')
    .toLowerCase()
    .trim();
}

function aoEnviarFormulario(e) {
  var resposta = e.response;
  var corpo = { responseId: resposta.getId() };

  resposta.getItemResponses().forEach(function (item) {
    var campo = MAPA_PERGUNTAS[normalizar_(item.getItem().getTitle())];
    if (!campo) return;
    var valor = item.getResponse();
    corpo[campo] = Array.isArray(valor) ? valor.join(', ') : String(valor);
  });

  enviar_(corpo);
}

function enviar_(corpo) {
  var props = PropertiesService.getScriptProperties();
  var url = props.getProperty('API_URL');
  var segredo = props.getProperty('WEBHOOK_SECRET');

  var opcoes = {
    method: 'post',
    contentType: 'application/json',
    headers: { 'X-Webhook-Secret': segredo },
    payload: JSON.stringify(corpo),
    muteHttpExceptions: true
  };

  // Até 3 tentativas: a API é idempotente por responseId.
  for (var tentativa = 1; tentativa <= 3; tentativa++) {
    var r = UrlFetchApp.fetch(url, opcoes);
    var codigo = r.getResponseCode();
    if (codigo >= 200 && codigo < 300) {
      console.log('Doador enviado: ' + r.getContentText());
      return;
    }
    console.warn('Tentativa ' + tentativa + ' falhou (' + codigo + '): ' + r.getContentText());
    if (codigo >= 400 && codigo < 500) break; // erro de dados: não adianta repetir
    Utilities.sleep(2000 * tentativa);
  }
  throw new Error('Não foi possível enviar a resposta para a API.');
}

/** Envia um doador de teste para validar URL e segredo. */
function testarConexao() {
  enviar_({
    responseId: 'teste-' + new Date().getTime(),
    nome: 'Teste Apps Script',
    telefone: '(81) 90000-0000',
    tipoDoacao: 'Financeira',
    frequencia: 'Mensal',
    consentimentoWhatsapp: 'Não'
  });
}
