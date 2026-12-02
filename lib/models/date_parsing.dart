/// Le catalogue renvoie maintenant les dates au format "jj/MM/aaaa" (champ dateFormat
/// de la reponse). On accepte aussi l'ISO 8601 de l'ancienne API.
DateTime? tryParseApiDate(String? value) {
  if (value == null || value.isEmpty) return null;
  final m = RegExp(r'^(\d{1,2})/(\d{1,2})/(\d{4})').firstMatch(value);
  if (m != null) {
    return DateTime(
      int.parse(m.group(3)!),
      int.parse(m.group(2)!),
      int.parse(m.group(1)!),
    );
  }
  return DateTime.tryParse(value);
}

DateTime parseApiDate(String? value) =>
    tryParseApiDate(value) ?? (throw FormatException('Date invalide: $value'));
