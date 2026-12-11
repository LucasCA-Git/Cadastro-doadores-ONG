/**
 * Página pública de cadastro (aberta pelo QR code). HTML único, sem
 * dependências externas: busca a configuração e envia o cadastro para a API.
 */
export const PAGINA_CADASTRO = /* html */ `<!DOCTYPE html>
<html lang="pt-BR">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="robots" content="noindex">
<title>Seja doador — Santo Angelus</title>
<style>
  :root { --bordo:#7A1E2C; --bordo-esc:#4A0D18; --dourado:#C08A3E; --fundo:#FAF6F0;
          --texto:#2B2B2B; --suave:#6F6A64; --erro:#B3261E; --ok:#2E7D32; }
  * { box-sizing: border-box; }
  body { margin:0; font-family: system-ui, -apple-system, "Segoe UI", Roboto, sans-serif;
         background: var(--fundo); color: var(--texto); }
  header { background: linear-gradient(135deg, var(--bordo), var(--bordo-esc)); color:#fff;
           text-align:center; padding: 36px 20px 64px; border-radius: 0 0 28px 28px; }
  .selo { width:72px; height:72px; margin:0 auto 12px; border-radius:50%; border:2px solid var(--dourado);
          background: rgba(255,255,255,.15); display:flex; align-items:center; justify-content:center; font-size:34px; }
  header h1 { margin:0; font-size: 22px; }
  header p { margin:6px 0 0; font-style: italic; opacity:.8; font-size: 13px; }
  main { max-width: 520px; margin: -40px auto 32px; padding: 0 16px; }
  .cartao { background:#fff; border-radius:16px; padding: 22px 18px; box-shadow: 0 6px 24px rgba(0,0,0,.08); margin-bottom: 16px; }
  h2 { font-size: 18px; margin: 0 0 4px; }
  .sub { color: var(--suave); font-size: 13px; margin: 0 0 18px; }
  .secao { font-size: 12px; font-weight: 700; letter-spacing: .8px; color: var(--dourado);
           text-transform: uppercase; margin: 20px 0 10px; }
  label { display:block; font-size: 14px; font-weight: 600; margin: 12px 0 6px; }
  input, select, textarea { width:100%; padding: 12px; font-size: 16px; border:1px solid #D9D4CE;
           border-radius: 10px; background:#fff; color: var(--texto); font-family: inherit; }
  input:focus, select:focus, textarea:focus { outline: 2px solid var(--bordo); border-color: transparent; }
  .opcoes { display:grid; gap:8px; }
  .opcao { display:flex; gap:10px; align-items:center; padding: 12px; border:1px solid #D9D4CE; border-radius:10px;
           font-weight: 500; margin:0; cursor:pointer; }
  .opcao input { width:auto; margin:0; accent-color: var(--bordo); }
  .opcao:has(input:checked) { border-color: var(--bordo); background: #F7EDEE; }
  .check { display:flex; gap:10px; align-items:flex-start; font-weight: 400; font-size: 14px; }
  .check input { width:auto; margin-top: 3px; accent-color: var(--bordo); }
  .oculto { display:none !important; }
  .armadilha { position:absolute; left:-9999px; }
  button { width:100%; padding: 14px; font-size: 16px; font-weight: 700; color:#fff; background: var(--bordo);
           border:0; border-radius: 12px; margin-top: 20px; cursor:pointer; }
  button:disabled { opacity: .6; }
  button.secundario { background:#fff; color: var(--bordo); border:1px solid var(--bordo); margin-top: 10px; padding: 10px; font-size: 14px; }
  .msg { padding: 12px; border-radius: 10px; margin-top: 14px; font-size: 14px; }
  .msg.erro { background: #FBEAEA; color: var(--erro); }
  .pix { text-align:center; }
  .pix img { width: 220px; height: 220px; margin: 8px auto; display:block; }
  .copia { font-family: ui-monospace, monospace; font-size: 11px; word-break: break-all; background:#F4F1EC;
           padding: 10px; border-radius: 8px; text-align:left; }
  .sucesso { text-align:center; }
  .sucesso .icone { font-size: 48px; color: var(--ok); }
  small { color: var(--suave); }
</style>
</head>
<body>
<header>
  <div class="selo">✝</div>
  <h1 id="titulo">Missão Católica Santo Angelus</h1>
  <p id="lema">"Ser o sustento para o corpo e para a alma"</p>
</header>
<main>
  <section class="cartao" id="cartaoForm">
    <h2>Seja um doador</h2>
    <p class="sub">Preencha seus dados. Leva menos de 2 minutos.</p>
    <form id="form" novalidate>
      <div class="secao">Seus dados</div>
      <label for="nome">Nome completo *</label>
      <input id="nome" name="nome" autocomplete="name" required minlength="3" maxlength="120">
      <label for="telefone">WhatsApp com DDD *</label>
      <input id="telefone" name="telefone" type="tel" inputmode="tel" autocomplete="tel" placeholder="(81) 99999-9999" required>
      <label for="email">E-mail</label>
      <input id="email" name="email" type="email" autocomplete="email">
      <label for="endereco">Endereço / bairro</label>
      <input id="endereco" name="endereco" autocomplete="street-address" maxlength="250">

      <div class="secao">Como você quer ajudar?</div>
      <div class="opcoes">
        <label class="opcao"><input type="radio" name="tipoDoacao" value="FINANCEIRA" checked> 💰 Dinheiro (PIX)</label>
        <label class="opcao"><input type="radio" name="tipoDoacao" value="ITENS_BENS"> 🧺 Itens (cesta básica, roupas...)</label>
        <label class="opcao"><input type="radio" name="tipoDoacao" value="SERVICOS_VOLUNTARIADO"> 🙋 Serviço / voluntariado</label>
      </div>

      <label for="frequencia">Com que frequência?</label>
      <select id="frequencia" name="frequencia">
        <option value="UNICA">Só desta vez</option>
        <option value="SEMANAL">Toda semana</option>
        <option value="MENSAL" selected>Todo mês</option>
        <option value="TRIMESTRAL">A cada 3 meses</option>
        <option value="ANUAL">Uma vez por ano</option>
      </select>

      <div id="blocoValor">
        <label for="valor">Valor que pretende doar (R$)</label>
        <input id="valor" name="valor" inputmode="decimal" placeholder="50,00">
      </div>
      <div id="blocoItens" class="oculto">
        <label for="itens">O que pretende doar?</label>
        <input id="itens" name="itens" maxlength="300" placeholder="Ex.: 1 cesta básica por mês">
      </div>

      <label for="observacoes">Quer deixar algum recado?</label>
      <textarea id="observacoes" name="observacoes" rows="2" maxlength="500"></textarea>

      <label class="check"><input type="checkbox" id="consentimento" checked>
        Aceito receber pelo WhatsApp lembretes e convites da missão. Posso pedir para sair quando quiser.</label>

      <input class="armadilha" name="site" tabindex="-1" autocomplete="off" aria-hidden="true">
      <div id="erro" class="msg erro oculto" role="alert"></div>
      <button id="enviar" type="submit">Quero ser doador</button>
    </form>
  </section>

  <section class="cartao sucesso oculto" id="cartaoSucesso">
    <div class="icone">✔</div>
    <h2>Cadastro recebido!</h2>
    <p class="sub" id="msgSucesso">Obrigado por fazer parte da missão. Deus abençoe!</p>
  </section>

  <section class="cartao pix oculto" id="cartaoPix">
    <h2>Doe pelo PIX</h2>
    <p class="sub">Aponte a câmera do app do banco ou use o "copia e cola".</p>
    <img id="pixQr" alt="QR code PIX da missão">
    <div><small>Chave: <strong id="pixChave"></strong></small></div>
    <div><small id="pixNome"></small></div>
    <p class="copia" id="pixCopia"></p>
    <button class="secundario" id="copiar" type="button">Copiar código PIX</button>
  </section>
</main>
<script>
(function () {
  var $ = function (id) { return document.getElementById(id); };
  var form = $('form');

  fetch('/api/publico/config').then(function (r) { return r.json(); }).then(function (c) {
    if (c.titulo) { $('titulo').textContent = c.titulo; document.title = 'Seja doador — ' + c.titulo; }
    if (c.lema) $('lema').textContent = c.lema;
    if (c.pix) {
      $('pixQr').src = '/api/publico/pix/qrcode.png?largura=440';
      $('pixChave').textContent = c.pix.chave;
      $('pixNome').textContent = c.pix.nome;
      $('pixCopia').textContent = c.pix.copiaECola;
      $('cartaoPix').classList.remove('oculto');
    }
  }).catch(function () {});

  $('copiar').addEventListener('click', function () {
    var texto = $('pixCopia').textContent;
    var ok = function () { $('copiar').textContent = 'Copiado! Cole no app do banco'; };
    if (navigator.clipboard) navigator.clipboard.writeText(texto).then(ok, ok);
    else { var r = document.createRange(); r.selectNode($('pixCopia'));
           getSelection().removeAllRanges(); getSelection().addRange(r); document.execCommand('copy'); ok(); }
  });

  function tipoAtual() { return form.querySelector('input[name=tipoDoacao]:checked').value; }
  function atualizarTipo() {
    var t = tipoAtual();
    $('blocoValor').classList.toggle('oculto', t !== 'FINANCEIRA');
    $('blocoItens').classList.toggle('oculto', t !== 'ITENS_BENS');
  }
  form.querySelectorAll('input[name=tipoDoacao]').forEach(function (r) { r.addEventListener('change', atualizarTipo); });

  // Máscara simples: (81) 99999-9999
  $('telefone').addEventListener('input', function (e) {
    var d = e.target.value.replace(/\\D/g, '').slice(0, 11);
    var f = d.length > 2 ? '(' + d.slice(0, 2) + ') ' + d.slice(2) : d;
    if (d.length > 7) f = '(' + d.slice(0, 2) + ') ' + d.slice(2, d.length - 4) + '-' + d.slice(-4);
    e.target.value = f;
  });

  // "1.234,56", "150,75" ou "150.75" -> número
  function lerValor(texto) {
    var t = (texto || '').replace(/[^\\d,.]/g, '');
    if (!t) return undefined;
    if (t.indexOf(',') >= 0) t = t.replace(/\\./g, '').replace(',', '.');
    var n = Number(t);
    return isFinite(n) ? Math.round(n * 100) / 100 : NaN;
  }

  function erro(msg) { $('erro').textContent = msg; $('erro').classList.remove('oculto'); }

  form.addEventListener('submit', function (e) {
    e.preventDefault();
    $('erro').classList.add('oculto');
    var nome = $('nome').value.trim();
    var digitos = $('telefone').value.replace(/\\D/g, '');
    if (nome.length < 3) return erro('Informe seu nome completo.');
    if (digitos.length < 10) return erro('Informe o WhatsApp com DDD.');
    var tipo = tipoAtual();
    var valor = tipo === 'FINANCEIRA' ? lerValor($('valor').value) : undefined;
    if (typeof valor === 'number' && (isNaN(valor) || valor <= 0)) return erro('Valor inválido.');

    var corpo = {
      nome: nome, telefone: digitos, email: $('email').value.trim(), endereco: $('endereco').value.trim(),
      tipoDoacao: tipo, frequencia: $('frequencia').value, valor: valor,
      itens: tipo === 'ITENS_BENS' ? $('itens').value.trim() : '',
      observacoes: $('observacoes').value.trim(), consentimentoWhatsapp: $('consentimento').checked,
      site: form.site.value
    };
    $('enviar').disabled = true; $('enviar').textContent = 'Enviando...';
    fetch('/api/publico/cadastro', { method: 'POST', headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(corpo) })
      .then(function (r) { return r.json().then(function (d) { return { ok: r.ok, d: d }; }); })
      .then(function (res) {
        if (!res.ok) {
          var m = res.d && res.d.message; throw new Error(Array.isArray(m) ? m[0] : (m || 'Não foi possível enviar.'));
        }
        $('msgSucesso').textContent = res.d.mensagem;
        $('cartaoForm').classList.add('oculto');
        $('cartaoSucesso').classList.remove('oculto');
        window.scrollTo(0, 0);
      })
      .catch(function (err) { erro(err.message || 'Sem conexão. Tente de novo.'); })
      .finally(function () { $('enviar').disabled = false; $('enviar').textContent = 'Quero ser doador'; });
  });
})();
</script>
</body>
</html>`;
