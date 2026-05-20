import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  unawaited(
    SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]),
  );
  runApp(const SnakeApp());
}

class SnakeApp extends StatelessWidget {
  const SnakeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Snake',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2E7D32),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const SnakeGamePage(),
    );
  }
}

class Cell {
  Cell(this.x, this.y);
  final int x;
  final int y;

  @override
  bool operator ==(Object other) =>
      other is Cell && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(x, y);
}

class SnakeGamePage extends StatefulWidget {
  const SnakeGamePage({super.key});

  @override
  State<SnakeGamePage> createState() => _SnakeGamePageState();
}

class _SnakeGamePageState extends State<SnakeGamePage> {
  static const int cols = 18;
  static const int rows = 22;
  static const Duration tick = Duration(milliseconds: 145);

  final Random _rand = Random();

  late List<Cell> _snake;
  late Cell _food;
  int _dx = 1;
  int _dy = 0;
  int _pendingDx = 1;
  int _pendingDy = 0;
  int _score = 0;
  bool _gameOver = false;
  bool _paused = false;
  Timer? _timer;

  bool get _isRunning => !_gameOver && !_paused;

  @override
  void initState() {
    super.initState();
    _resetGame();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(tick, (_) => _tick());
  }

  void _resetGame() {
    final midY = rows ~/ 2;
    final midX = cols ~/ 2;
    _snake = [
      Cell(midX - 1, midY),
      Cell(midX - 2, midY),
      Cell(midX - 3, midY),
    ];
    _food = _spawnFood();
    _dx = 1;
    _dy = 0;
    _pendingDx = 1;
    _pendingDy = 0;
    _score = 0;
    _gameOver = false;
    _paused = false;
  }

  Cell _spawnFood() {
    final occupied = _snake.toSet();
    Cell c;
    do {
      c = Cell(_rand.nextInt(cols), _rand.nextInt(rows));
    } while (occupied.contains(c));
    return c;
  }

  void _tick() {
    if (!_isRunning) return;
    setState(() {
      _dx = _pendingDx;
      _dy = _pendingDy;

      final head = _snake.first;
      final newHead = Cell(head.x + _dx, head.y + _dy);

      if (newHead.x < 0 ||
          newHead.x >= cols ||
          newHead.y < 0 ||
          newHead.y >= rows) {
        _gameOver = true;
        return;
      }
      if (_snake.contains(newHead)) {
        _gameOver = true;
        return;
      }

      final eating = newHead == _food;
      final grown = [newHead, ..._snake];
      if (eating) {
        _snake = grown;
        _score += 1;
        _food = _spawnFood();
      } else {
        _snake = grown.sublist(0, grown.length - 1);
      }
    });
  }

  void _setDirection(int ndx, int ndy) {
    if (_dx + ndx == 0 && _dy + ndy == 0) return;
    _pendingDx = ndx;
    _pendingDy = ndy;
  }

