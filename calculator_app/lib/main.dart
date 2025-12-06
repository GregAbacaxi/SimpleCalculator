import 'dart:async';
import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});
  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  ThemeMode _themeMode = ThemeMode.light;

  void _toggleTheme() {
    setState(() {
      _themeMode = _themeMode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Simple Calculator',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple, brightness: Brightness.light),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple, brightness: Brightness.dark),
      ).copyWith(
        textTheme: ThemeData.dark().textTheme.apply(bodyColor: Colors.white, displayColor: Colors.white),
        scaffoldBackgroundColor: Colors.grey[900],
        appBarTheme: AppBarTheme(
          backgroundColor: Colors.deepPurple.shade700,
          titleTextStyle: const TextStyle(color: Colors.white, fontSize: 20),
          iconTheme: const IconThemeData(color: Colors.white),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.grey[800],
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
        ),
      ),
      themeMode: _themeMode,
      home: CalculatorPage(onTripleTap: _toggleTheme),
    );
  }
}

class CalculatorPage extends StatefulWidget {
  final VoidCallback? onTripleTap;
  const CalculatorPage({super.key, this.onTripleTap});
  @override
  State<CalculatorPage> createState() => _CalculatorPageState();
}

class _CalculatorPageState extends State<CalculatorPage> {
  String _expression = '';
  String _result = '';

  bool _muted = false;

  int _titleTapCount = 0;
  Timer? _tapTimer;

  bool _exploded = false;
  bool _showResetButton = false;
  Timer? _explosionTimer;

  bool _show67Overlay = false;
  Timer? _sixtySevenTimer;

  void _handleTitleTap() {
    _titleTapCount++;
    _tapTimer?.cancel();
    if (_titleTapCount >= 3) {
      widget.onTripleTap?.call();
      _titleTapCount = 0;
      return;
    }
    _tapTimer = Timer(const Duration(milliseconds: 800), () {
      _titleTapCount = 0;
    });
  }


  final AudioPlayer _audioPlayer = AudioPlayer();

  late final Source _bipSource;
  late final Source _dingSource;
  late final Source _explosionSource;
  late final Source _sixtySevenSource;

  // Novos campos para mustard
  late final Source _mustardSource;
  bool _showMustardImage = false;
  Timer? _dotHoldTimer;
  bool _dotLongPressed = false;
  bool _isMustardPlaying = false;
  StreamSubscription<Duration>? _mustardPositionSub;
  StreamSubscription<void>? _mustardCompleteSub;

  @override
  void initState() {
    super.initState();
    if (kIsWeb) {
      _bipSource = UrlSource('/assets/src/sound/bip-ok.wav');
      _dingSource = UrlSource('/assets/src/sound/ding-ok.wav');
      _explosionSource = UrlSource('/assets/src/sound/explosion-ok.wav');
      _sixtySevenSource = UrlSource('/assets/src/sound/67-ok.wav');
      _mustardSource = UrlSource('/assets/src/sound/mustard-ok.wav');
    } else {
      _bipSource = AssetSource('src/sound/bip-ok.wav');
      _dingSource = AssetSource('src/sound/ding-ok.wav');
      _explosionSource = AssetSource('src/sound/explosion-ok.wav');
      _sixtySevenSource = AssetSource('src/sound/67-ok.wav');
      _mustardSource = AssetSource('src/sound/mustard-ok.wav');
    }
  }

  @override
  void dispose() {
    _tapTimer?.cancel();
    _explosionTimer?.cancel();
    _sixtySevenTimer?.cancel();
    _dotHoldTimer?.cancel();
    _mustardPositionSub?.cancel();
    _mustardCompleteSub?.cancel();
    super.dispose();
  }

  void _toggleMute() {
    setState(() {
      _muted = !_muted;
    });
  }

  Future<void> _playBip() async {
    if (_muted) return;
    try {
      await _audioPlayer.play(_bipSource);
    } catch (e, st) {
      print('playBip failed: $e\n$st');
    }
  }

  Future<void> _playDing() async {
    if (_muted) return;
    try {
      await _audioPlayer.play(_dingSource);
    } catch (e, st) {
      print('playDing failed: $e\n$st');
    }
  }

