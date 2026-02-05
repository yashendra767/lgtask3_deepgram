class ConnectionModel {
  String ip;
  String username;
  String password;
  int port;
  int rigs;

  ConnectionModel({
    required this.ip,
    required this.username,
    required this.password,
    this.port = 22,
    this.rigs = 3,
  });

  factory ConnectionModel.fromPrefs(String ip, String user, String pass, int port) {
    return ConnectionModel(ip: ip, username: user, password: pass, port: port);
  }
}