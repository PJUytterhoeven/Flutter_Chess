import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_embed_unity/flutter_embed_unity.dart';

import '../config.dart';

/// De AR-view: Unity (Vuforia) ingebed in Flutter.
///
/// Werkt zoals ArDiscoverPage uit workshop 3:
/// - elke sessie krijgt een eigen sessionId;
/// - Flutter stuurt elke seconde "RequestReady" tot Unity "ready" antwoordt;
/// - daarna stuurt Flutter de stand (LoadGame) en de mogelijke zetten
///   (ShowMoves) naar het GameObject "FlutterBridge".
///
/// Unity stuurt terug (JSON met type + sessionId):
/// - ready
/// - tracking      { found: true/false }  bord gevonden / kwijt
/// - squareTapped  { square: 'e4' }       speler tikte op een vak
/// - error         { message: '...' }
class ArChessView extends StatefulWidget {
  final String fen;
  final String myColor;
  final String? lastMove;
  final String? selectedSquare;
  final List<String> targets;
  final ValueChanged<String> onSquareTapped;
  final ValueChanged<bool>? onTrackingChanged;

  const ArChessView({
    super.key,
    required this.fen,
    required this.myColor,
    required this.onSquareTapped,
    this.lastMove,
    this.selectedSquare,
    this.targets = const [],
    this.onTrackingChanged,
  });

  @override
  State<ArChessView> createState() => _ArChessViewState();
}

class _ArChessViewState extends State<ArChessView> {
  final _sessionId = DateTime.now().microsecondsSinceEpoch.toString();
  Timer? _readyTimer;
  bool _ready = false;
  bool _ended = false;

  @override
  void initState() {
    super.initState();
    // Handshake: blijven vragen tot Unity geladen is.
    _readyTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_ready || _ended) return;
      sendToUnity(unityBridge, 'RequestReady', _sessionId);
    });
  }

  @override
  void didUpdateWidget(covariant ArChessView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_ready) return;

    if (oldWidget.fen != widget.fen) {
      // Nieuwe stand: Unity laat de laatste zet bewegen en zet dan alles goed.
      _loadGame(animate: oldWidget.lastMove != widget.lastMove);
    }
    if (oldWidget.selectedSquare != widget.selectedSquare ||
        oldWidget.targets.join() != widget.targets.join()) {
      _showMoves();
    }
  }

  @override
  void dispose() {
    _ended = true;
    _readyTimer?.cancel();
    sendToUnity(unityBridge, 'ClearSession', _sessionId);
    super.dispose();
  }

  void _loadGame({required bool animate}) {
    debugPrint('Naar Unity: LoadGame (animate: $animate)');
    sendToUnity(
      unityBridge,
      'LoadGame',
      jsonEncode({
        'sessionId': _sessionId,
        'fen': widget.fen,
        'myColor': widget.myColor,
        'lastMove': widget.lastMove,
        'animate': animate,
      }),
    );
  }

  void _showMoves() {
    sendToUnity(
      unityBridge,
      'ShowMoves',
      jsonEncode({
        'sessionId': _sessionId,
        'from': widget.selectedSquare,
        'targets': widget.targets,
      }),
    );
  }

  void _onUnityMessage(String raw) {
    if (!mounted || _ended) return; // pagina al gesloten
    debugPrint('Van Unity: $raw'); // zichtbaar in de flutter run-console
    final Map<String, dynamic> event;
    try {
      event = jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      debugPrint('Onbekend bericht van Unity: $raw');
      return;
    }
    if (event['sessionId'] != _sessionId) return; // oude sessie

    switch (event['type']) {
      case 'ready':
        _ready = true;
        _readyTimer?.cancel();
        _loadGame(animate: false);
        _showMoves();
      case 'tracking':
        widget.onTrackingChanged?.call(event['found'] == true);
      case 'squareTapped':
        widget.onSquareTapped(event['square'] as String);
      case 'error':
        debugPrint('Unity error: ${event['message']}');
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Unity: ${event['message']}')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return EmbedUnity(onMessageFromUnity: _onUnityMessage);
  }
}
