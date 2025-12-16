import 'assertion.dart';
import 'board.dart';
import 'move.dart';

abstract class Cell {
  const Cell();
}

class Empty extends Cell {
  const Empty();
  String toString() => '  ';

  bool operator ==(dynamic other) {
    return other.runtimeType == runtimeType;
  }

  int get hashCode => runtimeType.hashCode;
}

abstract class Piece extends Cell {
  const Piece(this.black, this.moved);

  final bool black;
  final bool moved;

  String get char;
  int get value;

  String toString() => "${black ? '\u001b[38;5;51m' : '\u001b[38;5;255m'}$char\u001b[0m";

  void verifyMove(ChessBoard board, Move move);

  bool canMove(ChessBoard board, Move move) {
    try {
      verifyMove(board, move);
      return true;
    } on InvalidMove {
      return false;
    }
  }

  Iterable<Move> movesFrom(Position position, ChessBoard board);

  Iterable<Move> movesFor(Position position, int dx, int dy, ChessBoard board) sync* {
    int x = position.x + dx;
    int y = position.y + dy;
    while (true) {
      Position target = Position(x, y);
      if (!target.inRange) {
        return;
      }
      if (board.canEnter(target, black)) {
        yield Move(position, target);
      }
      if (!board.isEmptyAt(target)) {
        return;
      }
      x += dx;
      y += dy;
    }
  }

  bool operator ==(dynamic other) {
    return other.runtimeType == runtimeType
        && other.black == black
        && other.moved == moved;
  }

  int get hashCode => runtimeType.hashCode ^ black.hashCode ^ moved.hashCode;

  Piece asMoved(Move move);
}

class Rook extends Piece {
  const Rook(bool black, bool moved): super(black, moved);
  String get char => "♖ ";
  int get value => 5;

  void verifyMove(ChessBoard board, Move move) {
    if (move.promoteAs != null) {
      throw InvalidMove('$this at ${move.a} cannot be promoted.');
    }
    if (!move.horizontal && !move.vertical) {
      throw InvalidMove('$this at ${move.a} must move horizontally or vertically, not $move.');
    }
    for (Position step in move.steps) {
      if (!board.isEmptyAt(step)) {
        throw InvalidMove('$this at ${move.a} cannot move through ${board.pieceAt(step)} at $step.');
      }
    }
    if (!board.isEmptyAt(move.b)) {
      if (board.isBlackAt(move.b) == black) {
        throw InvalidMove('$this at ${move.a} cannot capture own side ${board.pieceAt(move.b)} at ${move.b}.');
      }
    }
  }

  Iterable<Move> movesFrom(Position position, ChessBoard board) sync* {
    yield* movesFor(position, -1, 0, board);
    yield* movesFor(position, 0, -1, board);
    yield* movesFor(position, 0, 1, board);
    yield* movesFor(position, 1, 0, board);
  }

  Piece asMoved(Move move) => Rook(black, true);
}

class Knight extends Piece {
  const Knight(bool black, bool moved): super(black, moved);
  String get char => "♘ ";
  int get value => 3;

  void verifyMove(ChessBoard board, Move move) {
    if (move.promoteAs != null) {
      throw InvalidMove('$this at ${move.a} cannot be promoted.');
    }
    final int dx = move.dx.abs();
    final int dy = move.dy.abs();
    if (!board.isEmptyAt(move.b) &&
        (black == board.isBlackAt(move.b))) {
      throw InvalidMove("Knight cannot capture same-colored ${board.pieceAt(move.b)}.");
    }
    if ((dx == 2 && dy == 1) || (dx == 1 && dy == 2)) {
      return;
    }
    throw InvalidMove('Cannot move $this $move.');
  }

  Iterable<Move> movesFrom(Position position, ChessBoard board) sync* {
    List<Move> moves = [
      Move(position, position + Position(1, 2)),
      Move(position, position + Position(2, 1)),
      Move(position, position + Position(-1, 2)),
      Move(position, position + Position(-2, 1)),
      Move(position, position + Position(1, -2)),
      Move(position, position + Position(2, -1)),
      Move(position, position + Position(-1, -2)),
      Move(position, position + Position(-2, -1)),
    ];
    for (Move move in moves) {
      if (move.b.inRange && canMove(board, move)) {
        yield move;
      }
    }
  }

  Piece asMoved(Move move) => Knight(black, true);
}

class Pawn extends Piece {
  const Pawn(bool black, bool moved): super(black, moved);
  String get char => "♙ ";
  int get value => 1;

