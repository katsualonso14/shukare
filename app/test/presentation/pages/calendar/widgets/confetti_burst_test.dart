import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/presentation/pages/calendar/widgets/confetti_burst.dart';

void main() {
  test('confettiCountFor は通常28・節目60', () {
    expect(ConfettiBurst.confettiCountFor(isMilestone: false), 28);
    expect(ConfettiBurst.confettiCountFor(isMilestone: true), 60);
  });
}
