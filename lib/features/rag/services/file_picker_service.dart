import 'package:file_picker/file_picker.dart';

class FilePickerService {
  const FilePickerService();

  Future<String?> pickDocument() async {
    final result = await FilePicker.platform.pickFiles(
      allowMultiple: false,
      type: FileType.custom,
      allowedExtensions: const ['txt', 'md', 'markdown'],
    );

    return result?.files.firstOrNull?.path;
  }
}
