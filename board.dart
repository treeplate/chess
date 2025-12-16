
import 'assertion.dart';
import 'pieces.dart';
import 'move.dart';

enum GameState { playing, whiteLostKing, blackLostKing, threefoldRepetition, fiftyMoveRule, mutualAgreement }

class MoveEvaluation {
  const MoveEvaluation(this.score, this.why);
  final int score;
  final String why;

  MoveEvaluation add(int newScore, String newWhy) {
    return MoveEvaluation(
      score + newScore,
      why != '' ? '$why, $newWhy' : '??, $newWhy',
    );
  }

  @override
  String toString() => '$why: $score';
}

class ChessBoard {
  const ChessBoard._(this._squares, this.gameState, this.previous, this.turn, this.pieceCount, this.moveRuleCount, this.lastDoublePawnMovePosition);

  final List<Cell> _squares;
  final GameState gameState;
  final ChessBoard previous;
  final int turn;
  final int pieceCount;
  final int moveRuleCount;
  final Position lastDoublePawnMovePosition;
  
  static const ChessBoard initial = ChessBoard._([
    Rook(true, false), Knight(true, false), Bishop(true, false), Queen(true, false), King(true, false), Bishop(true, false), Knight(true, false), Rook(true, false),
    Pawn(true, false), Pawn(true, false), Pawn(true, false), Pawn(true, false), Pawn(true, false), Pawn(true, false), Pawn(true, false), Pawn(true, false),
    Empty(), Empty(), Empty(), Empty(), Empty(), Empty(), Empty(), Empty(), 
    Empty(), Empty(), Empty(), Empty(), Empty(), Empty(), Empty(), Empty(), 
    Empty(), Empty(), Empty(), Empty(), Empty(), Empty(), Empty(), Empty(), 
    Empty(), Empty(), Empty(), Empty(), Empty(), Empty(), Empty(), Empty(), 
    Pawn(false, false), Pawn(false, false), Pawn(false, false), Pawn(false, false), Pawn(false, false), Pawn(false, false), Pawn(false, false), Pawn(false, false),
    Rook(false, false), Knight(false, false), Bishop(false, false), Queen(false, false), King(false, false), Bishop(false, false), Knight(false, false), Rook(false, false),
  ], GameState.playing, null, 0, 32, 0, null);

  bool get blackPlaying => turn % 2 == 1;

  bool repeated(int count, int rootPieceCount, List<Cell> rootSquares) {
    if (previous == null) {
      return false;
    }
    if (pieceCount != rootPieceCount) {
      return false;
    }
    if (lastDoublePawnMovePosition != null) {
      return false;
    }
    bool same = true;
    for (int index = 0; index < 64; index += 1) {
      if (_squares[index] != rootSquares[index]) {
        same = false;
        break;
      }
    }
    if (same) {
      if (count == 0) {
        return true;
      }
      return previous.repeated(count - 1, rootPieceCount, rootSquares);
    }
    return previous.repeated(count, rootPieceCount, rootSquares);
  }

  Iterable<Move> get moves sync* {
    if (gameState != GameState.playing) {
      return;
    }
    for (Position position in allPieces(blackPlaying)) {
      final Piece piece = pieceAt(position);
      yield* piece.movesFrom(position, this);
    }
  }

  Iterable<Move> get opponentMoves sync* {
    for (Position position in allPieces(!blackPlaying)) {
      final Piece piece = pieceAt(position);
      yield* piece.movesFrom(position, this);
    }
  }

  Iterable<Position> allPieces(bool black) sync* {
    for (Position position in Position.allSquares) {
      if (!isEmptyAt(position) && (isBlackAt(position) == black)) {
        yield position;
      }
    }
  }

  Iterable<Position> pieces<T extends Piece>(bool black) sync* {
    for (Position position in Position.allSquares) {
      if (pieceAt(position) is T && (isBlackAt(position) == black)) {
        yield position;
      }
    }
  }

  bool isVulnerable(Position position, [bool black]) {
    for (Move move in black ?? blackPlaying == blackPlaying? opponentMoves : moves) {
      if (move.b == position) {
        return true;
      }
    }
    return false;
  }
  
  MoveEvaluation scoreMove(Move move) {
    MoveEvaluation eval = scoreCurrentMove(move, (_, _2)=>0);
    int score = eval.score;
    int negScore = -1;
    String piece = "";
    if(move.a.y < move.b.y) {
      score++;
    }
    if(pieceAt(move.a) is King) {
      score--;
    }
    ChessBoard board = this.move(move);
    if(board.gameState == GameState.threefoldRepetition || board.gameState == GameState.fiftyMoveRule) {
      return MoveEvaluation(50, "draw");
    }
    //if(pieceAt(move.a) is Pawn) score++;
    for(Position position in board.allPieces(blackPlaying)) {
      if (board.isVulnerable(position, blackPlaying) && (board.pieceAt(position) as Piece).value >= negScore) {
        piece = "${board.pieceAt(position)}";
        negScore = (board.pieceAt(position) as Piece).value;
      }
    }
    score -= negScore;
    String why = eval.why;
    if(why == "" && piece == "") why = "no notable happenstances";
    return MoveEvaluation(score, "$why${piece == "" ? "" : " and $piece captured"}");
  }

