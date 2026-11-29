import 'dart:convert';

import 'package:http/http.dart' as http;

/// Gemini-powered JARVIS conversation service.
/// The API key is injected at build time and is never written to source files.
class GeminiService {
  GeminiService({http.Client? client}) : _client = client ?? http.Client();

  static const String _apiKey = String.fromEnvironment('GEMINI_API_KEY');
  static const String _model = 'gemini-3.8-flash';
  static const String _endpoint =
      'https://generativelanguage.googleapis.com/v1beta/models/$_model:generateContent';

  final http.Client _client;
  final List<Map<String, dynamic>> _history = [];

  bool get isConfigured => _apiKey.isNotEmpty;

  Future<String> ask(String prompt) async {
    if (!isConfigured) {
      throw const GeminiException(
        'Gemini API key is not configured in this build.',
      );
    }

    final trimmed = prompt.trim();
    if (trimmed.isEmpty) {
      throw const GeminiException('Please say something first.');
    }

    final contents = <Map<String, dynamic>>[
      ..._history,
      {
        'role': 'user',
        'parts': [
          {'text': trimmed}
        ]
      }
    ];

    final response = await _client
        .post(
          Uri.parse(_endpoint),
          headers: {
            'Content-Type': 'application/json',
            'x-goog-api-key': _apiKey,
          },
          body: jsonEncode({
            'systemInstruction': {
              'parts': [
                {
                  'text': 'You are JARVIS, a helpful personal AI assistant. '
                      'Speak naturally and confidently with a concise, cinematic '
                      'British-assistant manner. The user may speak Bangla, '
                      'English, or Hindi. Always reply in the same language '
                      'the user used. Address the user respectfully. Do not '
                      'claim to control the phone or perform actions unless '
                      'a connected tool actually completed them.'
                }
              ]
            },
            'contents': contents,
            'generationConfig': {
              'temperature': 0.7,
              'maxOutputTokens': 700,
            }
          }),
        )
        .timeout(const Duration(seconds: 45));

    if (response.statusCode != 200) {
      String detail = 'HTTP ${response.statusCode}';
      try {
        final decoded = jsonDecode(response.body);
        detail = decoded['error']?['message']?.toString() ?? detail;
      } catch (_) {
        // Keep the HTTP status if the server did not return JSON.
      }
      throw GeminiException('Gemini request failed: $detail');
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final candidates = decoded['candidates'] as List<dynamic>?;
    if (candidates == null || candidates.isEmpty) {
      throw const GeminiException('Gemini returned an empty response.');
    }

    final candidate = candidates.first as Map<String, dynamic>;
    final parts = candidate['content']?['parts'] as List<dynamic>?;
    final answer = parts
            ?.whereType<Map<String, dynamic>>()
            .map((part) => part['text']?.toString() ?? '')
            .join('\n')
            .trim() ??
        '';

    if (answer.isEmpty) {
      throw const GeminiException('Gemini returned no readable text.');
    }

    _history.addAll([
      {
        'role': 'user',
        'parts': [
          {'text': trimmed}
        ]
      },
      {
        'role': 'model',
        'parts': [
          {'text': answer}
        ]
      }
    ]);

    // Keep the latest 12 turns to limit request size.
    if (_history.length > 24) {
      _history.removeRange(0, _history.length - 24);
    }

    return answer;
  }

  void clearConversation() => _history.clear();

  void dispose() => _client.close();
}

class GeminiException implements Exception {
  const GeminiException(this.message);
  final String message;

  @override
  String toString() => message;
}
