import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import '../utils/validators.dart';

class DadosCnhLida {
  final String? nome;
  final String? cpf;
  final String? categoria;
  final DateTime? validadeCnh;
  final String rawPayload;
  final String diagnostico;

  const DadosCnhLida({
    this.nome,
    this.cpf,
    this.categoria,
    this.validadeCnh,
    required this.rawPayload,
    this.diagnostico = '',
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

    // 1. Extração de CPF (prioriza 11 dígitos que passem na validação matemática)
    String? cpf = _extrairCpfValido(textoCombinado);

    // 2. Extração de Categoria (A, B, AB, C, D, E)
    String? categoria = _extrairCategoria(textoCombinado);

    // 3. Extração de Data de Validade
    DateTime? validade = _extrairDataValidade(textoCombinado);

    // 4. Extração de Nome
    String? nome = _extrairNome(textoCombinado);

    final preview = textoCombinado
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    final resumoDiag =
        'Bytes: ${rawBytes?.length ?? 0} | Texto: ${preview.length > 140 ? '${preview.substring(0, 140)}...' : preview}';

    return DadosCnhLida(
      nome: nome,
      cpf: cpf,
      categoria: categoria,
      validadeCnh: validade,
      rawPayload: textoCombinado,
      diagnostico: resumoDiag,
    );
  }

  static String _montarTextoDecodificado(String rawPayload, Uint8List? bytes) {
    final buffer = StringBuffer(rawPayload.trim());

    if (bytes != null && bytes.isNotEmpty) {
      // Tenta descompactar Zlib padrão (cabeçalho 0x78) em qualquer deslocamento do cabeçalho VIO
      for (int i = 0; i < bytes.length - 2; i++) {
        if (bytes[i] == 0x78 &&
            (bytes[i + 1] == 0x9C ||
                bytes[i + 1] == 0xDA ||
                bytes[i + 1] == 0x01 ||
                bytes[i + 1] == 0x5E)) {
          try {
            final decompressed = zlib.decode(bytes.sublist(i));
            final decodedText = utf8.decode(decompressed, allowMalformed: true);
            final limpo = decodedText.replaceAll(
              RegExp(r'[^\x20-\x7EÀ-Úà-ú\n\r\t]'),
              ' ',
            );
            buffer.write('\n$limpo');
            break;
          } catch (_) {}
        }
      }

      // Tenta também Deflate bruto (sem cabeçalho Zlib) após cabeçalhos VIO comuns (4 a 32 bytes)
      for (final offset in const [0, 4, 8, 12, 16, 20, 24, 32]) {
        if (offset >= bytes.length - 4) continue;
        try {
          final rawCodec = ZLibCodec(raw: true);
          final decompressed = rawCodec.decode(bytes.sublist(offset));
          final decodedText = utf8.decode(decompressed, allowMalformed: true);
          if (decodedText.length > 10) {
            final limpo = decodedText.replaceAll(
              RegExp(r'[^\x20-\x7EÀ-Úà-ú\n\r\t]'),
              ' ',
            );
            buffer.write('\n$limpo');
            break;
          }
        } catch (_) {}
      }

      // Extrai strings ASCII/Latin1 legíveis dos bytes brutos
      final asciiBruto = latin1
          .decode(bytes, allowInvalid: true)
          .replaceAll(RegExp(r'[^\x20-\x7EÀ-Úà-ú\n\r\t]'), ' ');
      buffer.write('\n$asciiBruto');
    }

    return buffer.toString();
  }

  static String? _extrairCpfValido(String texto) {
    // Primeiro tenta com rótulo explícito ou pontuação
    final comMascara = RegExp(
      r'(?:CPF[:=\s]*)?(\d{3}\.\d{3}\.\d{3}-\d{2})',
      caseSensitive: false,
    ).allMatches(texto);
    for (final m in comMascara) {
      final digits = m.group(1)!.replaceAll(RegExp(r'\D'), '');
      if (digits.length == 11 && Validators.validarCpf(digits)) {
        return digits;
      }
    }

    // Depois varre qualquer sequência de 11 dígitos isolados e valida matematicamente
    final semMascara = RegExp(r'(?<!\d)(\d{11})(?!\d)').allMatches(texto);
    for (final m in semMascara) {
      final digits = m.group(1)!;
      if (Validators.validarCpf(digits)) {
        return digits;
      }
    }

    return null;
  }

  static String? _extrairCategoria(String texto) {
    final rotulado = RegExp(
      r'(?:CAT(?:EGORIA)?[:=\s]+)([A-E]{1,2})\b',
      caseSensitive: false,
    ).firstMatch(texto);
    if (rotulado != null) {
      final cand = rotulado.group(1)!.toUpperCase();
      if (const ['A', 'B', 'AB', 'C', 'D', 'E'].contains(cand)) return cand;
    }

    final isolado = RegExp(r'\b(AB|C|D|E|A|B)\b').allMatches(texto);
    for (final m in isolado) {
      final cand = m.group(1)!.toUpperCase();
      if (const ['AB', 'C', 'D', 'E'].contains(cand)) return cand;
    }
    return null;
  }

  static String? _extrairNome(String texto) {
    final rotulado = RegExp(
      r'(?:NOME[:=\s]+)([A-ZÀ-Ú][A-ZÀ-Ú\s]{4,80})',
      caseSensitive: false,
    ).firstMatch(texto);
    if (rotulado != null) {
      return rotulado.group(1)!.trim().toUpperCase();
    }

    const ignorar = [
      'REPUBLICA',
      'FEDERATIVA',
      'BRASIL',
      'CARTEIRA',
      'NACIONAL',
      'HABILITACAO',
      'DETRAN',
      'SENATRAN',
      'DENATRAN',
      'MINISTERIO',
      'INFRAESTRUTURA',
      'VALIDA',
      'TERRITORIO',
      'NACIONAL',
      'ASSINATURA',
      'PORTADOR',
    ];

    final blocosNome = RegExp(r'\b[A-ZÀ-Ú]{2,}(?:\s+[A-ZÀ-Ú]{2,}){1,6}\b')
        .allMatches(texto)
        .map((m) => m.group(0)!.trim())
        .where((s) => !ignorar.any((palavra) => s.contains(palavra)))
        .toList();

    if (blocosNome.isNotEmpty) {
      blocosNome.sort((a, b) => b.length.compareTo(a.length));
      return blocosNome.first;
    }

    return null;
  }

  static DateTime? _extrairDataValidade(String texto) {
    final candidatos = <DateTime>[];

    // DD/MM/AAAA
    for (final m in RegExp(r'\b(\d{2})/(\d{2})/(\d{4})\b').allMatches(texto)) {
      final dt = _validarData(
        int.tryParse(m.group(3)!),
        int.tryParse(m.group(2)!),
        int.tryParse(m.group(1)!),
      );
      if (dt != null) candidatos.add(dt);
    }

    // AAAA-MM-DD
    for (final m in RegExp(r'\b(\d{4})-(\d{2})-(\d{2})\b').allMatches(texto)) {
      final dt = _validarData(
        int.tryParse(m.group(1)!),
        int.tryParse(m.group(2)!),
        int.tryParse(m.group(3)!),
      );
      if (dt != null) candidatos.add(dt);
    }

    // AAAAMMDD
    for (final m
        in RegExp(r'(?<!\d)(20\d{2})(\d{2})(\d{2})(?!\d)').allMatches(texto)) {
      final dt = _validarData(
        int.tryParse(m.group(1)!),
        int.tryParse(m.group(2)!),
        int.tryParse(m.group(3)!),
      );
      if (dt != null) candidatos.add(dt);
    }

    // DDMMAAAA
    for (final m
        in RegExp(r'(?<!\d)(\d{2})(\d{2})(20\d{2})(?!\d)').allMatches(texto)) {
      final dt = _validarData(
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

  static DateTime? _validarData(int? y, int? m, int? d) {
    if (y == null || m == null || d == null) return null;
    if (y < 2020 || y > 2045 || m < 1 || m > 12 || d < 1 || d > 31) {
      return null;
    }
    return DateTime(y, m, d);
  }
}
