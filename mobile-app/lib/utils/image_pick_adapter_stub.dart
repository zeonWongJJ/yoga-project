import 'dart:typed_data';

class PickedImageFile {
  final String name;
  final Uint8List bytes;

  const PickedImageFile({required this.name, required this.bytes});
}

Future<PickedImageFile?> pickImageFile() async {
  return null;
}
