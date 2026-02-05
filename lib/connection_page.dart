import 'package:flutter/material.dart';
import 'lg_service.dart';

class ConnectionScreen extends StatefulWidget {
  const ConnectionScreen({super.key});

  @override
  _ConnectionScreenState createState() => _ConnectionScreenState();
}

class _ConnectionScreenState extends State<ConnectionScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _ipController;
  late TextEditingController _userController;
  late TextEditingController _passController;
  late TextEditingController _portController;
  late TextEditingController _rigsController;

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _ipController = TextEditingController();
    _userController = TextEditingController();
    _passController = TextEditingController();
    _portController = TextEditingController();
    _rigsController = TextEditingController();

    _loadSettings();
  }

  @override
  void dispose() {
    _ipController.dispose();
    _userController.dispose();
    _passController.dispose();
    _portController.dispose();
    _rigsController.dispose();
    super.dispose();
  }

  Future<void> _loadSettings() async {
    await LGService.instance.init();

    if (mounted) {
      setState(() {
        _ipController.text = LGService.instance.ip;
        _userController.text = LGService.instance.username;
        _passController.text = LGService.instance.password;
        _portController.text = LGService.instance.port.toString();
        _rigsController.text = LGService.instance.rigs.toString();
      });
    }
  }

  Future<void> _handleConnect() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);

      await LGService.instance.saveSettings(
        _ipController.text,
        _userController.text,
        _passController.text,
        int.tryParse(_portController.text) ?? 22,
        int.tryParse(_rigsController.text) ?? 3,
      );

      bool success = await LGService.instance.connect();

      setState(() => _isLoading = false);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(success ? "Connected Successfully!" : "Connection Failed. Check IP/Pass."),
            backgroundColor: success ? Colors.green : Colors.red,
            duration: Duration(seconds: 2),
          ),
        );
      }
    }
  }

  Future<void> _handleDisconnect() async {
    await LGService.instance.disconnect();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Disconnected"), backgroundColor: Colors.orange),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Connection Settings"), centerTitle: true),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              StreamBuilder<bool>(
                stream: LGService.instance.connectionStatus,
                initialData: LGService.instance.isConnected,
                builder: (context, snapshot) {
                  bool connected = snapshot.data ?? false;
                  return Card(
                    color: connected ? Colors.green.shade50 : Colors.red.shade50,
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Row(
                        children: [
                          Icon(
                            connected ? Icons.check_circle : Icons.error,
                            color: connected ? Colors.green : Colors.red,
                            size: 32,
                          ),
                          SizedBox(width: 16),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                connected ? "CONNECTED" : "DISCONNECTED",
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: connected ? Colors.green.shade900 : Colors.red.shade900,
                                ),
                              ),
                              Text(
                                connected ? "Ready to send commands" : "Connect to control Rig",
                                style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),

              SizedBox(height: 24),
              Text("Rig Credentials", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              SizedBox(height: 16),

              TextFormField(
                controller: _ipController,
                decoration: InputDecoration(
                    labelText: "Master IP Address",
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.lan)
                ),
                keyboardType: TextInputType.number,
                validator: (v) => v!.isEmpty ? "Required" : null,
              ),
              SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _userController,
                      decoration: InputDecoration(labelText: "Username", border: OutlineInputBorder()),
                      validator: (v) => v!.isEmpty ? "Required" : null,
                    ),
                  ),
                  SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                      controller: _passController,
                      decoration: InputDecoration(labelText: "Password", border: OutlineInputBorder()),
                      obscureText: true,
                      validator: (v) => v!.isEmpty ? "Required" : null,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _portController,
                      decoration: InputDecoration(labelText: "SSH Port", border: OutlineInputBorder()),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                      controller: _rigsController,
                      decoration: InputDecoration(labelText: "No. of Rigs", border: OutlineInputBorder()),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),

              SizedBox(height: 32),

              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        backgroundColor: Colors.blueAccent,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: _isLoading ? null : _handleConnect,
                      child: _isLoading
                          ? SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : Text("CONNECT"),
                    ),
                  ),
                  SizedBox(width: 16),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      foregroundColor: Colors.red,
                      side: BorderSide(color: Colors.red),
                    ),
                    onPressed: _handleDisconnect,
                    child: Text("DISCONNECT"),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}