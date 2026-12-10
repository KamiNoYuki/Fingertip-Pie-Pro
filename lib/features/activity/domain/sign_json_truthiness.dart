/// JavaScript truthiness for JSON values consumed by the original client.
/// This is a client branch condition, not a complete server-side contract.
bool signJsonTruthy(Object? value) {
  if (value == null || value == false || value == 0 || value == '') {
    return false;
  }
  if (value is bool ||
      value is num ||
      value is String ||
      value is List ||
      value is Map) {
    return true;
  }
  throw const FormatException('unexpected JSON value');
}
