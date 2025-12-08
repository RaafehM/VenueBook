import 'dart:io';

import 'package:logger/logger.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class FileLoggingService {
  static final FileLoggingService _instance = FileLoggingService._internal();

  factory FileLoggingService() {
    return _instance;
  }

  FileLoggingService._internal();

  Logger? _logger;
  File? _logFile;

  Future<void> init() async {
    final directory = await getApplicationDocumentsDirectory();
    _logFile = File('${directory.path}/app_logs.txt');
    
    _logger = Logger(
      printer: PrettyPrinter(
        methodCount: 2,
        errorMethodCount: 8,
        lineLength: 120,
        colors: false, // Colors don't render well in file
        printEmojis: true,
        dateTimeFormat: DateTimeFormat.dateAndTime,
      ),
      output: FileOutput(
        file: _logFile!,
        overrideExisting: false, 
      ),
    );
  }

  void logInfo(String message) {
    _logger?.i(message);
  }

  void logWarning(String message) {
    _logger?.w(message);
  }

  void logError(String message, {Object? error, StackTrace? stackTrace}) {
    _logger?.e(message, error: error, stackTrace: stackTrace);
  }

  Future<void> shareLogs() async {
    if (_logFile != null && await _logFile!.exists()) {
      await Share.shareXFiles([XFile(_logFile!.path)], text: 'VenueBook Error Logs');
    }
  }
}
