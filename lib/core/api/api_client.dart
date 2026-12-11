import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Erro devolvido pela API, já com a mensagem pronta para exibir.
class ApiException implements Exception {
  ApiException(this.mensagem, {this.status});

  final String mensagem;
  final int? status;

  bool get naoAutorizado => status == 401;

  @override
  String toString() => mensagem;
}

/// Cliente HTTP único do app.
///
/// A URL vem de `--dart-define=API_URL=...`. Padrão: `http://localhost:3000/api`.
/// No emulador Android use `--dart-define=API_URL=http://10.0.2.2:3000/api`.
class ApiClient {
  ApiClient({String? baseUrl, http.Client? httpClient})
      : baseUrl = baseUrl ??
            const String.fromEnvironment(
              'API_URL',
              defaultValue: 'http://localhost:3000/api',
            ),
        _http = httpClient ?? http.Client();

  static const _chaveToken = 'auth_token';

  final String baseUrl;
  final http.Client _http;
  String? _token;

  /// Chamado quando a API responde 401 (sessão expirada).
  void Function()? onNaoAutorizado;

  bool get autenticado => _token != null;

  Future<void> carregarToken() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString(_chaveToken);
  }

  Future<void> salvarToken(String? token) async {
    _token = token;
    final prefs = await SharedPreferences.getInstance();
    if (token == null) {
      await prefs.remove(_chaveToken);
    } else {
      await prefs.setString(_chaveToken, token);
    }
  }

  Future<dynamic> get(String caminho, {Map<String, String?>? query}) =>
      _enviar('GET', caminho, query: query);

  Future<dynamic> post(String caminho, [Object? corpo]) =>
      _enviar('POST', caminho, corpo: corpo);

  Future<dynamic> patch(String caminho, Object? corpo) =>
      _enviar('PATCH', caminho, corpo: corpo);

  Future<dynamic> delete(String caminho) => _enviar('DELETE', caminho);

  /// Envia uma imagem (campo "arquivo") e devolve o caminho salvo, ex.: /uploads/abc.jpg.
  Future<String> enviarImagem(List<int> bytes, String nomeArquivo) async {
    final ext = nomeArquivo.split('.').last.toLowerCase();
    final subtipo = ext == 'jpg' ? 'jpeg' : ext;
    final req = http.MultipartRequest('POST', Uri.parse('$baseUrl/uploads'))
      ..files.add(http.MultipartFile.fromBytes(
        'arquivo',
        bytes,
        filename: nomeArquivo,
        contentType: MediaType('image', subtipo),
      ));
    if (_token != null) req.headers['Authorization'] = 'Bearer $_token';

    http.Response resp;
    try {
      resp = await http.Response.fromStream(await _http.send(req));
    } catch (_) {
      throw ApiException('Sem conexão com o servidor.');
    }
    final dados = _tentarJson(utf8.decode(resp.bodyBytes));
    if (resp.statusCode >= 200 && resp.statusCode < 300 && dados is Map) {
      return dados['url'] as String;
    }
    throw ApiException(_mensagemDeErro(dados, resp.statusCode), status: resp.statusCode);
  }

  /// URL completa de um arquivo servido pela API (ex.: imagem de evento).
  String urlArquivo(String caminho) {
    if (caminho.startsWith('http')) return caminho;
    final origem = baseUrl.replaceFirst(RegExp(r'/api/?$'), '');
    return '$origem$caminho';
  }

  Future<dynamic> _enviar(
    String metodo,
    String caminho, {
    Map<String, String?>? query,
    Object? corpo,
  }) async {
    final params = <String, String>{
      for (final e in (query ?? {}).entries)
        if (e.value != null && e.value!.isNotEmpty) e.key: e.value!,
    };
    final uri = Uri.parse('$baseUrl$caminho')
        .replace(queryParameters: params.isEmpty ? null : params);

    final req = http.Request(metodo, uri)
      ..headers['Content-Type'] = 'application/json'
      ..headers['Accept'] = 'application/json';
    if (_token != null) req.headers['Authorization'] = 'Bearer $_token';
    if (corpo != null) req.body = jsonEncode(corpo);

    http.Response resp;
    try {
      resp = await http.Response.fromStream(await _http.send(req));
    } catch (_) {
      throw ApiException(
        'Sem conexão com o servidor. Verifique a internet ou se a API está no ar.',
      );
    }

    final texto = utf8.decode(resp.bodyBytes);
    final dados = texto.isEmpty ? null : _tentarJson(texto);

    if (resp.statusCode >= 200 && resp.statusCode < 300) return dados;

    if (resp.statusCode == 401 && _token != null) {
      await salvarToken(null);
      onNaoAutorizado?.call();
    }
    throw ApiException(_mensagemDeErro(dados, resp.statusCode),
        status: resp.statusCode);
  }

  dynamic _tentarJson(String texto) {
    try {
      return jsonDecode(texto);
    } catch (_) {
      return texto;
    }
  }

  String _mensagemDeErro(dynamic dados, int status) {
    if (dados is Map && dados['message'] != null) {
      final m = dados['message'];
      return m is List ? m.join('\n') : m.toString();
    }
    return 'Erro inesperado (HTTP $status).';
  }
}
