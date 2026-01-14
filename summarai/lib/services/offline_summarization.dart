import 'dart:math';

class OfflineSummarization {
  Future<String> summarize(String text, double percentage, String language) async {
    // Basic implementation of extractive summarization
    if (text.isEmpty) return '';

    // Split text into sentences
    final sentences = _splitIntoSentences(text);
    if (sentences.isEmpty) return '';

    // Calculate sentence scores
    final scores = _scoresSentences(sentences);

    // Determine how many sentences to keep
    final keepCount = max(1, (sentences.length * percentage).round());

    // Get the top sentences based on scores
    final topSentenceIndices = _getTopIndices(scores, keepCount);

    // Sort indices to preserve original order
    topSentenceIndices.sort();

    // Combine the selected sentences
    final summarySentences = topSentenceIndices.map((index) => sentences[index]).toList();
    return summarySentences.join(' ');
  }

  List<String> _splitIntoSentences(String text) {
    // Split by common sentence delimiters
    final separators = RegExp(r'[.!?]');
    final parts = text.split(separators);

    // Filter out empty parts and trim
    return parts
        .where((part) => part.trim().isNotEmpty)
        .map((part) => part.trim())
        .toList();
  }

  List<double> _scoresSentences(List<String> sentences) {
    if (sentences.isEmpty) return [];

    // Create a word frequency map
    final wordFrequency = <String, int>{};
    for (final sentence in sentences) {
      final words = sentence.toLowerCase().split(RegExp(r'\s+'))
          .where((word) => word.isNotEmpty);

      for (final word in words) {
        wordFrequency[word] = (wordFrequency[word] ?? 0) + 1;
      }
    }

    // Score each sentence based on word frequency
    final scores = <double>[];
    for (final sentence in sentences) {
      final words = sentence.toLowerCase().split(RegExp(r'\s+'))
          .where((word) => word.isNotEmpty).toList();

      if (words.isEmpty) {
        scores.add(0);
        continue;
      }

      double score = 0;
      for (final word in words) {
        score += wordFrequency[word] ?? 0;
      }

      // Normalize by sentence length to avoid bias towards longer sentences
      scores.add(score / words.length);
    }

    return scores;
  }

  List<int> _getTopIndices(List<double> scores, int count) {
    // Create list of indices
    final indices = List.generate(scores.length, (index) => index);

    // Sort indices by score (descending)
    indices.sort((a, b) => scores[b].compareTo(scores[a]));

    // Return top indices
    return indices.take(count).toList();
  }
}