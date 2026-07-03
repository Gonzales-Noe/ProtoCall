import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/weather_model.dart';

class ApiService {
  /// Fetch weather from Open-Meteo for the provided coordinates.
  /// Defaults to Batangas State University - Lipa Campus coordinates if none provided.
  static Future<WeatherModel> fetchWeather({double lat = 13.956707136250031, double lon = 121.16299195091233}) async {
    final params = {
      'latitude': lat.toString(),
      'longitude': lon.toString(),
      'current_weather': 'true',
      'hourly': 'temperature_2m,apparent_temperature,relativehumidity_2m,dewpoint_2m,uv_index,pressure_msl,visibility,weathercode',
      'daily': 'temperature_2m_max,temperature_2m_min,precipitation_sum,windspeed_10m_max,weathercode',
      'timezone': 'auto',
    };

    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', params);

    try {
      final resp = await http.get(uri).timeout(const Duration(seconds: 15));
      if (resp.statusCode != 200) {
        throw Exception('Failed to fetch weather: ${resp.statusCode}');
      }

      // Decode JSON off the main thread to avoid UI jank
      final Map<String, dynamic> data = await compute(_decodeJson, resp.body);
      return WeatherModel.fromOpenMeteo(data);
    } on TimeoutException catch (_) {
      throw Exception('Request to Open-Meteo timed out.');
    } on http.ClientException catch (e) {
      throw Exception('Network error fetching weather: $e');
    }
  }
}

// Top-level helper used by `compute` to parse JSON in a background isolate.
Map<String, dynamic> _decodeJson(String body) {
  return json.decode(body) as Map<String, dynamic>;
}

