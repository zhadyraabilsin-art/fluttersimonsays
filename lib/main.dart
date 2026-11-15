import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  runApp(const SimonMemoryApp());
}

class SimonMemoryApp extends StatelessWidget {
  const SimonMemoryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Simon Memory Sequence',
      theme: ThemeData.dark(useMaterial3: true),
      home: const SimonGameScreen(),
    );
  }
}

class _PadConfig {
  final String label;
  final Color baseColor;
  final Color activeColor;
  const _PadConfig(this.label, this.baseColor, this.activeColor);
}

class SimonGameScreen extends StatefulWidget {
  const SimonGameScreen({super.key});

  @override
  State<SimonGameScreen> createState() => _SimonGameScreenState();
}

class _SimonGameScreenState extends State<SimonGameScreen> {
  static const List<_PadConfig> _pads = [
    _PadConfig('EMERALD', Color(0xFF065F46), Color(0xFF10B981)),
    _PadConfig('CRIMSON', Color(0xFF991B1B), Color(0xFFEF4444)),
    _PadConfig('AMBER', Color(0xFF92400E), Color(0xFFF59E0B)),
    _PadConfig('COBALT', Color(0xFF1E40AF), Color(0xFF3B82F6)),
  ];

  final List<int> _sequence = [];
  int _userStep = 0;
  int? _litPad;
  bool _isShowingSequence = false;
  bool _isGameOver = false;
  bool _isStarted = false;
  int _bestLevel = 0;

  void _startNewGame() {
    setState(() {
      _sequence.clear();
      _userStep = 0;
      _litPad = null;
      _isGameOver = false;
      _isStarted = true;
    });
    _nextRound();
  }

  Future<void> _nextRound() async {
    final rng = Random();
    _sequence.add(rng.nextInt(4));
    _userStep = 0;

    setState(() {
      _isShowingSequence = true;
    });

    await Future.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;

    final flashDuration = max(220, 480 - (_sequence.length * 18));

    for (final padIndex in _sequence) {
      if (!mounted) return;
      HapticFeedback.selectionClick();
      setState(() => _litPad = padIndex);
      await Future.delayed(Duration(milliseconds: flashDuration));
      if (!mounted) return;
      setState(() => _litPad = null);
      await Future.delayed(const Duration(milliseconds: 160));
    }

    if (!mounted) return;
    setState(() {
      _isShowingSequence = false;
    });
  }

  Future<void> _onPadTap(int index) async {
    if (!_isStarted || _isShowingSequence || _isGameOver) return;

    HapticFeedback.lightImpact();
    setState(() => _litPad = index);
    Future.delayed(const Duration(milliseconds: 180), () {
      if (mounted && _litPad == index) {
        setState(() => _litPad = null);
      }
    });

    if (_sequence[_userStep] == index) {
      _userStep++;
      if (_userStep == _sequence.length) {
        final completedLevel = _sequence.length;
        if (completedLevel > _bestLevel) {
          _bestLevel = completedLevel;
        }
        await Future.delayed(const Duration(milliseconds: 350));
        if (mounted) _nextRound();
      }
    } else {
      HapticFeedback.heavyImpact();
      setState(() {
        _isGameOver = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentLevel = _sequence.isEmpty ? 0 : _sequence.length;

    return Scaffold(
      backgroundColor: const Color(0xFF090D16),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text(
          'Simon Memory Sequence',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: _statBox(
                    'LEVEL',
                    '$currentLevel',
                    const Color(0xFF10B981),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _statBox(
                    'BEST STREAK',
                    '$_bestLevel',
                    const Color(0xFFF59E0B),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFF111827),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white10),
              ),
              child: Text(
                !_isStarted
                    ? 'PRESS START TO BEGIN'
                    : _isGameOver
                    ? 'WRONG SEQUENCE! REACHED LEVEL $currentLevel'
                    : _isShowingSequence
                    ? 'WATCH THE PATTERN...'
                    : 'YOUR TURN (${_userStep + 1} OF ${_sequence.length})',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.0,
                  color: _isGameOver
                      ? const Color(0xFFEF4444)
                      : _isShowingSequence
                      ? const Color(0xFFFBBF24)
                      : const Color(0xFF38BDF8),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: Center(
                child: AspectRatio(
                  aspectRatio: 1,
                  child: GridView.builder(
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 14,
                          mainAxisSpacing: 14,
                        ),
                    itemCount: 4,
                    itemBuilder: (context, idx) {
                      final pad = _pads[idx];
                      final isLit = _litPad == idx;
                      return GestureDetector(
                        onTap: () => _onPadTap(idx),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 110),
                          decoration: BoxDecoration(
                            color: isLit ? pad.activeColor : pad.baseColor,
                            borderRadius: BorderRadius.circular(26),
                            border: Border.all(
                              color: isLit ? Colors.white : Colors.white12,
                              width: isLit ? 3 : 1.5,
                            ),
                            boxShadow: isLit
                                ? [
                                    BoxShadow(
                                      color: pad.activeColor.withValues(
                                        alpha: 0.65,
                                      ),
                                      blurRadius: 24,
                                      spreadRadius: 2,
                                    ),
                                  ]
                                : [],
                          ),
                          child: Center(
                            child: Text(
                              pad.label,
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 13,
                                letterSpacing: 1.2,
                                color: isLit ? Colors.white : Colors.white60,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton.icon(
                onPressed: _isShowingSequence ? null : _startNewGame,
                icon: Icon(
                  _isGameOver ? Icons.refresh : Icons.play_arrow_rounded,
                ),
                label: Text(
                  !_isStarted
                      ? 'START GAME'
                      : _isGameOver
                      ? 'PLAY AGAIN'
                      : 'RESTART',
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.0,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statBox(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF111827),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: Colors.white54,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
