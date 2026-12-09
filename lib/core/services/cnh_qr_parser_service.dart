import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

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
  static DadosCnhLida extrair(String rawPayload, {Uint8List? rawBytes}) {
    final textoCombinado = _montarTextoDecodificado(rawPayload, rawBytes);

    // 1. Extração de CPF (11 dígitos com ou sem máscara)
    String? cpf;
    final cpfMatch = RegExp(
      r'(?:CPF[:=\s]*)?(\d{3}\.?\d{3}\.?\d{3}-?\d{2})',
      caseSensitive: false,
    ).firstMatch(textoCombinado);
    if (cpfMatch != null) {
      final digits = cpfMatch.group(1)!.replaceAll(RegExp(r'\D'), '');
      if (digits.length == 11) {
        cpf = digits;
      }
    }

    // 2. Extração de Categoria (A, B, AB, C, D, E, AD, AE)
    String? categoria;
    final catMatch = RegExp(
      r'(?:CAT(?:EGORIA)?[:=\s]+|\b)([A-E]{1,2})\b',
      caseSensitive: false,
    ).firstMatch(textoCombinado);
    if (catMatch != null) {
      final cand = catMatch.group(1)!.toUpperCase();
      if (const ['A', 'B', 'AB', 'C', 'D', 'E'].contains(cand)) {
        categoria = cand;
      }
    }

    // 3. Extração de Data de Validade (DD/MM/AAAA, AAAA-MM-DD ou AAAAMMDD)
    DateTime? validade = _extrairDataValidade(textoCombinado);

    // 4. Extração de Nome (texto estruturado ou maior sequência de letras maiúsculas)
    String? nome;
    final nomeMatch = RegExp(
      r'(?:NOME[:=\s]+)([A-ZÀ-Ú\s]{5,80})',
      caseSensitive: false,
    ).firstMatch(textoCombinado);
    if (nomeMatch != null) {
      nome = nomeMatch.group(1)!.trim().toUpperCase();
    } else {
      final blocosNome = RegExp(r'\b[A-ZÀ-Ú]{2,}(?:\s+[A-ZÀ-Ú]{2,}){1,6}\b')
          .allMatches(textoCombinado)
          .map((m) => m.group(0)!.trim())
          .where((s) =>
              !s.contains('REPUBLICA') &&
              !s.contains('FEDERATIVA') &&
              !s.contains('BRASIL') &&
              !s.contains('CARTEIRA') &&
              !s.contains('NACIONAL') &&
              !s.contains('HABILITACAO') &&
              !s.contains('DETRAN'))
          .toList();
      if (blocosNome.isNotEmpty) {
        blocosNome.sort((a, b) => b.length.compareTo(a.length));
        nome = blocosNome.first;
      }
    }

    return DadosCnhLida(
      nome: nome,
      cpf: cpf,
      categoria: categoria,
      validadeCnh: validade,
      rawPayload: textoCombinado,
    );
  }

  static String _montarTextoDecodificado(String rawPayload, Uint8List? bytes) {
    final buffer = StringBuffer(rawPayload.trim());

    if (bytes != null && bytes.isNotEmpty) {
      // Procura assinatura Zlib (0x78 0x9C, 0x78 0xDA, 0x78 0x01, 0x78 0x5E) usada no padrão VIO da CNH
      for (int i = 0; i < bytes.length - 1; i++) {
        if (bytes[i] == 0x78 &&
            (bytes[i + 1] == 0x9C ||
                bytes[i + 1] == 0xDA ||
                bytes[i + 1] == 0x01 ||
                bytes[i + 1] == 0x5E)) {
          try {
            final decompressed = zlib.decode(bytes.sublist(i));
            final decodedText = utf8.decode(decompressed, allowMalformed: true);
            final limpo = decodedText.replaceAll(RegExp(r'[^\x20-\x7EÀ-Úà-ú\n]'), ' ');
            buffer.write('\n$limpo');
            break;
          } catch (_) {
            // Continua tentando caso haja falso positivo de byte 0x78
          }
        }
      }

      // Fallback: extrai strings legíveis diretamente dos bytes brutos
      final asciiBruto = latin1
          .decode(bytes, allowInvalid: true)
          .replaceAll(RegExp(r'[^\x20-\x7EÀ-Úà-ú\n]'), ' ');
      buffer.write('\n$asciiBruto');
    }

    return buffer.toString();
  }

  static DateTime? _extrairDataValidade(String texto) {
    final candidatos = <DateTime>[];

    for (final m in RegExp(r'\b(\d{2})/(\d{2})/(\d{4})\b').allMatches(texto)) {
      final d = int.tryParse(m.group(1)!);
      final mo = int.tryParse(m.group(2)!);
      final y = int.tryParse(m.group(3)!);
      final dt = _validarData(y, mo, d);
      if (dt != null) candidatos.add(dt);
    }

    for (final m in RegExp(r'\b(\d{4})-(\d{2})-(\d{2})\b').allMatches(texto)) {
      final y = int.tryParse(m.group(1)!);
      final mo = int.tryParse(m.group(2)!);
      final d = int.tryParse(m.group(3)!);
      final dt = _validarData(y, mo, d);
      if (dt != null) candidatos.add(dt);
    }

    for (final m in RegExp(r'\b(20\d{2})(\d{2})(\d{2})\b').allMatches(texto)) {
      final y = int.tryParse(m.group(1)!);
      final mo = int.tryParse(m.group(2)!);
      final d = int.tryParse(m.group(3)!);
      final dt = _validarData(y, mo, d);
      if (dt != null) candidatos.add(dt);
    }

    if (candidatos.isEmpty) return null;
    // A validade da CNH é sempre a data mais futura encontrada no documento
    candidatos.sort((a, b) => b.compareTo(a));
    return candidatos.first;
  }

  static DateTime? _validarData(int? y, int? m, int? d) {
    if (y == null || m == null || d == null) return null;
    if (y < 2020 || y > 2045 || m < 1 || m > 12 || d < 1 || d > 31) {
      return null;
    }
    return DateTime(y, m, d);
  }
}
