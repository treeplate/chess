import 'assertion.dart';
import 'pieces.dart';

const int asciiA = 0x41;

class InvalidMove implements Exception {
  const InvalidMove(this.string);
  final String string;
  String toString() => string;
}

class Position {
  const Position(this.x, this.y);

  final int x;
  final int y;

  static Iterable<Position> get allSquares sync* {
    for (int y = 0; y < 8; y += 1) {
      for (int x = 0; x < 8; x += 1) {
        yield Position(x, y);
      }
    }
  }

  operator +(Position other) => Position(x + other.x, y + other.y);
  operator ==(Position other) => x == other.x && y == other.y;

  bool get inRange => x >= 0 && x < 8 && y >= 0 && y < 8;

  String toString() {
    return '${String.fromCharCode(asciiA + x)}${8-y}';
  }
}

class Move {
  const Move(this.a, this.b, [ this.promoteAs ]);
  final Position a;
  final Position b;
  final Piece promoteAs;

  int get dx => b.x - a.x;
  int get dy => b.y - a.y;

  int get magnitude => dx.abs() + dy.abs();
  
  bool get inRange {
    assertion(a != null, "Move.a is null");
    assertion(b != null, "Move.b is null");
    return a.inRange && b.inRange;
  }
  bool get stationary => dx == 0 && dy == 0;
  bool get horizontal => dx != 0 && dy == 0;
  bool get vertical => dx == 0 && dy != 0;
  bool get diagonal => dx.abs() == dy.abs();

  bool get goesLeft => dx < 0; // queenside
  bool get goesRight => dx > 0; // kingside
  bool get goesUp => dy < 0; // blackside
  bool get goesDown => dy > 0; // whiteside

  Iterable<Position> get steps sync* {
    assertion(horizontal || vertical || diagonal);
    int stepx = dx.sign;
    int stepy = dy.sign;
    int x = a.x;
    int y = a.y;
    do {
      x += stepx;
      y += stepy;
      if (x == b.x && y == b.y)
        return;
      yield Position(x, y);
    } while (true);
  }

  String toString() {
    if (promoteAs != null) {
      return '$a->$b as $promoteAs';
    }
    return '$a->$b';
  }
}