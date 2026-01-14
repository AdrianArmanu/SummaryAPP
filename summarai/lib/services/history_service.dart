import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';

class HistoryItem {
  final String originalText;
  final String summarizedText;
  final DateTime timestamp;
  final double summaryPercentage;
  final String mode; // 'online' or 'offline'

  HistoryItem({
    required this.originalText,
    required this.summarizedText,
    required this.timestamp,
    required this.summaryPercentage,
    required this.mode,
  });

  Map<String, dynamic> toJson() {
    return {
      'originalText': originalText,
      'summarizedText': summarizedText,
      'timestamp': timestamp.toIso8601String(),
      'summaryPercentage': summaryPercentage,
      'mode': mode,
    };
  }

  factory HistoryItem.fromJson(Map<String, dynamic> json) {
    return HistoryItem(
      originalText: json['originalText'] as String,
      summarizedText: json['summarizedText'] as String,
      timestamp: DateTime.parse(json['timestamp'] as String),
      summaryPercentage: json['summaryPercentage'] as double,
      mode: json['mode'] as String,
    );
  }
}

class HistoryService {
  List<HistoryItem> _history = [];
  bool _isInitialized = false;

  // Get the file path for history data
  Future<String> get _localPath async {
    final directory = await getApplicationDocumentsDirectory();
    return directory.path;
  }

  Future<File> get _localFile async {
    final path = await _localPath;
    return File('$path/summarai_history.json');
  }

  // Initialize the history service
  Future<void> _initializeIfNeeded() async {
    if (_isInitialized) return;

    try {
      final file = await _localFile;
      if (await file.exists()) {
        final String contents = await file.readAsString();
        final List<dynamic> jsonList = jsonDecode(contents) as List<dynamic>;
        _history = jsonList
            .map((item) => HistoryItem.fromJson(item as Map<String, dynamic>))
            .toList();
      }
    } catch (e) {
      // If encountering an error, start with empty history
      _history = [];
    }

    _isInitialized = true;
  }

  // Save history to file
  Future<void> _saveHistory() async {
    try {
      final file = await _localFile;
      final String jsonString = jsonEncode(_history.map((item) => item.toJson()).toList());
      await file.writeAsString(jsonString);
    } catch (e) {
      // Handle file save error
      print('Error saving history: $e');
    }
  }

  // Add new item to history
  Future<void> addToHistory({
    required String originalText,
    required String summarizedText,
    required DateTime timestamp,
    required double summaryPercentage,
    required String mode,
  }) async {
    await _initializeIfNeeded();

    final item = HistoryItem(
      originalText: originalText,
      summarizedText: summarizedText,
      timestamp: timestamp,
      summaryPercentage: summaryPercentage,
      mode: mode,
    );

    _history.add(item);
    await _saveHistory();
  }

  // Get all history items
  Future<List<HistoryItem>> getHistory() async {
    await _initializeIfNeeded();
    return List.from(_history.reversed); // Return most recent first
  }

  // Clear all history
  Future<void> clearHistory() async {
    await _initializeIfNeeded();
    _history.clear();
    await _saveHistory();
  }

  // Delete a specific history item
  Future<void> deleteHistoryItem(int index) async {
    await _initializeIfNeeded();
    if (index >= 0 && index < _history.length) {
      _history.removeAt(_history.length - 1 - index); // Adjust for reversed list
      await _saveHistory();
    }
  }
}