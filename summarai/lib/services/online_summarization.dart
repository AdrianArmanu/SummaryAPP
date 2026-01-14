import 'dart:convert';
import 'package:http/http.dart' as http;
import 'dart:async';

class OnlineSummarization {
  final String apiUrl = 'http://192.168.0.5:5000/summarize';
  final String extractUrl = 'http://192.168.0.5:5000/extract';
  final String fileApiUrl = 'http://192.168.0.5:5000/summarize/file';
  final String healthUrl = 'http://192.168.0.5:5000/health';

  // Flag to prevent duplicate requests
  bool _isProcessingFile = false;

  Future<String> extractTextFromFile(List<int> fileBytes, String fileName) async {
    // Prevent duplicate requests
    if (_isProcessingFile) {
      return 'A file is already being processed. Please wait...';
    }

    try {
      _isProcessingFile = true;

      final request = http.MultipartRequest('POST', Uri.parse(extractUrl));
      request.files.add(http.MultipartFile.fromBytes('file', fileBytes, filename: fileName));

      final isVideo = fileName.toLowerCase().endsWith('.mp4') ||
          fileName.toLowerCase().endsWith('.avi') ||
          fileName.toLowerCase().endsWith('.mov') ||
          fileName.toLowerCase().endsWith('.mkv');

      final isPdf = fileName.toLowerCase().endsWith('.pdf');

      // Longer timeout for PDFs and videos
      final timeout = isVideo
          ? const Duration(minutes: 30)
          : isPdf
          ? const Duration(minutes: 10)
          : const Duration(minutes: 5);

      print('Extracting text from ${fileName}');
      final streamedResponse = await request.send().timeout(timeout);
      final response = await http.Response.fromStream(streamedResponse);

      print('ExtractText - Status code: ${response.statusCode}');

      if (response.statusCode == 200) {
        if (response.body.isEmpty) return 'Empty response from server';
        final data = jsonDecode(response.body);
        return data['text'] ?? 'No text could be extracted from file';
      } else {
        try {
          final errorData = jsonDecode(response.body);
          return 'Extraction error: ${errorData['error'] ?? 'Unknown error'}';
        } catch (_) {
          return 'Failed to extract text. Status code: ${response.statusCode}';
        }
      }
    } catch (e) {
      if (e.toString().contains('Connection closed')) return '';
      return 'Error extracting text: $e';
    } finally {
      _isProcessingFile = false;
    }
  }

  Future<String> summarize(String text, double percentage, String language) async {
    try {
      final body = jsonEncode({
        'text': text,
        'percentage': percentage,
        'language': language,
      });

      print('Sending text to summarize API, ${text.length} characters');
      final response = await http.post(
        Uri.parse(apiUrl),
        headers: {'Content-Type': 'application/json'},
        body: body,
      ).timeout(const Duration(minutes: 3));

      print('Summarize - Status code: ${response.statusCode}');

      if (response.statusCode == 200) {
        if (response.body.isEmpty) return 'Empty response from server';
        final data = jsonDecode(response.body);
        return data['summary'] ?? 'No summary returned';
      } else {
        try {
          final errorData = jsonDecode(response.body);
          return 'Summarization error: ${errorData['error'] ?? 'Unknown error'}';
        } catch (_) {
          return 'Failed to summarize. Status code: ${response.statusCode}';
        }
      }
    } catch (e) {
      if (e.toString().contains('Connection closed')) return '';
      return 'Failed to connect to summarization service: $e';
    }
  }

  Future<String> summarizeFile(List<int> fileBytes, String fileName, double percentage, String language) async {
    // Prevent duplicate requests
    if (_isProcessingFile) {
      return 'A file is already being processed. Please wait...';
    }

    try {
      _isProcessingFile = true;

      final request = http.MultipartRequest('POST', Uri.parse(fileApiUrl));
      request.files.add(http.MultipartFile.fromBytes('file', fileBytes, filename: fileName));
      request.fields['percentage'] = percentage.toString();
      request.fields['language'] = language;

      final isVideo = fileName.toLowerCase().endsWith('.mp4') ||
          fileName.toLowerCase().endsWith('.avi') ||
          fileName.toLowerCase().endsWith('.mov') ||
          fileName.toLowerCase().endsWith('.mkv');
      final isPdf = fileName.toLowerCase().endsWith('.pdf');

      print('Summarizing file ${fileName}, size: ${fileBytes.length} bytes');

      // Longer timeout for PDFs and videos
      final timeout = isVideo
          ? const Duration(minutes: 30)
          : isPdf
          ? const Duration(minutes: 15)
          : const Duration(minutes: 5);

      final streamedResponse = await request.send().timeout(timeout);
      final response = await http.Response.fromStream(streamedResponse);

      print('SummarizeFile - Status code: ${response.statusCode}');

      if (response.statusCode == 200) {
        if (response.body.isEmpty) return 'Empty response from server';
        final data = jsonDecode(response.body);
        return data['summary'] ?? 'No summary returned';
      } else {
        try {
          final errorData = jsonDecode(response.body);
          return 'Summarization error: ${errorData['error'] ?? 'Unknown error'}';
        } catch (_) {
          return 'Failed to summarize file. Status code: ${response.statusCode}';
        }
      }
    } catch (e) {
      if (e.toString().contains('Connection closed')) return '';
      return 'Failed to upload or summarize file: $e';
    } finally {
      _isProcessingFile = false;
    }
  }

  Future<List<String>> getSupportedFormats() async {
    try {
      final response = await http.get(Uri.parse(healthUrl)).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return List<String>.from(data['supported_formats'] ?? []);
      } else {
        return ['.txt', '.docx', '.pdf', '.mp3', '.wav', '.ogg', '.mp4', '.avi', '.mov', '.mkv'];
      }
    } catch (_) {
      return ['.txt', '.docx', '.pdf', '.mp3', '.wav', '.ogg', '.mp4', '.avi', '.mov', '.mkv'];
    }
  }

  Future<bool> isServerOnline() async {
    try {
      final response = await http.get(Uri.parse(healthUrl)).timeout(const Duration(seconds: 5));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}