import '../core/i18n.dart';

/// 구단·선수 화면 머리말의 뒷배경 사진 (구단의 역사적인 순간, 선수의 세리머니)
class HeroPhoto {
  const HeroPhoto({
    required this.photo,
    required this.title,
    required this.credit,
    required this.focus,
    this.cutout = false,
  });

  final String photo;
  final String title; // "2014년 챔피언스리그 우승"
  final String credit; // 작가 · 라이선스 (꼭 보여줘야 한다)
  final bool cutout; // 배경 없는 사진: 화면을 채우지 않고 오른쪽에 세운다
  final double focus; // 사진의 세로 중심 (0 위 ~ 1 아래)

  factory HeroPhoto.fromJson(Map<String, dynamic> json) => HeroPhoto(
    photo: json['photo'] as String,
    title: tr(json['titleKo'] as String, json['title'] as String),
    credit: json['credit'] as String,
    focus: (json['focus'] as num).toDouble(),
    cutout: json['cutout'] == true,
  );
}
