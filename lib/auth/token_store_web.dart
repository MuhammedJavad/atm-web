import 'dart:js_interop';

@JS('window.sessionStorage.getItem')
external JSString? _getItem(JSString key);
@JS('window.sessionStorage.setItem')
external void _setItem(JSString key, JSString value);
@JS('window.sessionStorage.removeItem')
external void _removeItem(JSString key);

String? readToken() {
  try {
    return _getItem('atm.token'.toJS)?.toDart;
  } catch (_) {
    return null;
  }
}

void writeToken(String? token) {
  try {
    if (token == null) {
      _removeItem('atm.token'.toJS);
    } else {
      _setItem('atm.token'.toJS, token.toJS);
    }
  } catch (_) {
    /* A blocked browser store still permits an in-memory session. */
  }
}
