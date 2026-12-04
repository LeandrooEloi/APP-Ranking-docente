String fmtScore(double? v, [int digits = 2]) =>
    v == null ? '—' : v.toStringAsFixed(digits).replaceAll('.', ',');

int starsForScore(double score) {
  if (score >= 9.0) return 5;
  if (score >= 8.0) return 4;
  if (score >= 7.0) return 3;
  if (score >= 5.0) return 2;
  return 1;
}

String fmtInt(int v) {
  final s = v.toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return b.toString();
}

String fmtDate(DateTime? d) {
  if (d == null) return '—';
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.day)}/${two(d.month)}/${d.year} ${two(d.hour)}:${two(d.minute)}';
}

/// Converte '2026-10-13T18:22:32.813914' (metadata do CKAN) em 'dd/mm/aaaa'.
String fmtIsoDate(String? iso) {
  if (iso == null) return '—';
  final d = DateTime.tryParse(iso);
  if (d == null) return iso;
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.day)}/${two(d.month)}/${d.year}';
}
