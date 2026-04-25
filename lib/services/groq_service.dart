import 'dart:convert';
import 'dart:io';
import 'package:archive/archive_io.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import '../models/review_result.dart';

class GroqReviewService {
  // Groq API - free at console.groq.com (no credit card needed)
  // Replace with your key starting with gsk_...
  static const String _apiKey = 'YOUR_GROQ_API_KEY';
  static const String _apiUrl = 'https://api.groq.com/openai/v1/chat/completions';
  // Free fast model from Groq
  static const String _model = 'llama-3.3-70b-versatile';

  /// Extract relevant Flutter files from ZIP
  static Map<String, String> extractFlutterFiles(String zipPath) {
    final bytes = File(zipPath).readAsBytesSync();
    final archive = ZipDecoder().decodeBytes(bytes);
    final Map<String, String> files = {};

    const relevantExtensions = ['.dart', '.yaml', '.yml'];
    const skipDirs = [
      'build', '.dart_tool', '.idea', '.gradle',
      'android', 'ios', 'linux', 'macos', 'windows', 'web'
    ];

    for (final file in archive) {
      if (!file.isFile) continue;
      final filePath = file.name;
      final parts = filePath.split('/');
      bool shouldSkip = false;
      for (final dir in skipDirs) {
        if (parts.contains(dir)) { shouldSkip = true; break; }
      }
      if (shouldSkip) continue;

      final ext = p.extension(filePath).toLowerCase();
      if (!relevantExtensions.contains(ext)) continue;

      try {
        final content = utf8.decode(file.content as List<int>, allowMalformed: true);
        files[filePath] = content.length > 3000
            ? content.substring(0, 3000) + '\n... [truncated]'
            : content;
      } catch (_) {}

      if (files.length >= 20) break;
    }
    return files;
  }

  /// Build the prompt from extracted files
  static String buildPrompt(Map<String, String> files) {
    final buffer = StringBuffer();
    for (final entry in files.entries) {
      buffer.writeln('=== FILE: ${entry.key} ===');
      buffer.writeln(entry.value);
      buffer.writeln();
    }

    return '''
You are an expert Flutter developer and code reviewer. Analyze the following Flutter project files.

PROJECT FILES:
${buffer.toString()}

Respond ONLY with a valid JSON object — no markdown, no backticks, no explanation. Just raw JSON:
{
  "projectName": "name from pubspec.yaml or folder name",
  "overallScore": 7.5,
  "overallVerdict": "One sentence overall verdict about this project",
  "topStrengths": ["strength 1", "strength 2", "strength 3"],
  "focusArea": "The single most important area this developer should focus on improving",
  "categories": [
    {
      "name": "UI & Design",
      "emoji": "🎨",
      "score": 7.0,
      "summary": "2-3 sentence summary of UI quality based on the code",
      "suggestions": ["specific suggestion 1", "specific suggestion 2", "specific suggestion 3"]
    },
    {
      "name": "Code Structure",
      "emoji": "🏗️",
      "score": 8.0,
      "summary": "2-3 sentence summary of how well the code is organized",
      "suggestions": ["specific suggestion 1", "specific suggestion 2", "specific suggestion 3"]
    },
    {
      "name": "Best Practices",
      "emoji": "✅",
      "score": 6.5,
      "summary": "2-3 sentence summary of Flutter and Dart best practices followed",
      "suggestions": ["specific suggestion 1", "specific suggestion 2", "specific suggestion 3"]
    },
    {
      "name": "Performance",
      "emoji": "⚡",
      "score": 7.0,
      "summary": "2-3 sentence summary of performance considerations in the code",
      "suggestions": ["specific suggestion 1", "specific suggestion 2", "specific suggestion 3"]
    },
    {
      "name": "Improvements",
      "emoji": "🚀",
      "score": 6.0,
      "summary": "2-3 sentence summary of overall improvement areas",
      "suggestions": ["specific suggestion 1", "specific suggestion 2", "specific suggestion 3"]
    }
  ]
}

Be specific. Reference actual file names and code from the project. Score honestly from 1 to 10.
''';
  }

  /// Call Groq API and return ReviewResult
  static Future<ReviewResult> reviewProject(String zipPath) async {
    if (_apiKey == 'YOUR_GROQ_API_KEY') {
      throw Exception('Please add your Groq API key in lib/services/groq_service.dart');
    }

    final files = extractFlutterFiles(zipPath);
    if (files.isEmpty) {
      throw Exception('No Flutter source files found in the ZIP. Make sure it contains .dart files inside a lib/ folder.');
    }

    final prompt = buildPrompt(files);

    final response = await http.post(
      Uri.parse(_apiUrl),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $_apiKey',
      },
      body: jsonEncode({
        'model': _model,
        'messages': [
          {
            'role': 'system',
            'content': 'You are an expert Flutter code reviewer. Always respond with valid raw JSON only. No markdown, no backticks, no extra text.',
          },
          {
            'role': 'user',
            'content': prompt,
          },
        ],
        'max_tokens': 2000,
        'temperature': 0.3,
      }),
    );

    if (response.statusCode != 200) {
      final error = jsonDecode(response.body);
      throw Exception('Groq API error: ${error['error']?['message'] ?? response.body}');
    }

    final data = jsonDecode(response.body);
    String text = data['choices'][0]['message']['content'] as String;

    // Clean up any accidental markdown wrapping
    text = text.trim();
    if (text.startsWith('```')) {
      text = text.replaceAll(RegExp(r'```json?'), '').replaceAll('```', '').trim();
    }

    // Find JSON object in response
    final start = text.indexOf('{');
    final end = text.lastIndexOf('}');
    if (start != -1 && end != -1) {
      text = text.substring(start, end + 1);
    }

    final resultMap = jsonDecode(text) as Map<String, dynamic>;
    return ReviewResult.fromMap(resultMap);
  }
}
