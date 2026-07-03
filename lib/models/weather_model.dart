class WeatherModel {
  final String locationName;
  final DateTime updatedAt;
  final double temperature;
  final double feelsLike;
  final String condition;
  final double windMax;
  final double rain24h;
  final double tempMin;
  final double tempMax;
  final int humidity;
  final double uvIndex;
  final double pressure;
  final double dewPoint;
  final double visibility;
  final int weatherCode;
  final List<DailyForecast> daily;

  WeatherModel({
    required this.locationName,
    required this.updatedAt,
    required this.temperature,
    required this.feelsLike,
    required this.condition,
    required this.windMax,
    required this.rain24h,
    required this.tempMin,
    required this.tempMax,
    required this.humidity,
    required this.uvIndex,
    required this.pressure,
    required this.dewPoint,
    required this.visibility,
    required this.weatherCode,
    this.daily = const [],
  });

  factory WeatherModel.fromOpenMeteo(Map<String, dynamic> json) {
    // Get current weather time and hourly index
    final current = json['current_weather'] ?? {};
    final hourly = json['hourly'] ?? {};
    final daily = json['daily'] ?? {};

    String currentTime = current['time'] ?? '';
    int idx = 0;
    if (hourly['time'] is List) {
      idx = (hourly['time'] as List).indexOf(currentTime);
      if (idx < 0) idx = 0;
    }

    double parseDouble(dynamic v) {
      if (v == null) return 0.0;
      if (v is num) return v.toDouble();
      return double.tryParse(v.toString()) ?? 0.0;
    }

    int parseInt(dynamic v) {
      if (v == null) return 0;
      if (v is int) return v;
      return int.tryParse(v.toString()) ?? 0;
    }

    final temperature = parseDouble(current['temperature'] ?? (hourly['temperature_2m'] is List ? hourly['temperature_2m'][idx] : 0.0));
    final feelsLike = parseDouble(hourly['apparent_temperature'] is List ? hourly['apparent_temperature'][idx] : temperature);
    final humidity = parseInt(hourly['relativehumidity_2m'] is List ? hourly['relativehumidity_2m'][idx] : 0);
    final dew = parseDouble(hourly['dewpoint_2m'] is List ? hourly['dewpoint_2m'][idx] : 0.0);
    final uv = parseDouble(hourly['uv_index'] is List ? hourly['uv_index'][idx] : 0.0);
    final pressure = parseDouble(hourly['pressure_msl'] is List ? hourly['pressure_msl'][idx] : 0.0);
    final visibility = parseDouble(hourly['visibility'] is List ? hourly['visibility'][idx] : 0.0);
    final weatherCode = parseInt(current['weathercode'] ?? (hourly['weathercode'] is List ? hourly['weathercode'][idx] : 0));

    final wind = parseDouble(current['windspeed'] ?? 0.0);
    final rain24 = parseDouble(daily['precipitation_sum'] is List ? daily['precipitation_sum'][0] : 0.0);
    final tmax = parseDouble(daily['temperature_2m_max'] is List ? daily['temperature_2m_max'][0] : temperature);
    final tmin = parseDouble(daily['temperature_2m_min'] is List ? daily['temperature_2m_min'][0] : temperature);

    String condition = _mapWeatherCodeToString(weatherCode);

    DateTime updated = DateTime.now();
    try {
      updated = DateTime.parse(current['time']);
    } catch (_) {}

    final forecast = WeatherForecastModel.fromJson(json);

    return WeatherModel(
      locationName: json['timezone'] ?? 'Unknown',
      updatedAt: updated,
      temperature: temperature,
      feelsLike: feelsLike,
      condition: condition,
      windMax: wind,
      rain24h: rain24,
      tempMin: tmin,
      tempMax: tmax,
      humidity: humidity,
      uvIndex: uv,
      pressure: pressure,
      dewPoint: dew,
      visibility: visibility,
      weatherCode: weatherCode,
      daily: forecast.days,
    );
  }

  static String _mapWeatherCodeToString(int code) {
    // Based on Open-Meteo weather codes
    if (code == 0) return 'Clear';
    if (code == 1 || code == 2 || code == 3) return 'Partly Cloudy';
    if (code == 45 || code == 48) return 'Fog';
    if (code == 51 || code == 53 || code == 55) return 'Drizzle';
    if (code == 61 || code == 63 || code == 65) return 'Rain';
    if (code == 71 || code == 73 || code == 75) return 'Snow';
    if (code == 80 || code == 81 || code == 82) return 'Rain Showers';
    if (code == 95 || code == 96 || code == 99) return 'Thunderstorms';
    return 'Unknown';
  }
}
/// Operational decision returned by the Predictive Risk Analytics logic.
enum OperationalStatus { go, monitor, noGo }

/// Represents a single day of forecast data plus the automated
/// Go / Monitor / No-Go safety classification for that day.
class DailyForecast {
  final DateTime date;
  final double tempMax;
  final double tempMin;
  final double precipitationSum;
  final double windSpeedMax;
  final int weatherCode;

