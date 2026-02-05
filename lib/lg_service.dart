import 'dart:async';
import 'package:dartssh2/dartssh2.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LGService {
  LGService._privateConstructor();
  static final LGService instance = LGService._privateConstructor();

  SSHClient? _client;
  SharedPreferences? _prefs;
  final StreamController<bool> _connectionStream = StreamController<bool>.broadcast();

  Stream<bool> get connectionStatus => _connectionStream.stream;
  bool get isConnected => _client != null && !(_client!.isClosed);

  final Map<String, List<double>> _cityDatabase = {
    'new york': [40.7128, -74.0060, 6000, 60, 0],
    'paris': [48.8566, 2.3522, 5000, 45, 0],
    'tokyo': [35.6762, 139.6503, 6000, 70, 90],
    'london': [51.5074, -0.1278, 5000, 60, 0],
    'sydney': [-33.8688, 151.2093, 8000, 60, 0],
    'india': [20.5937, 78.9629, 3000000, 0, 0],
    'barcelona': [41.3851, 2.1734, 4000, 60, 0],
    'dubai': [25.2048, 55.2708, 5000, 65, 0],
    'san francisco': [37.7749, -122.4194, 5000, 60, 0],
  };

  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  Future<bool> connect() async {
    await init();
    final ip = _prefs?.getString('lg_ip');
    final user = _prefs?.getString('lg_username');
    final pass = _prefs?.getString('lg_password');
    final port = _prefs?.getInt('lg_port') ?? 22;

    if (ip == null || user == null || pass == null) return false;

    try {
      final socket = await SSHSocket.connect(ip, port, timeout: Duration(seconds: 5));
      _client = SSHClient(
        socket,
        username: user,
        onPasswordRequest: () => pass,
      );

      await _client!.run('echo "LG Connected" && chmod 777 /tmp/query.txt');

      _connectionStream.add(true);
      return true;
    } catch (e) {
      print("LG Connection Failed: $e");
      _connectionStream.add(false);
      return false;
    }
  }

  Future<void> disconnect() async {
    _client?.close();
    _client = null;
    _connectionStream.add(false);
  }


  Future<String?> processVoiceCommand(String speechText) async {
    String rawText = speechText.toLowerCase().trim();
    print("Processing Command: $rawText");
    for (String city in _cityDatabase.keys) {

      if (rawText.contains(city)) {
        print("Found City: $city");
        if (!isConnected) {
          bool connected = await connect();
          if (!connected) return "Connection Failed";
        }

        try {
          await _flyToCity(city);
          return "Flying to ${city.toUpperCase()}";
        } catch (e) {
          print("Fly Error: $e");
          return "Error sending command";
        }
      }
    }
    if (rawText.contains("clean") || rawText.contains("stop")) {
      await cleanKML();
      return "Cleaning Liquid Galaxy";
    }
    if (rawText.contains("orbit")) {
      await sendOrbit();
      return "Starting Orbit";
    }
    return null;
  }

  Future<void> _execute(String command) async {
    if (!isConnected) await connect();
    if (_client != null) {
      try {
        await _client!.run(command);
      } catch (e) {
        print("Exec failed: $e");
        disconnect();
      }
    }
  }

  Future<void> _flyToCity(String cityKey) async {
    List<double> data = _cityDatabase[cityKey]!;

    String kml = '<LookAt>'
        '<longitude>${data[1]}</longitude>'
        '<latitude>${data[0]}</latitude>'
        '<range>${data[2]}</range>'
        '<tilt>${data[3]}</tilt>'
        '<heading>${data[4]}</heading>'
        '<gx:altitudeMode>relativeToSeaFloor</gx:altitudeMode>'
        '</LookAt>';


    await _execute('echo "flytoview=$kml" > /tmp/query.txt');
  }

  Future<void> cleanKML() async {
    await _execute('echo "" > /tmp/query.txt');
  }

  Future<void> sendOrbit() async {
    await _execute('echo "playtour=Orbit" > /tmp/query.txt');
  }

  Future<void> saveSettings(String ip, String user, String pass, int port, int rigs) async {
    await init();
    await _prefs?.setString('lg_ip', ip);
    await _prefs?.setString('lg_username', user);
    await _prefs?.setString('lg_password', pass);
    await _prefs?.setInt('lg_port', port);
    await _prefs?.setInt('lg_rigs', rigs);
  }

  String get ip => _prefs?.getString('lg_ip') ?? '';
  String get username => _prefs?.getString('lg_username') ?? '';
  String get password => _prefs?.getString('lg_password') ?? '';
  int get port => _prefs?.getInt('lg_port') ?? 22;
  int get rigs => _prefs?.getInt('lg_rigs') ?? 3;
}