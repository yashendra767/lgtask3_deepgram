import 'dart:async';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:sound_stream/sound_stream.dart';
import 'package:deepgram_speech_to_text/deepgram_speech_to_text.dart';
import 'lg_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _statusText = "Hold Mic to Speak";
  bool _isListening = false;
  Color _micColor = Colors.blueAccent;

  final RecorderStream _recorder = RecorderStream();
  late Deepgram _deepgram;
  StreamSubscription? _audioSubscription;

  final String apiKey = '3d6435954f8b37e7773cd66d45dade3b650c2641';

  @override
  void initState() {
    super.initState();
    LGService.instance.init();
    _initAudio();

    _deepgram = Deepgram(apiKey);
  }

  Future<void> _initAudio() async {
    await _recorder.initialize();
  }

  @override
  void dispose() {
    _recorder.stop();
    _audioSubscription?.cancel();
    super.dispose();
  }

  void _startListening() async {
    var status = await Permission.microphone.request();
    if (status != PermissionStatus.granted) {
      setState(() => _statusText = "Mic Permission Denied");
      return;
    }

    setState(() {
      _isListening = true;
      _micColor = Colors.redAccent;
      _statusText = "Listening...";
    });

    try {
      Stream<List<int>> micStream = _recorder.audioStream;
      await _recorder.start();

      Map<String, dynamic> params = {
        'model': 'nova-2-general',
        'language': 'en',
        'smart_format': 'true',
        'encoding': 'linear16',
        'sample_rate': 16000,
        'interim_results': 'true',
      };

      _audioSubscription = _deepgram.listen.live(micStream, queryParams: params).listen((res) {
        if (res.transcript != null && res.transcript!.isNotEmpty) {
          setState(() => _statusText = "... ${res.transcript} ...");


          if (res.isFinal == true) {
            print("Final Sentence: ${res.transcript}");
            _handleVoiceResult(res.transcript!);
          }
        }
      });
    } catch (e) {
      setState(() => _statusText = "Error: $e");
    }
  }

  void _stopListening() async {
    await _recorder.stop();
    _audioSubscription?.cancel();

    setState(() {
      _isListening = false;
      _micColor = Colors.blueAccent;
    });
  }

  void _handleVoiceResult(String text) async {
    String? response = await LGService.instance.processVoiceCommand(text);

    if (response != null) {
      if (mounted) {
        setState(() => _statusText = " $response");
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("LG Voice Commander"), centerTitle: true),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            StreamBuilder<bool>(
              stream: LGService.instance.connectionStatus,
              initialData: LGService.instance.isConnected,
              builder: (context, snapshot) {
                bool isConnected = snapshot.data ?? false;
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  decoration: BoxDecoration(
                    color: isConnected ? Colors.green.withOpacity(0.1) : Colors.red.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: isConnected ? Colors.green : Colors.red),
                  ),
                  child: Text(
                    isConnected ? "LG Connected" : "LG Disconnected",
                    style: TextStyle(
                      color: isConnected ? Colors.green[800] : Colors.red[800],
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 50),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 30),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: 60),
                child: Text(
                  _statusText,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w500),
                ),
              ),
            ),
            const SizedBox(height: 60),
            GestureDetector(
              onLongPress: _startListening,
              onLongPressUp: _stopListening,
              onLongPressEnd: (_) => _stopListening(),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                height: 120,
                width: 120,
                decoration: BoxDecoration(
                  color: _micColor,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: _micColor.withOpacity(0.4),
                      blurRadius: _isListening ? 30 : 10,
                      spreadRadius: _isListening ? 10 : 2,
                    )
                  ],
                ),
                child: const Icon(Icons.mic, color: Colors.white, size: 50),
              ),
            ),
            const SizedBox(height: 20),
            Text("Hold to Record", style: TextStyle(color: Colors.grey[600])),
          ],
        ),
      ),
    );
  }
}