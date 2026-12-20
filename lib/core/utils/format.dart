import 'package:flutter/services.dart';

String rp(num n) {
  final s = n.round().abs().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return '${n < 0 ? '-' : ''}Rp $b';
}

int digits(String s) => int.tryParse(s.replaceAll(RegExp(r'\D'), '')) ?? 0;

const _bulan = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];

String _two(int n) => n.toString().padLeft(2, '0');
String fmtDate(DateTime d) => '${d.day} ${_bulan[d.month - 1]} ${d.year}';
String fmtDateTime(DateTime d) => '${fmtDate(d)}, ${_two(d.hour)}.${_two(d.minute)}';

DateTime startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);
DateTime endOfDay(DateTime d) => DateTime(d.year, d.month, d.day, 23, 59, 59);
bool sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

/// Mengubah isi kolom menjadi format `Rp 12.500.000` selagi mengetik.
class RupiahFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final n = digits(newValue.text);
    final text = n == 0 ? '' : rp(n);
    return TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length));
  }
}