  Future<void> _playExplosion() async {
    if (_muted) return;
    try {
      await _audioPlayer.play(_explosionSource);
    } catch (e, st) {
      print('playExplosion failed: $e\n$st');
    }
  }

  Future<void> _playSixtySeven() async { 
    if (_muted) {
      setState(() => _show67Overlay = true);
      _sixtySevenTimer?.cancel();
      _sixtySevenTimer = Timer(const Duration(milliseconds: 1400), () {
        setState(() => _show67Overlay = false);
      });
      return;
    }

    setState(() => _show67Overlay = true);

    final completer = Completer<void>();
    StreamSubscription<void>? sub;
    sub = _audioPlayer.onPlayerComplete.listen((_) {
      if (!completer.isCompleted) completer.complete();
      sub?.cancel();
    });

    try {
      await _audioPlayer.play(_sixtySevenSource);
      await completer.future;
    } catch (e, st) {
      print('play67 failed: $e\n$st');
    } finally {
      sub?.cancel();
      setState(() => _show67Overlay = false);
    }
  }

  // Nova função para tocar mustard e controlar exibição da imagem aos 5s do áudio
  Future<void> _playMustardAndShowAt5s() async {
    if (_isMustardPlaying) return;
    _isMustardPlaying = true;
    _showMustardImage = false;
    _mustardPositionSub?.cancel();
    _mustardCompleteSub?.cancel();

    _mustardPositionSub = _audioPlayer.onPositionChanged.listen((pos) {
      if (!_showMustardImage && pos >= const Duration(seconds: 6)) {
        setState(() => _showMustardImage = true);
      }
    });

    _mustardCompleteSub = _audioPlayer.onPlayerComplete.listen((_) {
      _mustardPositionSub?.cancel();
      _mustardCompleteSub?.cancel();
      setState(() {
        _showMustardImage = false;
        _isMustardPlaying = false;
      });
    });

    try {
      await _audioPlayer.play(_mustardSource);
    } catch (e, st) {
      print('playMustard failed: $e\n$st');
      _mustardPositionSub?.cancel();
      _mustardCompleteSub?.cancel();
      setState(() {
        _showMustardImage = false;
        _isMustardPlaying = false;
      });
    }
  }

  void _startDotHoldTimer() {
    _dotHoldTimer?.cancel();
    _dotLongPressed = false;
    _dotHoldTimer = Timer(const Duration(seconds: 5), () {
      _dotLongPressed = true;
      _startMustardSequence();
    });
  }

  void _cancelDotHoldTimer() {
    _dotHoldTimer?.cancel();
    _dotHoldTimer = null;
  }

  void _startMustardSequence() {
    _playMustardAndShowAt5s();
  }

  void _onPressed(String text) {
    if (_exploded) return;
    if (text == '=') {
      _computeResult();
      return;
    }

    setState(() {
      if (text == 'AC') {
        _expression = '';
        _result = '';
        _playBip();
      } else if (text == '<') {
        if (_expression.isNotEmpty) {
          _expression = _expression.substring(0, _expression.length - 1);
        }
        _playBip();
      } else {
        _playBip();
        if (_isOperator(text) && _expression.isNotEmpty && _isOperator(_expression.characters.last)) {
          _expression = _expression.substring(0, _expression.length - 1) + text;
        } else {
          _expression += text;
        }
      }
    });
  }

  Future<void> _computeResult() async {
    try {
      final r = _evaluateExpression(_expression);
      final formatted = _formatDouble(r);

      setState(() {
        _result = formatted;
      });

      
      if ((r - 67.0).abs() < 1e-9) {
        await _playSixtySeven();
      } else {
        _playDing();
      }
    } catch (_) {
        setState(() {
        _result = 'error';
        _exploded = true;
        _showResetButton = false;
      });
      _playExplosion();
      _explosionTimer?.cancel();
      _explosionTimer = Timer(const Duration(milliseconds: 700), () {
        setState(() {
          _showResetButton = true;
        });
      });
    }
  }

  void _resetAfterExplosion() {
    _explosionTimer?.cancel();
    setState(() {
      _exploded = false;
      _showResetButton = false;
      _expression = '';
      _result = '';
    });
  }

