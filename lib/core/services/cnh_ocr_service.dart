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
    return texto
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n');
  }

  static String? _extrairCpf(String texto) {
    // 1. Formato padrão com pontos/traço (aceita pequenos ruídos de OCR entre grupos)
    final comMascara = RegExp(
      r'(\d{3})[.\s-]?(\d{3})[.\s-]?(\d{3})[-.\s]?(\d{2})',
    ).allMatches(texto);

    for (final m in comMascara) {
      final digits = '${m.group(1)}${m.group(2)}${m.group(3)}${m.group(4)}';
      if (digits.length == 11 && Validators.validarCpf(digits)) {
        return digits;
      }
    }

    // 2. Sequência contínua de 11 dígitos válidos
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
    final linhas = texto.split('\n');

    // Procura logo após rótulos comuns da CNH ("CAT", "CATEGORIA", "HAB")
    for (int i = 0; i < linhas.length; i++) {
      final l = linhas[i].toUpperCase();
      if (l.contains('CAT') || l.contains('HAB')) {
        final naMesmaLinha =
            RegExp(r'\b(AB|AC|AD|AE|A|B|C|D|E)\b').firstMatch(l);
        if (naMesmaLinha != null) {
          return _mapearCategoriaSuportada(naMesmaLinha.group(1)!);
        }
        if (i + 1 < linhas.length) {
          final naProximaLinha = RegExp(r'\b(AB|AC|AD|AE|A|B|C|D|E)\b')
              .firstMatch(linhas[i + 1].toUpperCase());
          if (naProximaLinha != null) {
            return _mapearCategoriaSuportada(naProximaLinha.group(1)!);
          }
        }
      }
    }

    // Fallback: busca isolada dando prioridade a categorias profissionais (D, E, C, AB)
    for (final cat in const ['D', 'E', 'C', 'AB', 'B', 'A']) {
      if (RegExp(r'(?:^|\s)' + cat + r'(?:\s|$)', multiLine: true)
          .hasMatch(texto.toUpperCase())) {
        return cat;
      }
    }

    return null;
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

    // 1. Se encontrar o rótulo "NOME", verifica a mesma linha ou a linha imediatamente abaixo
    for (int i = 0; i < linhas.length; i++) {
      final l = linhas[i].trim().toUpperCase();
      if (l == 'NOME' || l.startsWith('NOME ') || l.contains('2 NOME') || l.contains('NOME E SOBRENOME')) {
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

    // 2. Fallback: pega a primeira linha limpa que pareça um nome completo em caixa alta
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
    // Precisa ter pelo menos Nome + Sobrenome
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

    // Formato brasileiro DD/MM/AAAA
    for (final m in RegExp(r'\b(\d{2})/(\d{2})/(\d{4})\b').allMatches(texto)) {
      final dt = _validarDataValidade(
        int.tryParse(m.group(3)!),
        int.tryParse(m.group(2)!),
        int.tryParse(m.group(1)!),
      );
      if (dt != null) candidatos.add(dt);
    }

    if (candidatos.isEmpty) return null;
    // Na frente da CNH existem até 4 datas (Nascimento, 1ª Hab., Emissão e Validade).
    // A Validade da CNH é sempre a data mais futura de todas.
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
