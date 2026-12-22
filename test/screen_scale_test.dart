import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:match_up/widgets/screen_scale.dart';

void main() {
  test('휴대폰/작은 창은 1배, 큰 창은 확대', () {
    expect(ScreenScale.scaleFor(const Size(390, 844)), 1);
    expect(ScreenScale.scaleFor(const Size(844, 390)), 1);
    expect(ScreenScale.scaleFor(const Size(1536, 830)), closeTo(1.25, 0.01));
    expect(ScreenScale.scaleFor(const Size(9000, 9000)), 2.5);
  });

  testWidgets('큰 창에서 확대되고 탭도 제 위치에서 눌린다', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(2458, 1318);
    addTearDown(tester.view.reset);
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => ScreenScale(child: child!),
        home: Align(
          alignment: Alignment.bottomRight,
          child: GestureDetector(
            onTap: () => taps++,
            child: Container(width: 100, height: 50, color: Colors.red),
          ),
        ),
      ),
    );
    expect(
      tester.getRect(find.byType(Container)),
      const Rect.fromLTRB(2258, 1218, 2458, 1318),
    );
    await tester.tapAt(const Offset(2268, 1228));
    expect(taps, 1);
  });
}