  bool _isOperator(String s) {
    return s == '+' || s == '-' || s == 'x' || s == '/' || s == '%';
  }

  double _evaluateExpression(String expr) {
    
    final tokens = <String>[];
    final buffer = StringBuffer();
    for (int i = 0; i < expr.length; i++) {
      final ch = expr[i];
      if ((ch.codeUnitAt(0) >= '0'.codeUnitAt(0) && ch.codeUnitAt(0) <= '9'.codeUnitAt(0)) || ch == '.') {
        buffer.write(ch);
      } else if (_isOperator(ch)) {
        if (buffer.isNotEmpty) {
          tokens.add(buffer.toString());
          buffer.clear();
        }
        if (ch == '-' && (tokens.isEmpty || _isOperator(tokens.last))) {
          buffer.write(ch);
        } else {
          tokens.add(ch);
        }
      } else {
        throw FormatException('Invalid character');
      }
    }
    if (buffer.isNotEmpty) {
      tokens.add(buffer.toString());
    }

    final out = <String>[];
    final ops = <String>[];
    int prec(String op) {
      if (op == '+' || op == '-') return 1;
      if (op == 'x' || op == '/' || op == '%') return 2;
      return 0;
    }

    for (final token in tokens) {
      if (token.isEmpty) continue;
      if (_isOperator(token)) {
        while (ops.isNotEmpty && prec(ops.last) >= prec(token)) {
          out.add(ops.removeLast());
        }
        ops.add(token);
      } else {
        out.add(token);
      }
    }
    while (ops.isNotEmpty) out.add(ops.removeLast());

    final stack = <double>[];
    for (final t in out) {
      if (_isOperator(t)) {
        if (stack.length < 2) throw FormatException('Invalid expression');
        final b = stack.removeLast();
        final a = stack.removeLast();
        double res;
        switch (t) {
          case '+':
            res = a + b;
            break;
          case '-':
            res = a - b;
            break;
          case 'x':
            res = a * b;
            break;
          case '/':
            if (b == 0) throw FormatException('Division by zero');
            res = a / b;
            break;
          case '%':
            res = a % b;
            break;
          default:
            throw FormatException('Unknown op');
        }
        stack.add(res);
      } else {
        stack.add(double.parse(t));
      }
    }
    if (stack.length != 1) throw FormatException('Invalid expression');
    return stack.first;
  }

  String _formatDouble(double v) {
    const eps = 1e-12; 
    if ((v - v.roundToDouble()).abs() < eps) {
      return v.toInt().toString();
    }
    final s = v.toStringAsFixed(12);
    return s.replaceFirst(RegExp(r'\.?0+$'), '');
  }

