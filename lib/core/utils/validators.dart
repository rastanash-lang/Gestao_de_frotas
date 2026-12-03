class Validators {
  /// Normaliza placa removendo hífen e convertendo para maiúsculo
  static String normalizarPlaca(String placa) {
    return placa.replaceAll('-', '').replaceAll(' ', '').toUpperCase();
  }

  /// Valida placa padrão antigo (AAA0000) ou Mercosul (AAA0A00)
  static bool validarPlaca(String placa) {
    final limpa = normalizarPlaca(placa);
    final regexAntiga = RegExp(r'^[A-Z]{3}[0-9]{4}$');
    final regexMercosul = RegExp(r'^[A-Z]{3}[0-9][A-Z][0-9]{2}$');
    return regexAntiga.hasMatch(limpa) || regexMercosul.hasMatch(limpa);
  }

  /// Remove máscara, mantém apenas dígitos e completa com zeros à esquerda até 11 dígitos quando necessário
  static String limparCpf(String cpf) {
    final numeros = cpf.replaceAll(RegExp(r'[^0-9]'), '');
    if (numeros.isEmpty) return '';
    if (numeros.length < 11) {
      return numeros.padLeft(11, '0');
    }
    return numeros;
  }

  /// Valida CPF (11 dígitos e dígitos verificadores)
  static bool validarCpf(String cpf) {
    final numeros = limparCpf(cpf);
    if (numeros.length != 11) return false;
    if (RegExp(r'^(\d)\1{10}$').hasMatch(numeros)) return false;

    int soma = 0;
    for (int i = 0; i < 9; i++) {
      soma += int.parse(numeros[i]) * (10 - i);
    }
    int digito1 = (soma * 10) % 11;
    if (digito1 == 10) digito1 = 0;
    if (digito1 != int.parse(numeros[9])) return false;

    soma = 0;
    for (int i = 0; i < 10; i++) {
      soma += int.parse(numeros[i]) * (11 - i);
    }
    int digito2 = (soma * 10) % 11;
    if (digito2 == 10) digito2 = 0;
    return digito2 == int.parse(numeros[10]);
  }

  /// Formata 11 dígitos como 000.000.000-00
  static String formatarCpf(String cpf) {
    final n = limparCpf(cpf);
    if (n.length != 11) return cpf;
    return '${n.substring(0, 3)}.${n.substring(3, 6)}.${n.substring(6, 9)}-${n.substring(9, 11)}';
  }
}
