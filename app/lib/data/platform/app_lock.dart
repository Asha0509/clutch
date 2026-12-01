import 'package:local_auth/local_auth.dart';

/// Fingerprint/face, falling back to the phone's PIN or pattern.
Future<bool> deviceUnlock(String reason) async {
  try {
    return await LocalAuthentication().authenticate(localizedReason: reason);
  } on Object {
    return false;
  }
}
