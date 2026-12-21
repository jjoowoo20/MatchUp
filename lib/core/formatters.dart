import 'package:intl/intl.dart';

import 'i18n.dart';

// 언어 설정에 따라 "12월 22일 (화)" / "Dec 22 (Tue)"
String formatMatchDate(DateTime d) => DateFormat(
  I18n.isEn ? 'MMM d (E)' : 'M월 d일 (E)',
  I18n.localeCode,
).format(d.toLocal());
String formatMatchTime(DateTime d) => DateFormat('HH:mm').format(d.toLocal());
String formatApiDate(DateTime d) => DateFormat('yyyy-MM-dd').format(d);
