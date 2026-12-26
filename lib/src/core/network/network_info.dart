import 'package:internet_connection_checker/internet_connection_checker.dart';

abstract class NetworkInfo {
  Future<bool> get isConnected;
}

/// Sample data is bundled with the app, so demo builds never check for a connection.
class SampleNetworkInfo implements NetworkInfo {
  @override
  Future<bool> get isConnected async => true;
}

class NetworkInfoImpl implements NetworkInfo {
  final InternetConnectionChecker connectionChecker;

  NetworkInfoImpl({required this.connectionChecker});

  @override
  Future<bool> get isConnected async {
    final res = await connectionChecker.hasConnection;
    print('Network Connection Status: $res');
    return res;
  }
}
