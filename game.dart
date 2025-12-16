import 'dart:collection';

import 'assertion.dart';
import 'player.dart';
import 'pieces.dart';
import 'board.dart';
import 'move.dart';

class ChessGame {
  ChessGame(this._white, this._black);

  final Player _white;
  final Player _black;

  ChessBoard get board => _board;
  ChessBoard _board = ChessBoard.initial;

  bool get playing => board.gameState == GameState.playing;

  void play() {
    try {
      while (playing) {
        final Move move = (_board.blackPlaying ? _black : _white).play(_board);
        print(
          'Turn ${board.turn}, '
          '${_board.blackPlaying ? 'black' : 'white'} '
          'played ${board.describeMove(move)}:'
        );
        _move(move);
        print(board);
        print('');
      }
    } on InvalidMove catch (e, stack) {
      print('Invalid move! $e\n$stack\n\nAborting game.');
    }
  }

  void _move(Move move) {
    if (board.gameState != GameState.playing) {
      throw InvalidMove('Game is over.');
    }
    if (move == null) {
      throw InvalidMove('Cannot refuse to play.');
    }
    if (!move.inRange) {
      throw InvalidMove('Move $move is out of range.');
    }
    final Cell cellA = board.pieceAt(move.a);
    final Cell target = board.pieceAt(move.b);
    if (cellA is! Piece) {
      throw InvalidMove('Cannot move empty cell.');
    }
    final Piece piece = cellA as Piece;
    if (piece.black != _board.blackPlaying) {
      throw InvalidMove('Specified piece ($piece) is of the wrong color.');
    }
    if (move.stationary) {
      throw InvalidMove('Must actually move; $piece $move has no actual movement.');
    }
    piece.verifyMove(board, move);
    _board = board.move(move);
  }
  
  String get status {
    switch (board.gameState) {
      case GameState.playing: return board.blackPlaying ? 'Black to play.' : 'White to play.';
      case GameState.whiteLostKing: return 'Black wins!';
      case GameState.blackLostKing: return 'White wins!';
      case GameState.threefoldRepetition: return 'Draw by threefold repetition.';
      case GameState.fiftyMoveRule: return 'Draw by fifty move rule.';
    }
  }
}
