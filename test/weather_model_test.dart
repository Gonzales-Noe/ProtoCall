import 'package:flutter_test/flutter_test.dart';
import 'package:protocall/models/weather_model.dart';

void main() {
  group('WeatherForecastModel.fromJson', () {
    test('parses a valid Open-Meteo daily JSON payload correctly', () {
      final json = {
        'daily': {
          'time': ['2026-07-01', '2026-07-02'],
          'temperature_2m_max': [31.5, 29.0],
          'temperature_2m_min': [24.0, 23.5],
          'precipitation_sum': [0.0, 3.5],
          'windspeed_10m_max': [10.0, 30.0],
          'weathercode': [1, 95],
        }
      };

      final forecast = WeatherForecastModel.fromJson(json);

      expect(forecast.days.length, 2);
      expect(forecast.days[0].tempMax, 31.5);
      expect(forecast.days[0].date, DateTime.parse('2026-07-01'));
    });

    test('returns an empty list when daily data is missing', () {
      final forecast = WeatherForecastModel.fromJson({});
      expect(forecast.days, isEmpty);
    });
  });

  group('DailyForecast operational status logic', () {
    test('returns GO for calm, dry conditions', () {
      final day = DailyForecast(
        date: DateTime(2026, 7, 1),
        tempMax: 30,
        tempMin: 24,
        precipitationSum: 0.0,
        windSpeedMax: 10.0,
        weatherCode: 1,
      );
      expect(day.status, OperationalStatus.go);
      expect(day.statusLabel, 'GO');
    });

    test('returns MONITOR for moderate wind or light rain', () {
      final day = DailyForecast(
        date: DateTime(2026, 7, 1),
        tempMax: 29,
        tempMin: 23,
        precipitationSum: 1.0,
        windSpeedMax: 18.0,
        weatherCode: 51,
      );
      expect(day.status, OperationalStatus.monitor);
    });

    test('returns NO-GO when wind exceeds the safety threshold', () {
      final day = DailyForecast(
        date: DateTime(2026, 7, 1),
        tempMax: 29,
        tempMin: 23,
        precipitationSum: 0.0,
        windSpeedMax: 30.0,
        weatherCode: 2,
      );
      expect(day.status, OperationalStatus.noGo);
    });

    test('returns NO-GO for severe weather codes such as thunderstorms', () {
      final day = DailyForecast(
        date: DateTime(2026, 7, 1),
        tempMax: 28,
        tempMin: 22,
        precipitationSum: 5.0,
        windSpeedMax: 10.0,
        weatherCode: 61,
      );
      expect(day.status, OperationalStatus.noGo);
    });
  });

  group('WeatherModel.fromOpenMeteo', () {
    test('converts valid Open-Meteo JSON into a WeatherModel object', () {
      final json = {
        'timezone': 'America/Los_Angeles',
        'current_weather': {
          'time': '2026-07-01T12:00',
          'temperature': 26.0,
          'windspeed': 12.5,
          'weathercode': 1,
        },
        'hourly': {
          'time': ['2026-07-01T12:00'],
          'temperature_2m': [26.0],
          'apparent_temperature': [27.0],
          'relativehumidity_2m': [55],
          'dewpoint_2m': [14.0],
          'uv_index': [5.0],
          'pressure_msl': [1012.0],
          'visibility': [10.0],
          'weathercode': [1],
        },
        'daily': {
          'temperature_2m_max': [28.0],
          'temperature_2m_min': [18.0],
          'precipitation_sum': [0.0],
          'windspeed_10m_max': [15.0],
          'weathercode': [1],
          'time': ['2026-07-01'],
        },
      };

      final weather = WeatherModel.fromOpenMeteo(json);

      expect(weather.locationName, 'America/Los_Angeles');
      expect(weather.temperature, 26.0);
      expect(weather.feelsLike, 27.0);
      expect(weather.condition, 'Partly Cloudy');
      expect(weather.weatherCode, 1);
      expect(weather.daily, isNotEmpty);
    });
  });
}
