import 'dart:html' as html;
import 'dart:typed_data';

class PickedImageFile {
  final String name;
  final Uint8List bytes;

  const PickedImageFile({required this.name, required this.bytes});
}

Future<PickedImageFile?> pickImageFile() async {
  final input = html.FileUploadInputElement()
    ..accept = 'image/*'
    ..multiple = false;
  input.click();
  await input.onChange.first;
  final file = input.files?.isNotEmpty == true ? input.files!.first : null;
  if (file == null) return null;

  final reader = html.FileReader();
  reader.readAsArrayBuffer(file);
  await reader.onLoad.first;
  final bytes = Uint8List.fromList(reader.result as List<int>);
  return PickedImageFile(name: file.name, bytes: bytes);
}