  void verifyMove(ChessBoard board, Move move) {
    bool capture = board.pieceAt(move.b) is! Empty;
    final int dx = move.dx;
    final int dy = move.dy;
    // TODO: en passant, no obstactles in two-step move, promoteAs is valid piece and right color
    if (movePromotes(move)) {
      if (move.promoteAs == null) {
        throw InvalidMove('Cannot promote to null.');
      }
    } else {
      if (move.promoteAs != null) {
        throw InvalidMove('Cannot promote without reaching final rank.');
      }
    }
    if (dx > 1 || dx < -1) throw InvalidMove('Cannot move pawn $dx squares left');

    if (dx != 0 && !capture) throw InvalidMove('Cannot move pawn left-right when not capturing.');

    if (dx == 0 && capture) throw InvalidMove("Cannot capture by moving pawn forward.");

    if (capture && !board.isEmptyAt(move.b) && black == board.isBlackAt(move.b)) throw InvalidMove("Pawn cannot capture same-colored ${board.pieceAt(move.b)}.");

    if ((dy == 1 && black) || (dy == -1 && !black)) return;

    if (move.a.y != (black ? 1 : 6)) throw InvalidMove('Cannot move pawn 2 squares up not in starting position.');

    if (!(dy == (black ? 2 : -2))) throw InvalidMove('Cannot move pawn $dy squares.');
    
    return;
  }

  Iterable<Move> movesFrom(Position position, ChessBoard board) sync* {
    int dy = black ? 1 : -1;
    Position newPos = position + Position(0, dy*2);
    bool canDoubleMove = position.y == (black ? 1 : 6);

    if (newPos.inRange && board.isEmptyAt(newPos) && canDoubleMove) yield Move(position, newPos);

    newPos = position + Position(0, dy);    
    bool willPromote = newPos.y == (black ? 7 : 0);
    if (newPos.inRange && board.isEmptyAt(newPos)) yield Move(position, newPos, willPromote ? Queen(black, false) : null);

    newPos = position + Position(1, dy);
    if (newPos.inRange && !board.isEmptyAt(newPos) && black != board.isBlackAt(newPos)) yield Move(position, newPos, willPromote ? Queen(black, false) : null);

    newPos = position + Position(-1, dy);
    if (newPos.inRange && !board.isEmptyAt(newPos) && black != board.isBlackAt(newPos)) yield Move(position, newPos, willPromote ? Queen(black, false) : null);
    // TODO: en passant left, on passant right
  }

  bool movePromotes(Move move) => move.b.y == (black ? 7 : 0);

  bool movesDouble(Move move) => move.dy.abs() == 2;

  Piece asMoved(Move move) => movePromotes(move) ? move.promoteAs : Pawn(black, true);
}

class Bishop extends Piece {
  const Bishop(bool black, bool moved): super(black, moved);
  String get char => "♗ ";
  int get value => 3;

  void verifyMove(ChessBoard board, Move move) {
    if (move.promoteAs != null) {
      throw InvalidMove('$this at ${move.a} cannot be promoted.');
    }
    if (!move.diagonal) {
      throw InvalidMove('$this at ${move.a} must move diagonally, not $move.');
    }
    for (Position step in move.steps) {
      if (!board.isEmptyAt(step)) {
        throw InvalidMove('$this at ${move.a} cannot move through ${board.pieceAt(step)} at $step.');
      }
    }
    if (!board.isEmptyAt(move.b)) {
      if (board.isBlackAt(move.b) == black) {
        throw InvalidMove('$this at ${move.a} cannot capture own side ${board.pieceAt(move.b)} at ${move.b}.');
      }
    }
  }

  Iterable<Move> movesFrom(Position position, ChessBoard board) sync* {
    yield* movesFor(position, 1, 1, board);
    yield* movesFor(position, -1, 1, board);
    yield* movesFor(position, 1, -1, board);
    yield* movesFor(position, -1, -1, board);
  }

  Piece asMoved(Move move) => Bishop(black, true);
}

class King extends Piece {
  const King(bool black, bool moved): super(black, moved);
  String get char => "♔ ";
  int get value => 100;

