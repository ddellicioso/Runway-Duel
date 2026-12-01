import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:runway_duel/widgets/avatar_view.dart';
import 'package:runway_duel/widgets/common.dart';
import 'package:runway_duel/widgets/head_painters.dart';
import 'package:runway_duel/widgets/rank_progress.dart';

void main() {
  test('points are formatted with commas', () {
    expect(formatPoints(1240), '1,240');
    expect(formatPoints(-18), '-18');
    expect(formatPoints(2940000), '2,940,000');
  });

  test('rank progress matches the server thresholds', () {
    expect(rankProgress(1100), 0);
    expect(rankProgress(1300), closeTo(0.5, 0.001));
    expect(rankProgress(5000), 1);
  });

  testWidgets('placeholder avatar renders every head and face', (tester) async {
    for (final style in headStyles) {
      for (final face in AvatarFace.values) {
        await tester.pumpWidget(MaterialApp(
          home: Scaffold(body: AvatarView(height: 200, headStyle: style, face: face, pose: AvatarPose.still)),
        ));
        expect(find.byType(AvatarView), findsOneWidget);
      }
    }
  });
}
