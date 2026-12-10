import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import '../utils/validators.dart';

class DadosCnhOcr {
  final String? nome;
  final String? cpf;
  final String? categoria;
  final DateTime? validadeCnh;
  final String textoBruto;

  const DadosCnhOcr({
    this.nome,
    this.cpf,
    this.categoria,
    this.validadeCnh,
    required this.textoBruto,
  });

  bool get temAlgumDado =>
      (nome != null && nome!.isNotEmpty) ||
      (cpf != null && cpf!.length == 11) ||
      categoria != null ||
      validadeCnh != null;
}

class CnhOcrService {
  static Future<DadosCnhOcr> lerImagemCnh(String imagePath) async {
    final inputImage = InputImage.fromFilePath(imagePath);
    final textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);

    try {
      final recognizedText = await textRecognizer.processImage(inputImage);
      return analisarTextoCnh(recognizedText.text);
    } finally {
      await textRecognizer.close();
    }
  }

  static DadosCnhOcr analisarTextoCnh(String texto) {
    final normalizado = _normalizarTexto(texto);

    return DadosCnhOcr(
      nome: _extrairNome(normalizado),
      cpf: _extrairCpf(normalizado),
      categoria: _extrairCategoria(normalizado),
      validadeCnh: _extrairDataValidade(normalizado),
      textoBruto: texto,
    );
  }

  static String _normalizarTexto(String texto) {
    return texto.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  }

  static String? _extrairCpf(String texto) {
    final comMascara = RegExp(
      r'(\d{3})[.\s-]?(\d{3})[.\s-]?(\d{3})[-.\s]?(\d{2})',
    ).allMatches(texto);

    for (final m in comMascara) {
      final digits = '${m.group(1)}${m.group(2)}${m.group(3)}${m.group(4)}';
      if (digits.length == 11 && Validators.validarCpf(digits)) {
        return digits;
      }
    }

    final continuo = RegExp(r'(?<!\d)(\d{11})(?!\d)').allMatches(texto);
    for (final m in continuo) {
      final digits = m.group(1)!;
      if (Validators.validarCpf(digits)) {
        return digits;
      }
    }

    return null;
  }

  static String? _extrairCategoria(String texto) {
    final linhas = texto
        .split('\n')
        .map((l) => l.trim().toUpperCase())
        .where((l) => l.isNotEmpty)
        .toList();

    // 1. Campo explícito "CAT. HAB." / "CATEGORIA" / "9 CAT" (frente da CNH antiga e nova)
    for (int i = 0; i < linhas.length; i++) {
      final l = linhas[i];
      if (l.contains('CAT') && (l.contains('HAB') || l.contains('EGORIA') || l.startsWith('9'))) {
        // Remove o próprio rótulo para não confundir letras do rótulo com categoria
        final semRotulo = l
            .replaceAll(RegExp(r'\b(9|CAT\.?|HAB\.?|CATEGORIA|HABILITACAO|HABILITAÇÃO)\b'), ' ')
            .trim();

        final naMesmaLinha = _buscarTokenCategoriaIsolado(semRotulo);
        if (naMesmaLinha != null) {
          return _mapearCategoriaSuportada(naMesmaLinha);
        }

        // Verifica até 2 linhas abaixo (muito comum no OCR em bloco da CNH)
        for (int offset = 1; offset <= 2 && (i + offset) < linhas.length; offset++) {
          final prox = linhas[i + offset];
          if (_ehLinhaCabecalhoTabelaCategorias(prox)) continue;
          final naProxima = _buscarTokenCategoriaIsolado(prox);
          if (naProxima != null) {
            return _mapearCategoriaSuportada(naProxima);
          }
        }
      }
    }

    // 2. Modelo CNH 2022+ (tabela inferior): categoria acompanhada de data DD/MM/AAAA na mesma linha
    // Ex: "D 15/08/2023 15/08/2033" ou "AB 10/02/2018 10/02/2028"
    final catsComData = <String>[];
    for (final l in linhas) {
      if (_ehLinhaCabecalhoTabelaCategorias(l)) continue;
      final m = RegExp(r'^(AB|AC|AD|AE|A|B|C|D|E)\s+\d{2}/\d{2}/\d{4}').firstMatch(l);
      if (m != null) {
        catsComData.add(_mapearCategoriaSuportada(m.group(1)!));
      }
    }
    if (catsComData.isNotEmpty) {
      return _combinarCategoriasEncontradas(catsComData);
    }

    // 3. Linha isolada contendo APENAS uma categoria válida (ex: "AB", "D", "AE")
    // Ignorando linhas que listam várias categorias juntas ("A B C D E" ou "ACC A B C D E")
    for (final l in linhas) {
      if (_ehLinhaCabecalhoTabelaCategorias(l)) continue;
      if (RegExp(r'^(AB|AC|AD|AE|A|B|C|D|E)$').hasMatch(l)) {
        return _mapearCategoriaSuportada(l);
      }
    }

    return null;
  }

  static bool _ehLinhaCabecalhoTabelaCategorias(String linha) {
    // Ignora cabeçalhos fixos impressos no formulário da CNH ("ACC A B C D E" ou "A B C D E")
    if (linha.contains('ACC')) return true;
    final tokens = RegExp(r'\b[A-E]\b').allMatches(linha).length;
    return tokens >= 3;
  }

  static String? _buscarTokenCategoriaIsolado(String trecho) {
    if (_ehLinhaCabecalhoTabelaCategorias(trecho)) return null;
    final m = RegExp(r'(?:^|[\s:|/-])(AB|AC|AD|AE|A|B|C|D|E)(?:$|[\s:|/-])').firstMatch(trecho);
    return m?.group(1);
  }

  static String _combinarCategoriasEncontradas(List<String> cats) {
    if (cats.contains('E')) return 'E';
    if (cats.contains('D')) return 'D';
    if (cats.contains('C')) return 'C';
    if (cats.contains('A') && cats.contains('B')) return 'AB';
    if (cats.contains('AB')) return 'AB';
    if (cats.contains('B')) return 'B';
    if (cats.contains('A')) return 'A';
    return cats.first;
  }

  static String _mapearCategoriaSuportada(String rawCat) {
    final c = rawCat.toUpperCase();
    if (c == 'AE') return 'E';
    if (c == 'AD') return 'D';
    if (c == 'AC') return 'C';
    if (const ['A', 'B', 'AB', 'C', 'D', 'E'].contains(c)) return c;
    return 'D';
  }

  static String? _extrairNome(String texto) {
    const palavrasIgnoradas = [
      'REPUBLICA',
      'REPÚBLICA',
      'FEDERATIVA',
      'BRASIL',
      'CARTEIRA',
      'NACIONAL',
      'HABILITACAO',
      'HABILITAÇÃO',
      'DETRAN',
      'SENATRAN',
      'DENATRAN',
      'MINISTERIO',
      'MINISTÉRIO',
      'INFRAESTRUTURA',
      'TRANSPORTES',
      'VALIDA',
      'VÁLIDA',
      'TERRITORIO',
      'TERRITÓRIO',
      'ASSINATURA',
      'PORTADOR',
      'NOME',
      'FILIACAO',
      'FILIAÇÃO',
      'OBSERVACOES',
      'OBSERVAÇÕES',
      'PERMISSAO',
      'PERMISSÃO',
      'DATA',
      'EMISSAO',
      'EMISSÃO',
      'VALIDADE',
      'NASCIMENTO',
      'IDENTIDADE',
      'REGISTRO',
      'LOCAL',
      'PROIBIDO',
      'PLASTIFICAR',
      'DOCUMENTO',
      'OFICIAL',
    ];

    final linhas = texto.split('\n');

    for (int i = 0; i < linhas.length; i++) {
      final l = linhas[i].trim().toUpperCase();
      if (l == 'NOME' ||
          l.startsWith('NOME ') ||
          l.contains('2 NOME') ||
          l.contains('NOME E SOBRENOME')) {
        final resto = l.replaceFirst(RegExp(r'^.*NOME[:\s]*'), '').trim();
        if (_ehNomeValido(resto, palavrasIgnoradas)) {
          return resto;
        }
        if (i + 1 < linhas.length) {
          final proxima = linhas[i + 1].trim().toUpperCase();
          if (_ehNomeValido(proxima, palavrasIgnoradas)) {
            return proxima;
          }
        }
      }
    }

    for (final linha in linhas) {
      final limpa = linha.trim().toUpperCase();
      if (_ehNomeValido(limpa, palavrasIgnoradas)) {
        return limpa;
      }
    }

    return null;
  }

  static bool _ehNomeValido(String candidato, List<String> ignorar) {
    if (candidato.length < 6 || candidato.length > 70) return false;
    if (!RegExp(r'^[A-ZÀ-Ú]{2,}(?:\s+(?:D[AEIOU]S?|E|[A-ZÀ-Ú]{2,})){1,6}$')
        .hasMatch(candidato)) {
      return false;
    }
    for (final p in ignorar) {
      if (candidato.contains(p)) return false;
    }
    return true;
  }

  static DateTime? _extrairDataValidade(String texto) {
    final candidatos = <DateTime>[];

    for (final m in RegExp(r'\b(\d{2})/(\d{2})/(\d{4})\b').allMatches(texto)) {
      final dt = _validarDataValidade(
        int.tryParse(m.group(3)!),
        int.tryParse(m.group(2)!),
        int.tryParse(m.group(1)!),
      );
      if (dt != null) candidatos.add(dt);
    }

    if (candidatos.isEmpty) return null;
    candidatos.sort((a, b) => b.compareTo(a));
    return candidatos.first;
  }

  static DateTime? _validarDataValidade(int? y, int? m, int? d) {
    if (y == null || m == null || d == null) return null;
    if (y < 2022 || y > 2045 || m < 1 || m > 12 || d < 1 || d > 31) {
      return null;
    }
    return DateTime(y, m, d);
  }
}
