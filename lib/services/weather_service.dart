import 'dart:convert';
import 'package:http/http.dart' as http;

class WeatherService {
  static Future<Map<String, dynamic>?> fetchWeather(String city) async {
    if (city.trim().isEmpty) return null;

    try {
      // Step 1: Geocode city name → lat/lon
      final geoUri = Uri.parse(
        'https://geocoding-api.open-meteo.com/v1/search'
            '?name=${Uri.encodeComponent(city.trim())}&count=1&language=en&format=json',
      );
      final geoRes = await http.get(geoUri).timeout(const Duration(seconds: 8));
      if (geoRes.statusCode != 200) return null;

      final geoData = jsonDecode(geoRes.body) as Map<String, dynamic>;
      final results = geoData['results'] as List?;
      if (results == null || results.isEmpty) return null;

      final lat = results[0]['latitude'] as double;
      final lon = results[0]['longitude'] as double;
      final resolvedCity = results[0]['name'] as String;
      final country = results[0]['country'] as String? ?? '';
      final region = results[0]['admin1'] as String? ?? '';

      // Step 2: Fetch current weather
      final weatherUri = Uri.parse(
        'https://api.open-meteo.com/v1/forecast'
            '?latitude=$lat&longitude=$lon'
            '&current=temperature_2m,relative_humidity_2m,wind_speed_10m,weather_code,apparent_temperature'
            '&wind_speed_unit=kmh&timezone=auto',
      );
      final weatherRes =
      await http.get(weatherUri).timeout(const Duration(seconds: 8));
      if (weatherRes.statusCode != 200) return null;

      final weatherData = jsonDecode(weatherRes.body) as Map<String, dynamic>;
      final current = weatherData['current'] as Map<String, dynamic>;

      // ✅ FIX: null-safe casts to prevent crash
      final code = (current['weather_code'] as num?)?.toInt() ?? 0;

      return {
        'city': resolvedCity,
        'region': region,
        'country': country,
        'lat': lat,
        'lon': lon,
        'temp': (current['temperature_2m'] as num?)?.toDouble() ?? 0.0,
        'feelsLike': (current['apparent_temperature'] as num?)?.toDouble() ?? 0.0,
        'humidity': (current['relative_humidity_2m'] as num?)?.toInt() ?? 0,
        'windSpeed': (current['wind_speed_10m'] as num?)?.toDouble() ?? 0.0,
        'description': _descriptionFromCode(code),
        'icon': _iconFromCode(code),
        'eventTip': _eventTipFromCode(code),
      };
    } catch (e) {
      print('Weather error: $e');
      return null;
    }
  }

  static String _descriptionFromCode(int code) {
    if (code == 0) return 'Clear sky';
    if (code <= 3) return 'Partly cloudy';
    if (code <= 49) return 'Foggy';
    if (code <= 67) return 'Rainy';
    if (code <= 77) return 'Snowy';
    if (code <= 82) return 'Rain showers';
    if (code <= 99) return 'Thunderstorm';
    return 'Unknown';
  }

  static String _iconFromCode(int code) {
    if (code == 0) return '☀️';
    if (code <= 3) return '⛅';
    if (code <= 49) return '🌫️';
    if (code <= 67) return '🌧️';
    if (code <= 77) return '❄️';
    if (code <= 82) return '🌦️';
    if (code <= 99) return '⛈️';
    return '🌡️';
  }

  static String _eventTipFromCode(int code) {
    if (code == 0) return 'Great weather for an outdoor event!';
    if (code <= 3) return 'Good conditions, keep a canopy handy.';
    if (code <= 49) return 'Foggy conditions — plan indoor backup.';
    if (code <= 67) return 'Rain expected — move indoors or arrange a tent.';
    if (code <= 77) return 'Snow likely — confirm vendor travel plans.';
    if (code <= 82) return 'Showers likely — have an indoor backup ready.';
    if (code <= 99) return 'Thunderstorm risk — strongly prefer indoor venue.';
    return 'Check local forecast closer to the event date.';
  }
}