  void verifyMove(ChessBoard board, Move move) {
    if (move.promoteAs != null) {
      throw InvalidMove('$this at ${move.a} cannot be promoted.');
    }
    if (move.dy.abs() > 1) {
      throw InvalidMove('$this at ${move.a} cannot move vertically more than 1 square.');
    }
    if (!board.isEmptyAt(move.b)) {
      if (board.isBlackAt(move.b) == black) {
        throw InvalidMove('$this at ${move.a} cannot capture own side ${board.pieceAt(move.b)} at ${move.b}.');
      }
    }
    if (move.dx.abs() > 1 && move.dy == 0) {
      if (moved) {
        throw InvalidMove('$this at ${move.a} cannot castle, already moved.');
      }
      if (move.b.x == 6) {
        if (!board.isEmptyAt(Position(5, move.a.y)) ||
            !board.isEmptyAt(Position(6, move.a.y)) ||
            !_isSuitableRookAt(Position(7, move.a.y), board)) {
          throw InvalidMove('$this at ${move.a} cannot castle kingside.');
        }
      } else if (move.b.x == 2) {
        if (!board.isEmptyAt(Position(1, move.a.y)) ||
            !board.isEmptyAt(Position(2, move.a.y)) ||
            !board.isEmptyAt(Position(3, move.a.y)) ||
            !_isSuitableRookAt(Position(0, move.a.y), board)) {
          throw InvalidMove('$this at ${move.a} cannot castle queenside.');
        }
      } else {
        throw InvalidMove('$this at ${move.a} can only move one square (or castle).');
      }
    }
  }

  Iterable<Move> movesFrom(Position position, ChessBoard board) sync* {
    List<Move> moves = [
      Move(position, position + Position(-1, -1)),
      Move(position, position + Position(-1,  0)),
      Move(position, position + Position(-1,  1)),
      Move(position, position + Position( 0, -1)),
      Move(position, position + Position( 0,  1)),
      Move(position, position + Position( 1, -1)),
      Move(position, position + Position( 1,  0)),
      Move(position, position + Position( 1,  1)),
    ];
    for (Move move in moves) {
      if (move.b.inRange && canMove(board, move)) {
        if(!black) {
          //print("King can move $move (score: ${board.scoreMove(move)})!");
        }
        yield move;
      } else if (!black) {
        //print("King can not move $move!");
      }
    }
    if (!moved) {
      // Let's try castling!
      // Castling short (kingside) means:
      //   - nothing is on x=5 or x=6
      //   - king is on x=4 and moves to x=6
      //   - rook is on x=7 and moves to x=5
      if (board.isEmptyAt(Position(5, position.y)) &&
          board.isEmptyAt(Position(6, position.y)) &&
          _isSuitableRookAt(Position(7, position.y), board)) {
        yield Move(position, Position(6, position.y)); 
      }
      // Castling long (queenside) means:
      //   - nothing is on x=1, x=2, or x=3
      //   - king is on x=4 and moves to x=2
      //   - rook is on x=0 and moves to x=3
      if (board.isEmptyAt(Position(1, position.y)) &&
          board.isEmptyAt(Position(2, position.y)) &&
          board.isEmptyAt(Position(3, position.y)) &&
          _isSuitableRookAt(Position(0, position.y), board)) {
        yield Move(position, Position(2, position.y));
      }
    }
  }

  bool _isSuitableRookAt(Position position, ChessBoard board) {
    Cell piece = board.pieceAt(position);
    return piece is Rook && !piece.moved && piece.black == black;
  }

  bool moveCastles(Move move) {
    return move.dx.abs() > 1;
  }

  Move rookMoveForCastling(Move move) {
    if (move.goesLeft) {
      return Move(Position(0, move.a.y), Position(3, move.a.y));
    } else {
      return Move(Position(7, move.a.y), Position(5, move.a.y));
    }
  }

  Piece asMoved(Move move) => King(black, true);
}

class Queen extends Piece {
  const Queen(bool black, bool moved): super(black, moved);
  String get char => "♕ ";
  int get value => 9;

  void verifyMove(ChessBoard board, Move move) {
    if (move.promoteAs != null) {
      throw InvalidMove('$this at ${move.a} cannot be promoted.');
    }
    if (!move.horizontal && !move.vertical && !move.diagonal) {
      throw InvalidMove('$this at ${move.a} must move horizontally, vertically, or diagonally, not $move.');
    }
    for (Position step in move.steps) {
      if (!board.isEmptyAt(step)) {
        throw InvalidMove('$this at ${move.a} cannot move through ${board.pieceAt(step)} at $step.');
      }
    }
    if (!board.isEmptyAt(move.b)) {
      if (board.isBlackAt(move.b) == black) {
        throw InvalidMove('$this at ${move.a} cannot capture own side ${board.pieceAt(move.b)} at ${move.b}.');
      }
    }
  }

  Iterable<Move> movesFrom(Position position, ChessBoard board) sync* {
    yield* movesFor(position, -1, -1, board);
    yield* movesFor(position, -1, 0, board);
    yield* movesFor(position, -1, 1, board);
    yield* movesFor(position, 0, -1, board);
    yield* movesFor(position, 0, 1, board);
    yield* movesFor(position, 1, -1, board);
    yield* movesFor(position, 1, 0, board);
    yield* movesFor(position, 1, 1, board);
  }

  Piece asMoved(Move move) => Queen(black, true);
}
