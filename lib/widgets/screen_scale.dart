import 'dart:math' as math;

import 'package:flutter/material.dart';

/// 큰 화면(PC 브라우저)에서 앱 전체를 비례해서 키운다.
///
/// 화면들은 휴대폰 크기 기준이라 넓은 창에서는 글자·카드가 작아 보인다.
/// 휴대폰/작은 창에서는 배율이 1이라 아무것도 바뀌지 않는다.
class ScreenScale extends StatelessWidget {
  const ScreenScale({super.key, required this.child});

  final Widget child;

  /// 이 크기까지는 원래 크기(1배), 넘으면 비례해서 확대
  static const _baseWidth = 1229.0;
  static const _baseHeight = 659.0;
  static const _maxScale = 2.5;

  static double scaleFor(Size size) => math
      .min(size.width / _baseWidth, size.height / _baseHeight)
      .clamp(1.0, _maxScale);

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final scale = scaleFor(mq.size);
    final size = mq.size / scale;
    // 배율이 1이어도 같은 위젯 구조를 유지해야 창 크기를 바꿀 때 화면 상태가 안 날아감
    return FittedBox(
      fit: BoxFit.fill,
      child: SizedBox.fromSize(
        size: size,
        child: MediaQuery(
          data: mq.copyWith(
            size: size,
            devicePixelRatio: mq.devicePixelRatio * scale,
            padding: mq.padding / scale,
            viewPadding: mq.viewPadding / scale,
            viewInsets: mq.viewInsets / scale,
          ),
          child: child,
        ),
      ),
    );
  }
}
