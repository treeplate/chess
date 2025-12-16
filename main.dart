import 'player.dart';
import 'game.dart';
import 'playera.dart';
import 'playerb.dart';
import 'assertion.dart';
import 'move.dart';

// This variant of chess doesn't care about check; players win
// if they capture an opposing king.
// All rules regarding check and checkmate are therefore ignored,
// for example castling is possible even when a king is in check.

void main() {
  final Player white = PlayerA();
  final Player black = PlayerB();
  ChessGame game = ChessGame(white, black);
  game.play();
  print(game.status);
}