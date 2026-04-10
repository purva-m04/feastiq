import 'dart:convert';
import 'package:http/http.dart' as http;

class GeminiService {
  static const String _apiKey = 'AIzaSyCYH9rQJ0sNhZ4dmzn5Qkshyhy4ZYiYG8c';

  static const String _endpoint =
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent';

  static bool get isConfigured => _apiKey.isNotEmpty;

  // ── General chat ──────────────────────────────────────────────────────────
  static Future<String> chat({
    required String userMessage,
    required List<Map<String, String>> history,
    String? eventContext,
  }) async {
    if (!isConfigured) return _fallbackReply(userMessage);

    // Build conversation turns from history (exclude the last user message
    // because we pass it separately as the final user turn)
    final contents = <Map<String, dynamic>>[];

    for (int i = 0; i < history.length; i++) {
      final msg = history[i];
      final role = msg['role'];
      final text = (msg['text'] ?? '').trim();
      if (text.isEmpty) continue;

      if (role == 'user') {
        contents.add({
          'role': 'user',
          'parts': [
            {'text': text}
          ],
        });
      } else if (role == 'bot') {
        // Skip the very first welcome message (index 0) — it's not part of
        // an actual exchange and confuses the model as a lone "model" turn.
        if (i == 0) continue;
        contents.add({
          'role': 'model',
          'parts': [
            {'text': text}
          ],
        });
      }
    }

    // The current user message goes last
    contents.add({
      'role': 'user',
      'parts': [
        {'text': userMessage}
      ],
    });

    final systemInstruction = eventContext != null
        ? 'You are FeastIQ, a friendly and knowledgeable event planning assistant. '
        'The user is planning: $eventContext. '
        'Give concise, practical advice specific to this event. '
        'Use ₹ for currency. Keep responses under 150 words. '
        'Be warm and conversational.'
        : 'You are FeastIQ, a friendly and knowledgeable event planning assistant. '
        'Help with budgets, vendors, food menus, checklists, and general event tips. '
        'Use ₹ for Indian Rupee where relevant. '
        'Keep responses concise (under 150 words) and conversational.';

    final body = jsonEncode({
      'system_instruction': {
        'parts': [
          {'text': systemInstruction}
        ]
      },
      'contents': contents,
      'generationConfig': {
        'temperature': 0.75,
        'maxOutputTokens': 400,
      },
    });

    try {
      final response = await http
          .post(
        Uri.parse('$_endpoint?key=$_apiKey'),
        headers: {'Content-Type': 'application/json'},
        body: body,
      )
          .timeout(const Duration(seconds: 20));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final candidates = data['candidates'] as List?;
        if (candidates != null && candidates.isNotEmpty) {
          final content =
          candidates[0]['content'] as Map<String, dynamic>?;
          final parts = content?['parts'] as List?;
          if (parts != null && parts.isNotEmpty) {
            return (parts[0]['text'] as String?)?.trim() ??
                'I could not generate a reply.';
          }
        }
        // Surface API errors clearly during development
        return 'API error ${response.statusCode}: ${response.body}';
      } else {
        return 'API error ${response.statusCode}. Please try again.';
      }
    } catch (e) {
      return 'Sorry, I had trouble connecting. Please check your internet and try again.';
    }
  }

  // ── AI Menu Architect ─────────────────────────────────────────────────────
  static Future<List<Map<String, dynamic>>> generateMenu({
    required String eventType,
    required int guestCount,
    required double budget,
    required String city,
    required String userPreference,
  }) async {
    if (!isConfigured) return _fallbackMenu(guestCount);

    final foodBudget = (budget * 0.30).round();

    final prompt = '''
You are an expert event catering planner.

The user has made a specific request: "$userPreference"

THIS IS THE MOST IMPORTANT INSTRUCTION: Generate a menu that exactly matches what the user asked for above. 
If they say Italian, give Italian dishes. If they say Mexican, give Mexican. If they say veg, give only vegetarian dishes. 
Follow the user's preference strictly — do NOT default to generic Indian food unless the user asked for it.

Event details:
- Event type: $eventType
- Guest count: $guestCount guests
- City: $city
- Total food budget: ₹$foodBudget (30% of ₹${budget.round()} total)

Rules:
1. All dishes must match the user's cuisine and dietary preference.
2. Scale all servings and costs exactly for $guestCount guests.
3. Estimate realistic costs in ₹ suitable for catering in $city.
4. Distribute dishes across appropriate categories from: Starters, Main Course, Breads, Rice & Biryani, Desserts, Beverages.
   (Use the categories that make sense for the cuisine — e.g. Italian won't need "Rice & Biryani")
5. Total estimated cost across all dishes should stay near ₹$foodBudget.
6. Generate 10 to 16 dishes. Spread across all relevant categories.

Return ONLY a valid JSON array. No explanation, no markdown, no code fences.
Each object must have exactly these keys:
- "itemName": string (dish name)
- "category": string (one of: Starters, Main Course, Breads, Rice & Biryani, Desserts, Beverages)
- "servings": integer (portions for $guestCount guests)
- "calories": integer (per serving)
- "healthTag": string (one of: Healthy, Moderate, Heavy)
- "estimatedCost": number (total cost in ₹ for all servings of this dish)
''';

    final body = jsonEncode({
      'contents': [
        {
          'role': 'user',
          'parts': [
            {'text': prompt}
          ],
        }
      ],
      'generationConfig': {
        'temperature': 0.5,
        'maxOutputTokens': 2500,
      },
    });

    try {
      final response = await http
          .post(
        Uri.parse('$_endpoint?key=$_apiKey'),
        headers: {'Content-Type': 'application/json'},
        body: body,
      )
          .timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final candidates = data['candidates'] as List?;
        if (candidates != null && candidates.isNotEmpty) {
          final content =
          candidates[0]['content'] as Map<String, dynamic>?;
          final parts = content?['parts'] as List?;
          if (parts != null && parts.isNotEmpty) {
            final rawText =
                (parts[0]['text'] as String?)?.trim() ?? '';
            final cleaned = rawText
                .replaceAll('```json', '')
                .replaceAll('```', '')
                .trim();
            final decoded = jsonDecode(cleaned);
            if (decoded is List) {
              return decoded
                  .whereType<Map>()
                  .map((e) => Map<String, dynamic>.from(e))
                  .toList();
            }
          }
        }
      }
    } catch (_) {}

    return _fallbackMenu(guestCount);
  }

  // ── Fallback menu ─────────────────────────────────────────────────────────
  static List<Map<String, dynamic>> _fallbackMenu(int guests) {
    final g = guests;
    return [
      {'itemName': 'Veg Spring Rolls', 'category': 'Starters', 'servings': g, 'calories': 180, 'healthTag': 'Moderate', 'estimatedCost': (g * 35).toDouble()},
      {'itemName': 'Paneer Tikka', 'category': 'Starters', 'servings': g, 'calories': 250, 'healthTag': 'Moderate', 'estimatedCost': (g * 60).toDouble()},
      {'itemName': 'Dal Makhani', 'category': 'Main Course', 'servings': (g * 1.2).round(), 'calories': 320, 'healthTag': 'Moderate', 'estimatedCost': (g * 45).toDouble()},
      {'itemName': 'Paneer Butter Masala', 'category': 'Main Course', 'servings': (g * 1.2).round(), 'calories': 380, 'healthTag': 'Heavy', 'estimatedCost': (g * 55).toDouble()},
      {'itemName': 'Mix Veg Sabzi', 'category': 'Main Course', 'servings': (g * 1.2).round(), 'calories': 200, 'healthTag': 'Healthy', 'estimatedCost': (g * 35).toDouble()},
      {'itemName': 'Butter Naan', 'category': 'Breads', 'servings': (g * 2.5).round(), 'calories': 220, 'healthTag': 'Moderate', 'estimatedCost': (g * 25).toDouble()},
      {'itemName': 'Jeera Rice', 'category': 'Rice & Biryani', 'servings': (g * 1.2).round(), 'calories': 290, 'healthTag': 'Moderate', 'estimatedCost': (g * 30).toDouble()},
      {'itemName': 'Gulab Jamun', 'category': 'Desserts', 'servings': (g * 2).round(), 'calories': 300, 'healthTag': 'Heavy', 'estimatedCost': (g * 40).toDouble()},
      {'itemName': 'Masala Chaas', 'category': 'Beverages', 'servings': g, 'calories': 60, 'healthTag': 'Healthy', 'estimatedCost': (g * 20).toDouble()},
    ];
  }

  // ── Fallback chat replies ─────────────────────────────────────────────────
  static String _fallbackReply(String input) {
    final text = input.toLowerCase();
    if (text.contains('budget')) {
      return 'Split your budget: ~40% venue & decor, ~35% food & catering, ~15% entertainment, ~10% contingency. Always keep that buffer!';
    } else if (text.contains('vendor')) {
      return 'Compare at least 3 vendors per category. Check reviews, confirm pricing in writing, and save their WhatsApp contact.';
    } else if (text.contains('food') || text.contains('menu')) {
      return 'For a balanced menu: 1–2 starters, 2 mains, 1 bread, 1 dessert. Plan ~1.2× portions per guest to avoid running short.';
    } else if (text.contains('task') || text.contains('checklist')) {
      return 'Book venue first, then catering, then decor. Send invites 3 weeks early. Create a day-of timeline and share it with your vendors.';
    } else if (text.contains('guest')) {
      return 'Guest count drives every other decision. Confirm it early — venue, food, chairs, and invites all depend on a firm number.';
    } else if (text.contains('hello') || text.contains('hi')) {
      return 'Hi! I\'m your FeastIQ assistant. Ask me about budgets, vendors, food planning, or checklists — I\'m here to help!';
    }
    return 'Try asking: "How do I split my ₹80,000 budget?", "What vendors do I need for a wedding?" or "Give me a checklist for 100 guests."';
  }
}