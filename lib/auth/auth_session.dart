import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'token_store.dart';

final authSessionProvider = Provider<AuthSession>((ref) {
  final session = AuthSession();
  ref.onDispose(session.dispose);
  return session;
});

class AuthSession extends ChangeNotifier {
  AuthSession() : _token = readToken();
  String? _token;
  String? get token => _token;
  bool get signedIn => _token != null;
  void setToken(String? token) {
    if (_token == token) return;
    _token = token;
    writeToken(token);
    notifyListeners();
  }

  void signOut() => setToken(null);
}