  MoveEvaluation scoreCurrentMove(Move move, int Function(Move move, ChessBoard board) bonus) {
    int score = 0;
    Piece source = _squares[move.a.y * 8 + move.a.x];
    Cell target = _squares[move.b.y * 8 + move.b.x];
    String why = describeMove(move);
    if (target is Piece) {
      score += (target as Piece).value;
    }
    if (move.promoteAs != null) {
      score += move.promoteAs.value - source.value;
    }
    if (bonus != null) {
      score += bonus(move, this);
    }
    return MoveEvaluation(score, why);
  }

  Move getBestMove(bool didD) {
    MoveEvaluation score = MoveEvaluation(-10000, "default score");
    Move bestMove;
    for (Move move in moves) {
      MoveEvaluation thisScore = scoreMove(move);
      ChessBoard after = this.move(move);
      if(didD == false) {
        thisScore = MoveEvaluation(thisScore.score-after.scoreMove(after.getBestMove(true)).score, "TODO");
      }
      if(thisScore.score > score.score) {
        //print("new score: $thisScore ($move)");
        bestMove = move;
        score = thisScore;
      }
    }
    if(score.score <= -100) {
      print("${blackPlaying ? "Black" : "White"} gives up.");
    }
    return bestMove;
  }

  Cell pieceAt(Position position) {
    assertion(position.inRange, 'Position out of range: $position');
    return _squares[position.y * 8 + position.x];
  }

  bool isEmptyAt(Position position) {
    assertion(position.inRange, 'Position out of range: $position');
    return _squares[position.y * 8 + position.x] is Empty;
  }

  bool isBlackAt(Position position) {
    assertion(position.inRange, 'Position out of range: $position');
    assertion(_squares[position.y * 8 + position.x] is Piece);
    return (_squares[position.y * 8 + position.x] as Piece).black;
  }

  bool canEnter(Position position, bool black) {
    assertion(position.inRange, 'Position out of range: $position');
    final Cell target = _squares[position.y * 8 + position.x];
    return target is Empty || (target as Piece).black != black;
  }

  ChessBoard move(Move move) {
    List<Cell> newSquares = _squares.toList();
    final Piece piece = _squares[move.a.y * 8 + move.a.x] as Piece;
    final Cell target = _squares[move.b.y * 8 + move.b.x];
    bool wasPawnMove = piece is Pawn;
    bool wasCapture = target is Piece;
    bool wasDoublePawnMove = false;
    if (piece is King && (piece as King).moveCastles(move)) {
      final Move rookMove = piece.rookMoveForCastling(move);
      newSquares[rookMove.b.y * 8 + rookMove.b.x] = (pieceAt(rookMove.a) as Piece).asMoved(rookMove);
      newSquares[rookMove.a.y * 8 + rookMove.a.x] = Empty();
    } else if (piece is Pawn && (piece as Pawn).movesDouble(move)) {
      wasDoublePawnMove = true;
    }
    newSquares[move.b.y * 8 + move.b.x] = (pieceAt(move.a) as Piece).asMoved(move);
    newSquares[move.a.y * 8 + move.a.x] = Empty();
    GameState newState = gameState;
    int newPieceCount = wasCapture ? pieceCount - 1 : pieceCount;
    if (target is King) {
      newState = blackPlaying ? GameState.whiteLostKing : GameState.blackLostKing;
    } else {
      if (moveRuleCount+1 >= 50) {
        newState = GameState.fiftyMoveRule;
      }
      if ((lastDoublePawnMovePosition == null) && repeated(2, newPieceCount, newSquares)) {
        newState = GameState.threefoldRepetition;
      }
    }
    return ChessBoard._(
      newSquares,
      newState,
      this,
      turn + 1,
      newPieceCount,
      (wasCapture || wasPawnMove) ? 0 : moveRuleCount + 1,
      wasDoublePawnMove ? move.b : null,
    );
  }
  
  String describeMove(Move move) {
    final Cell cellA = pieceAt(move.a);
    final Cell target = pieceAt(move.b);
    return '${cellA}${target is Empty ? "" : "x"}${move.b}${move.promoteAs == null ? "" : "=${move.promoteAs}"}';
  }

  String toString() {
    final StringBuffer result = StringBuffer();
    int index = 0;
    for (int y = 0; y < 8; y += 1) {
      result.write('${8-y} ');
      for (int x = 0; x < 8; x += 1) {
        result.write('\u001b[48;5;${x % 2 == y % 2 ? "240" : "232"}m');
        result.write(_squares[index]);
        index += 1;
      }
      result.write('\u001b[0m\n');
    }
    result.write('  ');
    for (int x = 0; x < 8; x += 1) {
      result.write('${String.fromCharCode(asciiA + x)} ');
    }
    return result.toString();
  }
}