  DailyForecast({
    required this.date,
    required this.tempMax,
    required this.tempMin,
    required this.precipitationSum,
    required this.windSpeedMax,
    required this.weatherCode,
  });

// Calibrated thresholds modeled on practical outdoor event safety tolerances
  // for open grounds (canopy tents, electronic audio setups, staging).
  static const double _windNoGoThreshold = 30.0; // km/h (Strong wind gusts dangerous for tents)
  static const double _windMonitorThreshold = 20.0; // km/h (Breezes requiring secured rigging)
  static const double _rainNoGoThreshold = 5.0; // mm (Heavy rain risking pooling/equipment damage)
  static const double _rainMonitorThreshold = 0.5; // mm (Light drizzle/showers requiring tarps)
  
  // Severe WMO codes indicating immediate hazards (Heavy Rain: 65, Thunderstorms: 95, 96, 99)
  static const List<int> _severeWeatherCodes = [65, 95, 96, 99];
  
  // Marginal WMO codes indicating caution (Drizzle: 51-55, Slight/Moderate Rain: 61-63, Showers: 80-82)
  static const List<int> _marginalWeatherCodes = [51, 53, 55, 61, 63, 80, 81, 82];

  /// Core decision engine: evaluates wind, rain, and weather code
  /// against the safety matrix and returns a single operational call.
  OperationalStatus get status {
    final bool severeWeather = _severeWeatherCodes.contains(weatherCode);

    // 1. NO-GO: Dangerous winds, heavy continuous rainfall, or thunderstorm hazards
    if (windSpeedMax >= _windNoGoThreshold ||
        precipitationSum >= _rainNoGoThreshold ||
        severeWeather) {
      return OperationalStatus.noGo;
    }

    final bool marginalWeather = _marginalWeatherCodes.contains(weatherCode);

    // 2. MONITOR: Light drizzle/showers, moderate breezes, or overcast marginal codes
    if (windSpeedMax >= _windMonitorThreshold ||
        precipitationSum >= _rainMonitorThreshold ||
        marginalWeather) {
      return OperationalStatus.monitor;
    }

    // 3. GO: Safe, clear, or slightly cloudy conditions
    return OperationalStatus.go;
  }

  String get statusLabel {
    switch (status) {
      case OperationalStatus.go:
        return 'GO';
      case OperationalStatus.monitor:
        return 'MONITOR';
      case OperationalStatus.noGo:
        return 'NO-GO';
    }
  }

  String get conditionDescription => _describeWeatherCode(weatherCode);

  static String _describeWeatherCode(int code) {
    const Map<int, String> codes = {
      0: 'Clear sky',
      1: 'Mainly clear',
      2: 'Partly cloudy',
      3: 'Overcast',
      45: 'Fog',
      48: 'Depositing rime fog',
      51: 'Light drizzle',
      53: 'Moderate drizzle',
      55: 'Dense drizzle',
      61: 'Slight rain',
      63: 'Moderate rain',
      65: 'Heavy rain',
      71: 'Slight snow fall',
      73: 'Moderate snow fall',
      75: 'Heavy snow fall',
      80: 'Slight rain showers',
      81: 'Moderate rain showers',
      82: 'Violent rain showers',
      95: 'Thunderstorm',
      96: 'Thunderstorm with slight hail',
      99: 'Thunderstorm with heavy hail',
    };
    return codes[code] ?? 'Unknown condition';
  }

  factory DailyForecast.fromRawValues({
    required String dateString,
    required double tempMax,
    required double tempMin,
    required double precipitationSum,
    required double windSpeedMax,
    required int weatherCode,
  }) {
    return DailyForecast(
      date: DateTime.parse(dateString),
      tempMax: tempMax,
      tempMin: tempMin,
      precipitationSum: precipitationSum,
      windSpeedMax: windSpeedMax,
      weatherCode: weatherCode,
    );
  }
}

/// Top-level model that converts the raw Open-Meteo JSON payload
/// (parallel arrays under "daily") into a list of DailyForecast objects.
class WeatherForecastModel {
  final List<DailyForecast> days;

  WeatherForecastModel({required this.days});

  factory WeatherForecastModel.fromJson(Map<String, dynamic> json) {
    final daily = json['daily'] as Map<String, dynamic>?;

    if (daily == null) {
      return WeatherForecastModel(days: []);
    }

    final List<dynamic> timeList = daily['time'] ?? [];
    final List<dynamic> tempMaxList = daily['temperature_2m_max'] ?? [];
    final List<dynamic> tempMinList = daily['temperature_2m_min'] ?? [];
    final List<dynamic> precipList = daily['precipitation_sum'] ?? [];
    final List<dynamic> windList = daily['windspeed_10m_max'] ?? [];
    final List<dynamic> codeList = daily['weathercode'] ?? [];

    final List<DailyForecast> parsedDays = [];

    for (int i = 0; i < timeList.length; i++) {
      parsedDays.add(
        DailyForecast.fromRawValues(
          dateString: timeList[i] as String,
          tempMax: (tempMaxList.length > i ? tempMaxList[i] : 0).toDouble(),
          tempMin: (tempMinList.length > i ? tempMinList[i] : 0).toDouble(),
          precipitationSum:
              (precipList.length > i ? precipList[i] : 0).toDouble(),
          windSpeedMax: (windList.length > i ? windList[i] : 0).toDouble(),
          weatherCode: (codeList.length > i ? codeList[i] : 0).toInt(),
        ),
      );
    }

    return WeatherForecastModel(days: parsedDays);
  }
}
