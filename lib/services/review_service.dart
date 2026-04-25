import 'dart:convert';
import 'dart:io';
import 'package:archive/archive_io.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import '../models/review_result.dart';

class GroqReviewService {
  // Groq API - free at console.groq.com (no credit card needed)
  static const String _apiUrl = 'https://api.groq.com/openai/v1/chat/completions';

  // 👇 PASTE YOUR GROQ API KEY HERE (starts with gsk_...)
  static const String _apiKey = '';

  // Using Llama 3 - fast and free on Groq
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
        if (parts.contains(dir)) {
          shouldSkip = true;
          break;
        }
      }
      if (shouldSkip) continue;

      final ext = p.extension(filePath).toLowerCase();
      if (!relevantExtensions.contains(ext)) continue;

      try {
        final content = utf8.decode(
          file.content as List<int>,
          allowMalformed: true,
        );
        files[filePath] = content.length > 2500
            ? '${content.substring(0, 2500)}\n... [truncated]'
            : content;
      } catch (_) {}

      if (files.length >= 15) break;
    }
    return files;
  }

  /// Call Groq API (free) to review the Flutter project
  static Future<ReviewResult> reviewProject(String zipPath) async {
    final files = extractFlutterFiles(zipPath);

    if (files.isEmpty) {
      throw Exception(
        'No Flutter source files found in the ZIP.\n'
        'Make sure your ZIP contains .dart files inside a lib/ folder.',
      );
    }

    // Build file content string
    final fileContent = StringBuffer();
    for (final entry in files.entries) {
      fileContent.writeln('=== FILE: ${entry.key} ===');
      fileContent.writeln(entry.value);
      fileContent.writeln();
    }

    final prompt = '''
You are an expert Flutter developer and code reviewer.
Analyze the following Flutter project files and provide a detailed, honest review.

PROJECT FILES:
${fileContent.toString()}

Respond ONLY with a valid JSON object. No markdown, no backticks, no explanation outside the JSON.
Use exactly this structure:
{
  "projectName": "name from pubspec.yaml or inferred from files",
  "overallScore": 7.5,
  "overallVerdict": "One clear sentence summarizing the overall quality of this project",
  "topStrengths": [
    "Specific strength 1 referencing actual code",
    "Specific strength 2",
    "Specific strength 3"
  ],
  "focusArea": "The single most important thing this developer should improve right now",
  "categories": [
    {
      "name": "UI & Design",
      "emoji": "🎨",
      "score": 7.0,
      "summary": "2-3 sentences about the UI quality based on the actual widget code",
      "suggestions": [
        "Specific actionable suggestion 1",
        "Specific actionable suggestion 2",
        "Specific actionable suggestion 3"
      ]
    },
    {
      "name": "Code Structure",
      "emoji": "🏗️",
      "score": 8.0,
      "summary": "2-3 sentences about folder structure, separation of concerns, etc.",
      "suggestions": ["suggestion 1", "suggestion 2", "suggestion 3"]
    },
    {
      "name": "Best Practices",
      "emoji": "✅",
      "score": 6.5,
      "summary": "2-3 sentences about Flutter/Dart conventions and patterns used",
      "suggestions": ["suggestion 1", "suggestion 2", "suggestion 3"]
    },
    {
      "name": "Performance",
      "emoji": "⚡",
      "score": 7.0,
      "summary": "2-3 sentences about widget rebuilds, const usage, state management",
      "suggestions": ["suggestion 1", "suggestion 2", "suggestion 3"]
    },
    {
      "name": "Improvements",
      "emoji": "🚀",
      "score": 6.0,
      "summary": "2-3 sentences about missing features or architectural improvements",
      "suggestions": ["suggestion 1", "suggestion 2", "suggestion 3"]
    }
  ]
}

Be specific — reference actual file names and code patterns you see. Score honestly from 1-10.
''';

    final response = await http.post(
      Uri.parse(_apiUrl),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $_apiKey',
      },
      body: jsonEncode({
        'model': _model,
        'max_tokens': 2048,
        'temperature': 0.3,
        'messages': [
          {
            'role': 'system',
            'content':
                'You are an expert Flutter developer. Always respond with valid JSON only. No markdown, no extra text.',
          },
          {
            'role': 'user',
            'content': prompt,
          }
        ],
      }),
    ).timeout(
      const Duration(seconds: 60),
      onTimeout: () => throw Exception('Request timed out. Please try again.'),
    );

    if (response.statusCode != 200) {
      final body = jsonDecode(response.body);
      final errorMsg = body['error']?['message'] ?? 'Unknown error';
      if (response.statusCode == 401) {
        throw Exception(
          'Invalid API key. Please check your Groq API key in review_service.dart',
        );
      }
      throw Exception('Groq API error: $errorMsg');
    }

    final data = jsonDecode(response.body);
    final text =
        data['choices'][0]['message']['content'] as String;

    // Clean JSON — remove any accidental markdown fences
    String cleanJson = text.trim();
    if (cleanJson.startsWith('```')) {
      cleanJson = cleanJson
          .replaceAll(RegExp(r'```json?'), '')
          .replaceAll('```', '')
          .trim();
    }

    // Find the JSON object in case there's extra text
    final jsonStart = cleanJson.indexOf('{');
    final jsonEnd = cleanJson.lastIndexOf('}');
    if (jsonStart != -1 && jsonEnd != -1) {
      cleanJson = cleanJson.substring(jsonStart, jsonEnd + 1);
    }

    final resultMap = jsonDecode(cleanJson) as Map<String, dynamic>;
    return ReviewResult.fromMap(resultMap);
  }
}
