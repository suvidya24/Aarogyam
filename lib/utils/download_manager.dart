import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

class DownloadManager {
  static Future<void> downloadFile(
    BuildContext context, 
    String url, 
    String fileName,
  ) async {
    if (kIsWeb) {
      // On web, delegating to the browser is the best approach
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
      return;
    }

    // Native app download with progress
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => _DownloadProgressDialog(url: url, fileName: fileName),
    );
  }
}

class _DownloadProgressDialog extends StatefulWidget {
  final String url;
  final String fileName;

  const _DownloadProgressDialog({required this.url, required this.fileName});

  @override
  State<_DownloadProgressDialog> createState() => _DownloadProgressDialogState();
}

class _DownloadProgressDialogState extends State<_DownloadProgressDialog> {
  double _progress = 0.0;
  bool _isDownloading = true;
  bool _hasError = false;
  String _statusText = 'Starting download...';

  @override
  void initState() {
    super.initState();
    _startDownload();
  }

  Future<void> _startDownload() async {
    try {
      final request = http.Request('GET', Uri.parse(widget.url));
      final response = await http.Client().send(request);

      if (response.statusCode != 200) {
        throw Exception('Server returned ${response.statusCode}');
      }

      final contentLength = response.contentLength;
      
      Directory? directory;
      if (Platform.isAndroid) {
        // Try getting external storage download directory, fallback to documents
        directory = await getDownloadsDirectory(); 
        directory ??= await getApplicationDocumentsDirectory();
      } else if (Platform.isIOS) {
        directory = await getApplicationDocumentsDirectory();
      } else {
        directory = await getDownloadsDirectory();
      }
      
      if (directory == null) throw Exception('Could not find directory to save file');

      final savePath = '${directory.path}/${widget.fileName}';
      final file = File(savePath);
      
      int downloadedBytes = 0;
      final sink = file.openWrite();

      response.stream.listen(
        (chunk) {
          sink.add(chunk);
          downloadedBytes += chunk.length;
          if (contentLength != null) {
            setState(() {
              _progress = downloadedBytes / contentLength;
              _statusText = 'Downloading... ${( _progress * 100).toStringAsFixed(1)}%';
            });
          } else {
            setState(() {
              _statusText = 'Downloading... ${(downloadedBytes / 1024 / 1024).toStringAsFixed(2)} MB';
            });
          }
        },
        onDone: () async {
          await sink.close();
          setState(() {
            _isDownloading = false;
            _progress = 1.0;
            _statusText = 'Download Complete!\nSaved to: $savePath';
          });
        },
        onError: (error) async {
          await sink.close();
          setState(() {
            _isDownloading = false;
            _hasError = true;
            _statusText = 'Download failed: $error';
          });
        },
        cancelOnError: true,
      );
    } catch (e) {
      setState(() {
        _isDownloading = false;
        _hasError = true;
        _statusText = 'Download failed: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_hasError ? 'Error' : (_isDownloading ? 'Downloading' : 'Success')),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_isDownloading) ...[
            LinearProgressIndicator(value: _progress > 0 ? _progress : null),
            const SizedBox(height: 16),
          ],
          Text(
            _statusText,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14),
          ),
        ],
      ),
      actions: [
        if (!_isDownloading)
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
      ],
    );
  }
}
