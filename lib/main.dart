import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import 'services/wake_word_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const JarvisApp());
}

class JarvisApp extends StatelessWidget {
  const JarvisApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'J.A.R.V.I.S.',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF050A12),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF39C6FF),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const AssistantHome(),
    );
  }
}

class AssistantHome extends StatefulWidget {
  const AssistantHome({super.key});

  @override
  State<AssistantHome> createState() => _AssistantHomeState();
}

class _AssistantHomeState extends State<AssistantHome>
    with SingleTickerProviderStateMixin {
  final stt.SpeechToText _speech = stt.SpeechToText();
  final FlutterTts _tts = FlutterTts();
  final WakeWordService _wakeWordService = WakeWordService();
  late final AnimationController _pulse;
  bool _available = false;
  bool _listening = false;
  String _status = 'SYSTEM STANDBY';
  String _transcript = 'Say hello to begin your conversation.';
  String _reply = 'Good evening. JARVIS systems are initializing.';
  String _localeId = 'en_GB';
  bool _wakeEnabled = false;
  String? _keywordModelPath;
  String _wakeStatus = 'Wake word is not configured';

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
    _initializeVoice();
  }

  Future<void> _initializeVoice() async {
    _available = await _speech.initialize(
      onStatus: (status) {
        if (!mounted) return;
        setState(() {
          _listening = _speech.isListening;
          _status = _listening ? 'LISTENING' : status.toUpperCase();
        });
      },
      onError: (error) {
        if (!mounted) return;
        setState(() {
          _listening = false;
          _status = 'VOICE INPUT ERROR';
          _reply = error.errorMsg;
        });
      },
    );

    await _tts.awaitSpeakCompletion(true);
    await _tts.setLanguage(_localeId);
    await _tts.setSpeechRate(0.46);
    await _tts.setPitch(0.88);
    await _tts.setVolume(1.0);

    if (!mounted) return;
    setState(() {
      _status = _available ? 'SYSTEM READY' : 'MICROPHONE UNAVAILABLE';
    });
  }

  Future<void> _configureWakeWord() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['ppn'],
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;

      final selected = result.files.single;
      final directory = await getApplicationSupportDirectory();
      final destination = File('${directory.path}/jarvis.ppn');
      if (selected.path != null) {
        await File(selected.path!).copy(destination.path);
      } else if (selected.bytes != null) {
        await destination.writeAsBytes(selected.bytes!, flush: true);
      } else {
        throw Exception('Could not read the selected keyword model.');
      }

      _keywordModelPath = destination.path;
      await _startWakeWord();
    } catch (error) {
      if (!mounted) return;
      setState(() => _wakeStatus = 'Model setup failed: $error');
    }
  }

  Future<void> _startWakeWord() async {
    final modelPath = _keywordModelPath;
    if (modelPath == null) {
      await _configureWakeWord();
      return;
    }

    await _wakeWordService.start(
      keywordModelPath: modelPath,
      onDetected: () {
        unawaited(_onWakeWordDetected());
      },
      onError: (message) {
        if (!mounted) return;
        setState(() {
          _wakeEnabled = false;
          _wakeStatus = message;
        });
      },
    );

    if (!mounted) return;
    setState(() {
      _wakeEnabled = _wakeWordService.isRunning;
      _wakeStatus = _wakeEnabled
          ? 'Listening for “Jarvis” on this device'
          : 'Wake word could not be started';
    });
  }

  Future<void> _onWakeWordDetected() async {
    await _wakeWordService.stop();
    if (!mounted) return;
    setState(() {
      _wakeEnabled = false;
      _wakeStatus = 'Jarvis detected — listening for your command';
    });
    await _startListening();
  }

  Future<void> _stopWakeWord() async {
    await _wakeWordService.stop();
    if (!mounted) return;
    setState(() {
      _wakeEnabled = false;
      _wakeStatus = 'Wake word listening stopped';
    });
  }

  Future<void> _startListening() async {
    if (!_available) {
      await _initializeVoice();
      if (!_available) return;
    }
    await _wakeWordService.stop();
    await _tts.stop();
    setState(() {
      _transcript = 'Listening for your command...';
      _status = 'LISTENING';
      _listening = true;
    });
    await _speech.listen(
      onResult: (result) {
        if (!mounted) return;
        setState(() {
          _transcript = result.recognizedWords;
        });
        if (result.finalResult) {
          _handleCommand(result.recognizedWords);
        }
      },
      localeId: _localeId,
      listenFor: const Duration(seconds: 30),
      pauseFor: const Duration(seconds: 4),
      partialResults: true,
      cancelOnError: true,
    );
  }

  Future<void> _handleCommand(String command) async {
    final normalized = command.trim().toLowerCase();
    String answer;

    if (normalized.isEmpty) {
      answer = 'I did not catch that. Please say it again.';
    } else if (normalized.contains('hello') ||
        normalized.contains('হ্যালো') ||
        normalized.contains('হ্যালো')) {
      answer = 'Hello, Sir. I am listening.';
    } else if (normalized.contains('your name') ||
        normalized.contains('তোমার নাম')) {
      answer = 'I am JARVIS, your personal assistant.';
    } else if (normalized.contains('time')) {
      final now = TimeOfDay.now();
      answer = 'The time is ${now.format(context)}.';
    } else {
      answer = 'I heard you say: $command. My AI brain connection is the next milestone.';
    }

    if (!mounted) return;
    setState(() {
      _reply = answer;
      _status = 'RESPONSE READY';
      _listening = false;
    });
    await _tts.speak(answer);
    if (_wakeEnabled && _keywordModelPath != null) {
      await _startWakeWord();
    }
  }

  Future<void> _stopListening() async {
    await _speech.stop();
    if (!mounted) return;
    setState(() {
      _listening = false;
      _status = 'SYSTEM STANDBY';
    });
  }

  @override
  void dispose() {
    _pulse.dispose();
    _speech.stop();
    _wakeWordService.dispose();
    _tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(painter: _GridPainter()),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.blur_on, color: Color(0xFF48CFFF), size: 27),
                      const SizedBox(width: 9),
                      const Text(
                        'J.A.R.V.I.S.',
                        style: TextStyle(
                          letterSpacing: 4,
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          border: Border.all(color: const Color(0xFF24617D)),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          _status,
                          style: const TextStyle(
                            color: Color(0xFF71D9FF),
                            fontSize: 9,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  Expanded(
                    flex: 5,
                    child: Center(
                      child: AnimatedBuilder(
                        animation: _pulse,
                        builder: (context, child) {
                          final scale = 1 + (_pulse.value * 0.045);
                          return Transform.scale(
                            scale: _listening ? scale : 1,
                            child: child,
                          );
                        },
                        child: _CoreOrb(active: _listening),
                      ),
                    ),
                  ),
                  const Text(
                    'VOICE INTERFACE',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(0xFF5FCFFF),
                      fontSize: 10,
                      letterSpacing: 3,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _InfoPanel(label: 'YOU', text: _transcript),
                  const SizedBox(height: 10),
                  _InfoPanel(label: 'JARVIS', text: _reply),
                  const Spacer(),
                  OutlinedButton.icon(
                    onPressed: _wakeEnabled ? _stopWakeWord : _configureWakeWord,
                    icon: Icon(
                      _wakeEnabled ? Icons.hearing_disabled : Icons.record_voice_over,
                      size: 18,
                    ),
                    label: Text(
                      _wakeEnabled ? 'DISABLE “JARVIS” WAKE WORD' : 'SET UP “JARVIS” WAKE WORD',
                      style: const TextStyle(fontSize: 10, letterSpacing: 1.1),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF8BE1FF),
                      side: const BorderSide(color: Color(0xFF24617D)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    _wakeStatus,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Color(0xFF6B9CB2), fontSize: 10),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    _listening ? 'I AM LISTENING, SIR' : 'TAP TO SPEAK',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFF8ABBD0),
                      fontSize: 10,
                      letterSpacing: 2.5,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Center(
                    child: GestureDetector(
                      onTap: _listening ? _stopListening : _startListening,
                      child: Container(
                        width: 76,
                        height: 76,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFF0B2333),
                          border: Border.all(
                            color: const Color(0xFF4CCFFF),
                            width: 1.5,
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x4439C6FF),
                              blurRadius: 24,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: Icon(
                          _listening ? Icons.stop_rounded : Icons.mic_rounded,
                          color: const Color(0xFF8BE1FF),
                          size: 32,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'ALPHA 0.1  •  ANDROID',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(0xFF456477),
                      fontSize: 9,
                      letterSpacing: 2,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoPanel extends StatelessWidget {
  const _InfoPanel({required this.label, required this.text});

  final String label;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0x99101D2A),
        border: Border.all(color: const Color(0xFF17394D)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF53CFFF),
              fontSize: 9,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            text,
            style: const TextStyle(color: Color(0xFFD5EAF4), fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _CoreOrb extends StatelessWidget {
  const _CoreOrb({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 220,
      height: 220,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            const Color(0xFF2CBFFF).withValues(alpha: active ? 0.30 : 0.18),
            const Color(0xFF0B2840).withValues(alpha: 0.65),
            const Color(0x00050A12),
          ],
          stops: const [0, 0.58, 1],
        ),
        border: Border.all(color: const Color(0xFF2E9DCB), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF27BFFF).withValues(alpha: active ? 0.30 : 0.12),
            blurRadius: active ? 38 : 22,
            spreadRadius: 4,
          ),
        ],
      ),
      child: Center(
        child: Container(
          width: 116,
          height: 116,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFF69D8FF), width: 2),
            gradient: const RadialGradient(
              colors: [Color(0xFF164A69), Color(0xFF071521)],
            ),
          ),
          child: const Icon(
            Icons.all_inclusive_rounded,
            color: Color(0xFF9BE7FF),
            size: 68,
          ),
        ),
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF153044).withValues(alpha: 0.24)
      ..strokeWidth = 0.5;
    const step = 34.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
