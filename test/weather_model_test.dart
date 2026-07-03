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

    test('returns NO-GO when rain total meets or exceeds the threshold', () {
      final day = DailyForecast(
        date: DateTime(2026, 7, 1),
        tempMax: 28,
        tempMin: 22,
        precipitationSum: 2.0,
        windSpeedMax: 10.0,
        weatherCode: 61,
      );
      expect(day.status, OperationalStatus.noGo);
    });

    test('returns NO-GO for severe weather codes such as thunderstorms', () {
      final day = DailyForecast(
        date: DateTime(2026, 7, 1),
        tempMax: 28,
        tempMin: 22,
        precipitationSum: 0.0,
        windSpeedMax: 5.0,
        weatherCode: 95,
      );
      expect(day.status, OperationalStatus.noGo);
    });
  });
}
