import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';

// ignore: must_be_immutable
class MemoryRegistrationPreferences implements SharedPreferencesAsync {
  final values = <String, bool>{};
  bool failReads = false;
  bool failWrites = false;
  Completer<void>? readGate;
  int reads = 0;
  int writes = 0;

  @override
  Future<bool?> getBool(String key) async {
    reads++;
    await readGate?.future;
    if (failReads) throw StateError('Preference read failed');
    return values[key];
  }

  @override
  Future<void> setBool(String key, bool value) async {
    writes++;
    if (failWrites) throw StateError('Preference write failed');
    values[key] = value;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
