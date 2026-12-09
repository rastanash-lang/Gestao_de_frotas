class DadosCnhLida {
  final String? nome;
  final String? cpf;
  final String? categoria;
  final DateTime? validadeCnh;
  final String rawPayload;

  const DadosCnhLida({
    this.nome,
    this.cpf,
    this.categoria,
    this.validadeCnh,
    required this.rawPayload,
  });

  bool get temAlgumDado =>
      (nome != null && nome!.isNotEmpty) ||
      (cpf != null && cpf!.length == 11) ||
      categoria != null ||
      validadeCnh != null;
}

class CnhQrParserService {
  static DadosCnhLida extrair(String rawPayload) {
    final texto = rawPayload.trim();

    // 1. Extração de CPF (11 dígitos com ou sem máscara)
    String? cpf;
    final cpfMatch = RegExp(
      r'(?:CPF[:=\s]*)?(\d{3}\.?\d{3}\.?\d{3}-?\d{2})',
      caseSensitive: false,
    ).firstMatch(texto);
    if (cpfMatch != null) {
      final digits = cpfMatch.group(1)!.replaceAll(RegExp(r'\D'), '');
      if (digits.length == 11) {
        cpf = digits;
      }
    }

    // 2. Extração de Categoria (A, B, AB, C, D, E, AD, AE)
    String? categoria;
    final catMatch = RegExp(
      r'(?:CAT(?:EGORIA)?[:=\s]+)([A-E]{1,2})\b',
      caseSensitive: false,
    ).firstMatch(texto);
    if (catMatch != null) {
      categoria = catMatch.group(1)!.toUpperCase();
    }

    // 3. Extração de Data de Validade (DD/MM/AAAA ou AAAA-MM-DD)
    DateTime? validade;
    final valBr = RegExp(
      r'(?:VAL(?:IDADE)?[:=\s]+)?(\d{2})/(\d{2})/(\d{4})',
      caseSensitive: false,
    ).firstMatch(texto);
    if (valBr != null) {
      final d = int.tryParse(valBr.group(1)!);
      final m = int.tryParse(valBr.group(2)!);
      final y = int.tryParse(valBr.group(3)!);
      if (d != null && m != null && y != null && y >= 2020 && y <= 2045) {
        validade = DateTime(y, m, d);
      }
    } else {
      final valIso = RegExp(
        r'(?:VAL(?:IDADE)?[:=\s]+)?(\d{4})-(\d{2})-(\d{2})',
        caseSensitive: false,
      ).firstMatch(texto);
      if (valIso != null) {
        final y = int.tryParse(valIso.group(1)!);
        final m = int.tryParse(valIso.group(2)!);
        final d = int.tryParse(valIso.group(3)!);
        if (d != null && m != null && y != null && y >= 2020 && y <= 2045) {
          validade = DateTime(y, m, d);
        }
      }
    }

    // 4. Extração de Nome (quando disponível em texto estruturado)
    String? nome;
    final nomeMatch = RegExp(
      r'(?:NOME[:=\s]+)([A-ZÀ-Ú\s]{5,80})',
      caseSensitive: false,
    ).firstMatch(texto);
    if (nomeMatch != null) {
      nome = nomeMatch.group(1)!.trim().toUpperCase();
    }

    return DadosCnhLida(
      nome: nome,
      cpf: cpf,
      categoria: categoria,
      validadeCnh: validade,
      rawPayload: texto,
    );
  }
}
