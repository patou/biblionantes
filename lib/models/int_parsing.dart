/// Parse un entier depuis une reponse JSON de l'API (int, String ou null).
int parseApiInt(dynamic value, {int defaultValue = 0}) {
  if (value is int) return value;
  if (value is String) return int.tryParse(value) ?? defaultValue;
  return defaultValue;
}