  Widget _buildButton(String text, {Color? color, Color? textColor}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final defaultBg = isDark ? Colors.grey[800] : Colors.grey.shade200;
    final defaultText = isDark ? Colors.white : Colors.black;

    final button = ElevatedButton(
      onPressed: () {
        if (text == '.' && _dotLongPressed) {
          _dotLongPressed = false;
          return;
        }
        _onPressed(text);
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: color ?? defaultBg,
        foregroundColor: textColor ?? defaultText,
        padding: const EdgeInsets.all(20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      child: Text(text, style: const TextStyle(fontSize: 24)),
    );

    if (text == '.') {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _startDotHoldTimer(),
        onTapUp: (_) {
          _cancelDotHoldTimer();
        },
        onTapCancel: () => _cancelDotHoldTimer(),
        child: button,
      );
    }

    return button;
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Scaffold(
          appBar: AppBar(
            backgroundColor: (Theme.of(context).brightness == Brightness.dark)
                ? Colors.deepPurple.shade300
                : Colors.deepPurple.shade700,
            iconTheme: IconThemeData(
              color: (Theme.of(context).brightness == Brightness.dark) ? Colors.black : Colors.white,
            ),
            titleTextStyle: TextStyle(
              color: (Theme.of(context).brightness == Brightness.dark) ? Colors.black : Colors.white,
              fontSize: 20,
            ),
            title: GestureDetector(
              onTap: _handleTitleTap,
              child: Text('Simple Calculator',
                  style: TextStyle(
                    color: (Theme.of(context).brightness == Brightness.dark) ? Colors.black : Colors.white,
                  )),
            ),
            actions: [
              IconButton(
                icon: Icon(_muted ? Icons.volume_off : Icons.volume_up,
                    color: (Theme.of(context).brightness == Brightness.dark) ? Colors.black : Colors.white),
                tooltip: _muted ? 'Unmute' : 'Mute',
                onPressed: _toggleMute,
              ),
            ],
          ),
          body: SafeArea(
            child: Column(
              children: [
                Flexible(
                  flex: 2, 
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    color: Colors.black,
                    alignment: Alignment.bottomRight,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          reverse: true,
                          child: Text(
                            _expression.isEmpty ? '0' : _expression,
                            style: const TextStyle(color: Colors.white70, fontSize: 24),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerRight,
                              child: Text(
                                _result.isEmpty ? '0' : _result,
                                style: const TextStyle(color: Colors.white, fontSize: 92, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                Flexible(
                  flex: 4,
                  child: Padding(
                    padding: EdgeInsets.only(
                      left: 8,
                      right: 8,
                      top: 8,
                      bottom: MediaQuery.of(context).viewPadding.bottom + 8,
                    ),
                    child: Column(
                      children: [
                        _buildButtonRow(['AC', '<', '%', '/']),
                        const SizedBox(height: 8),
                        _buildButtonRow(['7', '8', '9', 'x']),
                        const SizedBox(height: 8),
                        _buildButtonRow(['4', '5', '6', '-']),
                        const SizedBox(height: 8),
                        _buildButtonRow(['1', '2', '3', '+']),
                        const SizedBox(height: 8),
                        Expanded(
                          child: Row(
                            children: [
                              Expanded(child: _buildButton('.')),
                              const SizedBox(width: 8),
                              Expanded(child: _buildButton('0')),
                              const SizedBox(width: 8),
                              Expanded(
                                flex: 2,
                                child: _buildButton('=', color: Colors.green.shade600, textColor: Colors.white),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        if (_exploded)
          Positioned.fill(
            child: Container(
              color: Colors.black.withOpacity(0.65),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 1.0, end: 1.6),
                    duration: const Duration(milliseconds: 700),
                    curve: Curves.elasticOut,
                    builder: (context, scale, child) {
                      return Transform.scale(
                        scale: scale,
                        child: child,
                      );
                    },
                    child: Image.asset(
                      'src/img/boom.gif',
                      width: 220,
                      height: 220,
                      fit: BoxFit.contain,
                    ),
                  ),

                  const SizedBox(height: 24),

                  if (_showResetButton)
                    ElevatedButton.icon(
                      onPressed: _resetAfterExplosion,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Reset'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.redAccent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      ),
                    ),
                ],
              ),
            ),
          ),

        if (_show67Overlay)
          Positioned.fill(
            child: Container(
              color: Colors.black.withOpacity(0.5),
              child: Center(
                child: Image.asset(
                  'src/img/67.gif',
                  width: 240,
                  height: 240,
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ),

        if (_showMustardImage)
          Positioned.fill(
            child: Container(
              color: Colors.black.withOpacity(0.5),
              child: Center(
                child: Image.asset(
                  'src/img/mustard.png',
                  width: 260,
                  height: 260,
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildButtonRow(List<String> labels) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: Row(
        children: [
          for (int i = 0; i < labels.length; i++) ...[
            Expanded(child: _buildButton(
              labels[i],
              color: labels[i] == 'AC'
                  ? (isDark ? Colors.red.shade700 : Colors.red.shade400)
                  : (labels[i] == '<'
                      ? (isDark ? Colors.orange.shade700 : Colors.orange.shade400)
                      : (_isOperator(labels[i])
                          ? (isDark ? Colors.deepPurple.shade700 : Colors.deepPurple.shade300)
                          : null)),
              textColor: (labels[i] == 'AC' || labels[i] == '<' || _isOperator(labels[i]))
                  ? Colors.white
                  : null,
            )),
            if (i != labels.length - 1) const SizedBox(width: 8),
          ]
        ],
      ),
    );
  }
}
