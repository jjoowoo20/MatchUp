import 'package:intl/intl.dart';

final _date = DateFormat('M월 d일 (E)', 'ko');
final _time = DateFormat('HH:mm');

String formatMatchDate(DateTime d) => _date.format(d.toLocal());
String formatMatchTime(DateTime d) => _time.format(d.toLocal());
String formatApiDate(DateTime d) => DateFormat('yyyy-MM-dd').format(d);
