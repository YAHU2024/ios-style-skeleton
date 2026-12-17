import 'dart:typed_data';

class Picker {
  Future<Uri?> saveFile(String fileName, Uint8List bytes) async => null;
  Future<Uri?> saveFileWithPath(String fileName, String localPath) async =>
      null;
}

final picker = Picker();