  void _onSwipe(DragEndDetails d) {
    final vx = d.velocity.pixelsPerSecond.dx;
    final vy = d.velocity.pixelsPerSecond.dy;
    if (vx.abs() < 140 && vy.abs() < 140) return;
    if (vx.abs() > vy.abs()) {
      _setDirection(vx > 0 ? 1 : -1, 0);
    } else {
      _setDirection(0, vy > 0 ? 1 : -1);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Snake'),
        actions: [
          IconButton(
            tooltip: _paused ? 'Resume' : 'Pause',
            onPressed: () {
              if (_gameOver) return;
              setState(() => _paused = !_paused);
            },
            icon: Icon(_paused ? Icons.play_arrow : Icons.pause),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Score: $_score',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                if (_gameOver)
                  FilledButton(
                    onPressed: () => setState(_resetGame),
                    child: const Text('Play again'),
                  ),
              ],
            ),
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final maxW = constraints.maxWidth - 24;
                final maxH = constraints.maxHeight - 8;
                final side = min(maxW, maxH * cols / rows);
                return Center(
                  child: SizedBox(
                    width: side,
                    height: side * rows / cols,
                    child: GestureDetector(
                      onVerticalDragEnd: _onSwipe,
                      onHorizontalDragEnd: _onSwipe,
                      child: CustomPaint(
                        painter: _SnakePainter(
                          cols: cols,
                          rows: rows,
                          snake: _snake,
                          food: _food,
                          gameOver: _gameOver,
                        ),
                        child: const SizedBox.expand(),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          _DirectionPad(onDir: _setDirection),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _DirectionPad extends StatelessWidget {
  const _DirectionPad({required this.onDir});

  final void Function(int dx, int dy) onDir;

  @override
  Widget build(BuildContext context) {
    void dir(int dx, int dy) => onDir(dx, dy);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          IconButton.filledTonal(
            iconSize: 44,
            onPressed: () => dir(0, -1),
            icon: const Icon(Icons.keyboard_arrow_up),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton.filledTonal(
                iconSize: 44,
                onPressed: () => dir(-1, 0),
                icon: const Icon(Icons.keyboard_arrow_left),
              ),
              const SizedBox(width: 64),
              IconButton.filledTonal(
                iconSize: 44,
                onPressed: () => dir(1, 0),
                icon: const Icon(Icons.keyboard_arrow_right),
              ),
            ],
          ),
          IconButton.filledTonal(
            iconSize: 44,
            onPressed: () => dir(0, 1),
            icon: const Icon(Icons.keyboard_arrow_down),
          ),
        ],
      ),
    );
  }
}

class _SnakePainter extends CustomPainter {
  _SnakePainter({
    required this.cols,
    required this.rows,
    required this.snake,
    required this.food,
    required this.gameOver,
  });

  final int cols;
  final int rows;
  final List<Cell> snake;
  final Cell food;
  final bool gameOver;

  @override
  void paint(Canvas canvas, Size size) {
    final cellW = size.width / cols;
    final cellH = size.height / rows;
    final inset = min(cellW, cellH) * 0.1;

    final bg = Paint()..color = const Color(0xFF0D1117);
    canvas.drawRect(Offset.zero & size, bg);

    final grid = Paint()
      ..color = Colors.white.withValues(alpha: 0.04)
      ..strokeWidth = 1;
    for (var x = 0; x <= cols; x++) {
      final dx = x * cellW;
      canvas.drawLine(Offset(dx, 0), Offset(dx, size.height), grid);
    }
    for (var y = 0; y <= rows; y++) {
      final dy = y * cellH;
      canvas.drawLine(Offset(0, dy), Offset(size.width, dy), grid);
    }

    final foodRect = Rect.fromLTWH(
      food.x * cellW + inset,
      food.y * cellH + inset,
      cellW - 2 * inset,
      cellH - 2 * inset,
    );
    canvas.drawRRect(
      RRect.fromRectXY(foodRect, 6, 6),
      Paint()..color = const Color(0xFFFF5252),
    );

    for (var i = 0; i < snake.length; i++) {
      final c = snake[i];
      final r = Rect.fromLTWH(
        c.x * cellW + inset,
        c.y * cellH + inset,
        cellW - 2 * inset,
        cellH - 2 * inset,
      );
      final t = snake.length <= 1 ? 0.0 : i / (snake.length - 1);
      final body = Color.lerp(
        const Color(0xFF81C784),
        const Color(0xFF1B5E20),
        t,
      )!;
      final headBoost = i == 0 ? 0.15 : 0.0;
      canvas.drawRRect(
        RRect.fromRectXY(r, 5, 5),
        Paint()..color = Color.lerp(body, Colors.white, headBoost)!,
      );
    }

    if (gameOver) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()..color = Colors.black.withValues(alpha: 0.55),
      );
      final tp = TextPainter(
        text: const TextSpan(
          text: 'Game over',
          style: TextStyle(
            color: Colors.white,
            fontSize: 28,
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: size.width);
      tp.paint(
        canvas,
        Offset((size.width - tp.width) / 2, (size.height - tp.height) / 2),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SnakePainter oldDelegate) {
    return oldDelegate.gameOver != gameOver ||
        oldDelegate.food != food ||
        !listEquals(oldDelegate.snake, snake);
  }
}
