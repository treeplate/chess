import 'dart:math' show Random;

import 'assertion.dart';
import 'player.dart';
import 'board.dart';
import 'pieces.dart';
import 'move.dart';

int _bonus(Move move, ChessBoard board) {
  if (move.promoteAs is Queen) {
    return 20;
  }
  return 0;
}

class ScoredMove extends Move {
  const ScoredMove(Position a, Position b, Piece promoteAs, this.evaluation) : super(a, b, promoteAs);
  factory ScoredMove.from(Move move, MoveEvaluation evaluation) {
    return ScoredMove(move.a, move.b, move.promoteAs, evaluation);
  }
  factory ScoredMove.evaluate(Move move, ChessBoard board) {
    return ScoredMove(move.a, move.b, move.promoteAs, board.scoreCurrentMove(move, _bonus));
  }

  ScoredMove addNextMove(ScoredMove nextMove) {
    return ScoredMove(
      a, b, promoteAs,
      evaluation.add(
        -nextMove.evaluation.score,
        nextMove.evaluation.why,
      ),
    );
  }

  ScoredMove add(int score, String why) {
    return ScoredMove(
      a, b, promoteAs,
      evaluation.add(score, why),
    );
  }

  final MoveEvaluation evaluation;
}

class PlayerB extends Player {
  PlayerB();
  
  Move play(ChessBoard board) {
    return selectBestMove(board, Random(random.nextInt(4294967296)), true, 0);
  }

  static const int maxDepth = 2;
  static const bool logging = false;

  ScoredMove selectBestMove(ChessBoard board, Random random, bool self, int depth) {
    final List<Move> moves = board.moves.toList();
    List<ScoredMove> scores = List<ScoredMove>.generate(
      moves.length,
      (int index) {
        Move move = moves[index];
        ScoredMove scoredMove = ScoredMove.evaluate(move, board);
        if (depth < maxDepth) {
          ChessBoard nextBoard = board.move(move);
          switch (nextBoard.gameState) {
            case GameState.playing:
              scoredMove = scoredMove.addNextMove(selectBestMove(nextBoard, random, !self, depth + 1));
              break;
            case GameState.whiteLostKing:
              scoredMove = scoredMove.add(board.blackPlaying ? 1000000 : -1000000, 'white loss');
              break;
            case GameState.blackLostKing:
              scoredMove = scoredMove.add(board.blackPlaying ? -1000000 : 1000000, 'black loss');
              break;
            case GameState.threefoldRepetition:
            case GameState.fiftyMoveRule:
            case GameState.mutualAgreement:
              scoredMove = scoredMove.add(self ? -500 : 500, 'draw');
              break;
          }
        }
        return scoredMove;
      }
    );
    scores.sort((ScoredMove a, ScoredMove b) => a.evaluation.score - b.evaluation.score);
    if (depth == 0 && logging) {
      for (ScoredMove move in scores) {
        print('- considering ${board.describeMove(move)} (score ${move.evaluation})');
      }
    }
    return scores.last;
  }
}