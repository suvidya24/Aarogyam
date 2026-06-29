import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

class FileDownloadHelper {
  static Future<String?> savePdf(Uint8List bytes, String filename) async {
    try {
      Directory? directory;
      if (Platform.isAndroid) {
        directory = Directory('/storage/emulated/0/Download');
        if (!await directory.exists()) {
          directory = await getExternalStorageDirectory();
        }
      } else if (Platform.isIOS) {
        directory = await getApplicationDocumentsDirectory();
      } else {
        directory = await getDownloadsDirectory();
      }
      
      if (directory == null) {
        return null;
      }
      
      String savePath = '${directory.path}/$filename';
      
      // Ensure unique filename if it already exists
      int counter = 1;
      File file = File(savePath);
      while (await file.exists()) {
        final nameWithoutExtension = filename.substring(0, filename.lastIndexOf('.'));
        savePath = '${directory.path}/${nameWithoutExtension}_$counter.pdf';
        file = File(savePath);
        counter++;
      }
      
      await file.writeAsBytes(bytes);
      return savePath;
    } catch (e) {
      debugPrint('Error saving PDF: $e');
      return null;
    }
  }
}
