import 'dart:io';

import 'package:integration_test/integration_test_driver_extended.dart';

Future<void> main() async {
  const screenshotDirectory = 'artifacts/stage-e2/screenshots';
  await integrationDriver(
    onScreenshot:
        (String name, List<int> bytes, [Map<String, Object?>? args]) async {
          final directory = Directory(screenshotDirectory)
            ..createSync(recursive: true);
          final safeName = name.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
          final image = File(
            '${directory.path}${Platform.pathSeparator}$safeName.png',
          );
          image.writeAsBytesSync(bytes, flush: true);
          return image.lengthSync() > 0;
        },
    writeResponseOnFailure: true,
  );
}
