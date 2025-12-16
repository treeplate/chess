import 'assertion.dart';
import 'board.dart';
import 'move.dart';

abstract class Player {
  Move play(ChessBoard board);
}