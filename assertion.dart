import 'dart:math' as math;

final math.Random random = math.Random(0);

void assertion(bool condition, [String message = 'Assertion failed.']) {
  if (!condition) {
    throw message;
  }
}