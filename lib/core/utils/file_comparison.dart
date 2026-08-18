import 'dart:io';

import 'package:flutter/foundation.dart';

Future<bool> filesHaveSameContent(String firstPath, String secondPath) async {
  if (firstPath == secondPath) return true;
  try {
    final first = File(firstPath);
    final second = File(secondPath);
    if (!await first.exists() || !await second.exists()) return false;
    if (await first.length() != await second.length()) return false;
    return listEquals(await first.readAsBytes(), await second.readAsBytes());
  } on FileSystemException {
    return false;
  }
}
