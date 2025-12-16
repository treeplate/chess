import 'assertion.dart';
import 'board.dart';
import 'move.dart';
import 'pieces.dart';
import 'player.dart';
import 'dart:io';

class PlayerA extends Player {
  Move play(ChessBoard board) {
    return board.getBestMove(false);
  }
}