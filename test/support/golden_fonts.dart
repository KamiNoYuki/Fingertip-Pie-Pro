import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void goldenTestWidgets(String description, WidgetTesterCallback callback) {
  testWidgets(description, callback, skip: !Platform.isLinux, tags: 'golden');
}

Future<void> loadGoldenFonts({bool materialIcons = true}) async {
  if (!Platform.isLinux) return;
  await _loadFont('Noto Sans SC', File('assets/fonts/NotoSansSC-Regular.ttf'));
  await _loadFont('Noto Sans SC', File('assets/fonts/NotoSansSC-Bold.ttf'));
  if (materialIcons) await _loadFont('MaterialIcons', _materialIcons());
}

File _materialIcons() {
  const asset = 'bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf';
  final configuredRoot = Platform.environment['FLUTTER_ROOT'];
  if (configuredRoot != null) {
    final file = File('$configuredRoot/$asset');
    if (file.existsSync()) return file;
  }
  var directory = File(Platform.resolvedExecutable).parent;
  while (directory.parent.path != directory.path) {
    final file = File('${directory.path}/$asset');
    if (file.existsSync()) return file;
    directory = directory.parent;
  }
  throw StateError('MaterialIcons font missing from the active Flutter SDK.');
}

Future<void> _loadFont(String family, File file) async {
  final data = ByteData.sublistView(await file.readAsBytes());
  await (FontLoader(family)..addFont(Future.value(data))).load();
}
