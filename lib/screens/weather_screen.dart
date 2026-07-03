import 'dart:math';
import 'package:flutter/material.dart';
import '../models/weather_model.dart';
import '../services/api_service.dart';
import 'package:geolocator/geolocator.dart';

class WeatherScreen extends StatefulWidget {
  const WeatherScreen({super.key});

  @override
  State<WeatherScreen> createState() => _WeatherScreenState();
}

class _WeatherScreenState extends State<WeatherScreen> {
  WeatherModel? _weather;
  bool _loading = true;
  String? _error;
  bool _usingCurrentLocation = false;
  final ScrollController _scrollController = ScrollController();
  double _appBarOpacity = 0.0;
  
  final PageController _pageController = PageController(viewportFraction: 0.85);
  int _currentForecastPage = 0;

  @override
  void initState() {
    super.initState();
    _load();
    _scrollController.addListener(() {
      final offset = _scrollController.offset;
      const double threshold = 120.0;
      final double v = (offset / threshold).clamp(0.0, 1.0);
      if (v != _appBarOpacity) {
        setState(() {
          _appBarOpacity = v;
        });
      }
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _locateAndRefresh({bool isRefresh = false}) async {
    setState(() {
      _loading = true;
      _error = null;
    });

    LocationPermission permission;
    try {
      permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        setState(() {
          _error = 'Please allow location access so we can show weather for your area.';
          _loading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Location permission denied')));
        return;
      }

      final pos = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
      final w = await ApiService.fetchWeather(lat: pos.latitude, lon: pos.longitude);
      if (!mounted) return;
      setState(() {
        _weather = w;
        _usingCurrentLocation = true;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = _friendlyErrorMessage(e);
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_friendlyErrorMessage(e))));
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  Future<void> _load({bool isRefresh = false}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final w = await ApiService.fetchWeather();
      if (!mounted) return;
      setState(() {
        _weather = w;
        _usingCurrentLocation = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = _friendlyErrorMessage(e);
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  String _friendlyErrorMessage(Object? error) {
    const defaultMessage = 'Sorry, we couldn’t load the weather right now. Please try again in a moment.';
    if (error == null) return defaultMessage;

    final message = error
        .toString()
        .replaceFirst(RegExp(r'^Exception:\s*', caseSensitive: false), '')
        .toLowerCase();

    if (message.contains('permission')) {
      return 'We need permission to access your location. Please allow location access and try again.';
    }
    if (message.contains('internet') || message.contains('connection') || message.contains('network') || message.contains('timeout')) {
      return 'Please check your internet connection and try again.';
    }
    if (message.contains('unexpected response') || message.contains('weather data') || message.contains('read the weather')) {
      return 'We could not read the weather data. Please try again later.';
    }
    if (message.contains('unable to load') || message.contains('cannot load') || message.contains('failed to load') || message.contains('sorry, we could not load')) {
      return 'Sorry, we could not load the weather right now. Please try again in a moment.';
    }

    return defaultMessage;
  }

  Future<void> _onRefresh() async {
    if (_usingCurrentLocation) {
      await _locateAndRefresh(isRefresh: true);
    } else {
      await _load(isRefresh: true);
    }
  }

  void _showDayDetailsPopup(BuildContext context, DailyForecast df, int index, double scaleFactor) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16),
        child: _DailyDetailPopupCard(
          dailyForecast: df,
          index: index,
          scaleFactor: scaleFactor,
          onClose: () => Navigator.of(ctx).pop(),
        ),
      ),
    );
  }

  void _showAboutUsPopup(BuildContext context, double scaleFactor) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: _AboutUsDialog(
          scaleFactor: scaleFactor,
          onClose: () => Navigator.of(ctx).pop(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;
    final double scaleFactor = (screenWidth / 375.0).clamp(0.85, 1.15);

    final int forecastCount = _weather?.daily.isNotEmpty == true 
        ? min(_weather!.daily.length, 7) 
        : 7;

    return Scaffold(
      backgroundColor: const Color(0xFF071026),
      appBar: AppBar(
        backgroundColor: Color.fromRGBO(7, 16, 38, _appBarOpacity),
        elevation: 0,
        centerTitle: false,
        title: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => _showAboutUsPopup(context, scaleFactor),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4.0, horizontal: 4.0),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(
                  'assets/logo.png',
                  width: 28 * scaleFactor,
                  height: 28 * scaleFactor,
                  errorBuilder: (_, __, ___) => Icon(Icons.shield, color: Colors.white, size: 26 * scaleFactor),
                ),
                const SizedBox(width: 10),
                Text(
                  'ProtoCall',
                  style: TextStyle(
                    color: Colors.white,
                    letterSpacing: 0.6,
                    fontSize: 20 * scaleFactor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          if (_usingCurrentLocation)
            IconButton(
              tooltip: 'Back to campus grounds',
              onPressed: () async => await _load(),
              icon: Icon(Icons.school, size: 24 * scaleFactor, color: Colors.white),
            ),
          Padding(
            padding: const EdgeInsets.only(right: 12.0),
            child: TextButton.icon(
              style: TextButton.styleFrom(
                foregroundColor: Colors.white,
                backgroundColor: _usingCurrentLocation ? const Color(0x22336644) : const Color(0x22333C55),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              ),
              onPressed: () => _locateAndRefresh(isRefresh: false),
              icon: Icon(
                _usingCurrentLocation ? Icons.my_location : Icons.location_on_outlined,
                size: 16 * scaleFactor,
              ),
              label: Text(
                _usingCurrentLocation ? 'Using Location' : 'Locate Me',
                style: TextStyle(fontSize: 12 * scaleFactor),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: const Color(0xFFFAAB1A),
          backgroundColor: const Color(0xFF112036),
          onRefresh: _onRefresh,
          child: SingleChildScrollView(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_loading)
                  _SkeletonLoadingLayout(scaleFactor: scaleFactor)
                else if (_error != null)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1F2C3F),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFF4D82B1), width: 1.2),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'We’re having trouble loading the weather.',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16 * scaleFactor),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _error!,
                          style: TextStyle(color: Colors.white70, fontSize: 14 * scaleFactor),
                        ),
                        const SizedBox(height: 12),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.white,
                              backgroundColor: const Color(0x33FFFFFF),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                            onPressed: _load,
                            child: const Text('Try again'),
                          ),
                        ),
                      ],
                    ),
                  )
                else ...[
                  _TopCard(
                    weather: _weather, 
                    scaleFactor: scaleFactor, 
                    usingCurrentLocation: _usingCurrentLocation,
                  ),
                  const SizedBox(height: 24),
                  
                  Text("FORECAST", style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold, fontSize: 14 * scaleFactor, letterSpacing: 1.2)),
                  const SizedBox(height: 10),
                  
                  // Slider Area with Navigation Arrows
                  SizedBox(
                    height: 230,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        PageView.builder(
                          controller: _pageController,
                          itemCount: forecastCount,
                          onPageChanged: (int page) {
                            setState(() {
                              _currentForecastPage = page;
                            });
                          },
                          itemBuilder: (context, index) {
                            final bool isActive = _currentForecastPage == index;
                            final df = (_weather?.daily.isNotEmpty == true && index < _weather!.daily.length)
                                ? _weather!.daily[index]
                                : null;

                            return AnimatedScale(
                              scale: isActive ? 1.0 : 0.88,
                              duration: const Duration(milliseconds: 250),
                              curve: Curves.easeOutCubic,
                              child: GestureDetector(
                                onTap: () {
                                  if (df != null) {
                                    _showDayDetailsPopup(context, df, index, scaleFactor);
                                  }
                                },
                                child: _ForecastSliderCard(
                                  weather: _weather, 
                                  index: index, 
                                  scaleFactor: scaleFactor,
                                  isActive: isActive,
                                ),
                              ),
                            );
                          },
                        ),

                        // Left Arrow Button (Hidden on first item)
                        if (_currentForecastPage > 0)
                          Positioned(
                            left: 0,
                            child: _SliderNavButton(
                              icon: Icons.arrow_back_ios_new_rounded,
                              onTap: () {
                                _pageController.previousPage(
                                  duration: const Duration(milliseconds: 300),
                                  curve: Curves.easeInOut,
                                );
                              },
                            ),
                          ),

                        // Right Arrow Button (Hidden on last item)
                        if (_currentForecastPage < forecastCount - 1)
                          Positioned(
                            right: 0,
                            child: _SliderNavButton(
                              icon: Icons.arrow_forward_ios_rounded,
                              onTap: () {
                                _pageController.nextPage(
                                  duration: const Duration(milliseconds: 300),
                                  curve: Curves.easeInOut,
                                );
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      forecastCount,
                      (index) => AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        height: 6,
                        width: _currentForecastPage == index ? 18 : 6,
                        decoration: BoxDecoration(
                          color: _currentForecastPage == index ? const Color(0xFFFAAB1A) : Colors.white24,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  
                  _KeyMetricsGrid(weather: _weather, scaleFactor: scaleFactor),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Last updated: ${_weather != null ? _weather!.updatedAt.toLocal().toString().split('.')[0] : '-'}', 
                          style: TextStyle(color: Colors.white54, fontSize: 10 * scaleFactor),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        'Data source: Open-Meteo API', 
                        style: TextStyle(color: Colors.white54, fontSize: 10 * scaleFactor),
                      ),
                    ],
                  ),
                ]
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ==========================================
// ABOUT US DIALOG
// ==========================================

class _AboutUsDialog extends StatelessWidget {
  final double scaleFactor;
  final VoidCallback onClose;

  const _AboutUsDialog({required this.scaleFactor, required this.onClose});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      constraints: const BoxConstraints(maxHeight: 650),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF162A45), Color(0xFF0F3D4E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(color: Color.fromRGBO(0, 0, 0, 0.6), blurRadius: 20, offset: Offset(0, 10))
        ],
        border: Border.all(color: const Color(0xFFFAAB1A), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.shield, color: const Color(0xFFFAAB1A), size: 24 * scaleFactor),
                  const SizedBox(width: 8),
                  Text(
                    'ABOUT PROTOCALL',
                    style: TextStyle(color: const Color(0xFFFAAB1A), fontWeight: FontWeight.bold, fontSize: 15 * scaleFactor, letterSpacing: 1.1),
                  ),
                ],
              ),
              IconButton(
                onPressed: onClose,
                icon: Icon(Icons.close, color: Colors.white, size: 24 * scaleFactor),
              ),
            ],
          ),
          const Divider(color: Colors.white24, thickness: 1),
          const SizedBox(height: 8),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Title Card
                  _AboutCard(
                    title: 'Protocall: A Data-Driven Mobile Application for Campus Event Logistics and Operational Risk Assessment',
                    content: 'ProtoCall (Protocol + Call/Decision) is a mobile-first decision support application for campus event logistics and operational risk assessment. Built with Flutter, it converts raw weather data from the Open-Meteo API into clear safety recommendations for outdoor campus activities.',
                    scaleFactor: scaleFactor,
                    isMainTitle: true,
                  ),
                  const SizedBox(height: 12),
                  
                  // What it is Card
                  _AboutCard(
                    title: 'What it is',
                    content: 'Protocall is a data-driven tracker that helps student coordinators, campus facility managers, and event support teams decide whether a planned open-air activity is safe to run. Instead of showing only temperatures or rain probabilities, it uses deterministic business rules to label each day as:\n\n'
                        '• Go — conditions are safe for outdoor setup\n'
                        '• Monitor — conditions are marginal and need preparation or backup plans\n'
                        '• No-Go — conditions are unsafe and likely require cancellation or relocation',
                    scaleFactor: scaleFactor,
                  ),
                  const SizedBox(height: 12),

                  // Problem solved Card
                  _AboutCard(
                    title: 'The problem it solves',
                    content: 'In the Philippine campus setting, especially at Batangas State University - The National Engineering University - Lipa Campus, student organizations and event teams frequently use open grounds for outdoor activities. Standard weather apps only show broad forecasts for the city or region, leaving event planners guessing whether conditions are safe for tents, booths, banners, or outdoor equipment.\n\n'
                        'ProtoCall fills this gap by translating local weather into operational risk guidance for campus stakeholders. It applies specific thresholds for wind, rain, and thunderstorm risk so that student organizations, colleges, departments, and volunteer event crews can make a clear decision: whether to go ahead, monitor conditions, or move an event. Because the app also supports live GPS location through the Locate Me feature, it is useful both for campus open areas and for off-campus event sites anywhere the team travels.',
                    scaleFactor: scaleFactor,
                  ),
                  const SizedBox(height: 12),

                  // Target Users Card
                  _AboutCard(
                    title: 'Target users',
                    content: '• Student organizations running open-air programs\n'
                        '• College and department event planners\n'
                        '• Campus logistics and facilities teams\n'
                        '• Volunteer crews managing field setups\n'
                        '• Users organizing off-campus outdoor events who need on-site safety guidance',
                    scaleFactor: scaleFactor,
                  ),
                  const SizedBox(height: 12),

                  // Credits Card
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0x33071026),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFFAAB1A), width: 1),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('DEVELOPED BY', style: TextStyle(color: const Color(0xFFFAAB1A), fontSize: 11 * scaleFactor, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
                        const SizedBox(height: 6),
                        Text('GONZALES, NOE L.\nBSIT-BA 3301\nBatangas State University - TNEU - Lipa Campus.', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13 * scaleFactor, height: 1.4)),
                        const SizedBox(height: 8),
                        Text('All Rights Reserved. 2026.', style: TextStyle(color: Colors.white54, fontSize: 11 * scaleFactor, fontStyle: FontStyle.italic)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AboutCard extends StatelessWidget {
  final String title;
  final String content;
  final double scaleFactor;
  final bool isMainTitle;

  const _AboutCard({
    required this.title,
    required this.content,
    required this.scaleFactor,
    this.isMainTitle = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0x22071026),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0x333C55FF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: isMainTitle ? Colors.white : const Color(0xFFFAAB1A),
              fontWeight: FontWeight.bold,
              fontSize: (isMainTitle ? 14 : 13) * scaleFactor,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            content,
            style: TextStyle(
              color: Colors.white70,
              fontSize: 12.5 * scaleFactor,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

// ==========================================
// NAVIGATION ARROW COMPONENT
// ==========================================

class _SliderNavButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _SliderNavButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xDDFAAB1A),
      shape: const CircleBorder(),
      elevation: 4,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Icon(icon, color: const Color(0xFF071026), size: 18),
        ),
      ),
    );
  }
}

// ==========================================
// POPUP DIALOG IDENTICAL TO SECTION 1 STYLE
// ==========================================

class _DailyDetailPopupCard extends StatelessWidget {
  final DailyForecast dailyForecast;
  final int index;
  final double scaleFactor;
  final VoidCallback onClose;

  const _DailyDetailPopupCard({
    required this.dailyForecast,
    required this.index,
    required this.scaleFactor,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final monthNames = ['', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final weekdayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    
    final date = dailyForecast.date;
    final weekdayLabel = index == 0 ? 'TODAY' : weekdayNames[date.weekday - 1].toUpperCase();
    final dateString = '${monthNames[date.month]} ${date.day}, ${date.year}';
    final tempText = '${((dailyForecast.tempMin + dailyForecast.tempMax) / 2).round()}°C';
    final tempRange = '${dailyForecast.tempMin.round()}°C - ${dailyForecast.tempMax.round()}°C';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF162A45), Color(0xFF0F3D4E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color.fromRGBO(0, 0, 0, 0.5),
            blurRadius: 20,
            offset: Offset(0, 10),
          )
        ],
        border: Border.all(color: const Color(0xFFFAAB1A), width: 1.5),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$weekdayLabel DETAILS', 
                    style: TextStyle(color: const Color(0xFFFAAB1A), fontWeight: FontWeight.bold, fontSize: 13 * scaleFactor, letterSpacing: 1.1),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    dateString, 
                    style: TextStyle(color: Colors.white70, fontSize: 12 * scaleFactor),
                  ),
                ],
              ),
              IconButton(
                onPressed: onClose,
                icon: Icon(Icons.close, color: Colors.white, size: 26 * scaleFactor),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tempText, 
                      style: TextStyle(fontSize: 48 * scaleFactor, fontWeight: FontWeight.w900, color: Colors.white, height: 1.1),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      dailyForecast.conditionDescription, 
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 16 * scaleFactor),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: dailyForecast.statusLabel == 'NO-GO' ? Colors.red : (dailyForecast.statusLabel == 'GO' ? Colors.green : const Color(0xFFFAAB1A)),
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: const [BoxShadow(color: Color.fromRGBO(0, 0, 0, 0.15), blurRadius: 6)],
                ),
                child: Column(
                  children: [
                    Icon(Icons.warning_amber_rounded, color: Colors.white, size: 24 * scaleFactor),
                    const SizedBox(height: 4),
                    Text(
                      dailyForecast.statusLabel, 
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11 * scaleFactor),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(color: Colors.white24, thickness: 1),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _MetricSmall(icon: Icons.thermostat, label: 'Min/Max', value: tempRange, scaleFactor: scaleFactor),
              _MetricSmall(icon: Icons.cloud, label: 'Status', value: dailyForecast.statusLabel, scaleFactor: scaleFactor),
            ],
          ),
        ],
      ),
    );
  }
}

// ==========================================
// FORECAST SLIDER CARD COMPONENT
// ==========================================

class _ForecastSliderCard extends StatelessWidget {
  final WeatherModel? weather;
  final int index;
  final double scaleFactor;
  final bool isActive;

  const _ForecastSliderCard({
    this.weather, 
    required this.index, 
    required this.scaleFactor,
    this.isActive = false,
  });

  @override
  Widget build(BuildContext context) {
    final days = weather?.daily.isNotEmpty == true ? weather!.daily : null;
    final monthNames = ['', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final weekdayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    final DailyForecast? df = (days != null && index < days.length) ? days[index] : null;
    final date = df?.date ?? DateTime.now().add(Duration(days: index));
    final weekdayLabel = index == 0 ? 'TODAY' : weekdayNames[date.weekday - 1].toUpperCase();
    final dateLabel = '${monthNames[date.month]} ${date.day}';

    final status = df != null ? df.statusLabel : (index == 2 ? 'NO-GO' : (index == 3 || index == 4 ? 'GO' : 'MONITOR'));
    final color = status == 'NO-GO' ? Colors.red : (status == 'GO' ? Colors.green : Colors.orange);
    final temps = df != null ? '${df.tempMin.round()}° / ${df.tempMax.round()}°' : '24° / 32°';
    final cond = df != null ? df.conditionDescription : 'Partly Cloudy';

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isActive ? const Color(0xFF162B4C) : const Color(0xFF112036),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isActive ? const Color(0xFFFAAB1A) : const Color(0x333C55FF),
          width: isActive ? 2.0 : 1.0,
        ),
        boxShadow: isActive ? [
          const BoxShadow(color: Color.fromRGBO(0, 0, 0, 0.4), blurRadius: 10, offset: Offset(0, 5))
        ] : [],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(weekdayLabel, style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16 * scaleFactor), overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 2),
                    Text(dateLabel, style: TextStyle(color: Colors.white70, fontSize: 13 * scaleFactor)),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(6)),
                child: Text(
                  status, 
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12 * scaleFactor),
                ),
              ),
            ],
          ),
          Row(
            children: [
              Icon(Icons.cloud, size: 44 * scaleFactor, color: const Color(0xFFFFD54F)),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(temps, style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 20 * scaleFactor)),
                    const SizedBox(height: 2),
                    Text(
                      cond, 
                      style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w500, fontSize: 14 * scaleFactor), 
                      maxLines: 1, 
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Divider(color: Colors.white24, height: 1),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              Icon(Icons.air, size: 18 * scaleFactor, color: Colors.white54),
              Icon(Icons.water_drop, size: 18 * scaleFactor, color: Colors.white54),
              Icon(Icons.thermostat, size: 18 * scaleFactor, color: Colors.white54),
            ],
          )
        ],
      ),
    );
  }
}

// ==========================================
// WEATHER DATA & SKELETON UI COMPONENTS
// ==========================================

class _TopCard extends StatelessWidget {
  final WeatherModel? weather;
  final double scaleFactor;
  final bool usingCurrentLocation;

  const _TopCard({
    this.weather, 
    required this.scaleFactor,
    required this.usingCurrentLocation,
  });

  @override
  Widget build(BuildContext context) {
    final w = weather;
    final DailyForecast? today = (w != null && w.daily.isNotEmpty) ? w.daily.first : null;

    String tempText = today != null
      ? '${today.tempMin.round()}° / ${today.tempMax.round()}°'
      : (w != null ? '${w.temperature.round()}°C' : '—');

    String feels = w != null ? 'Feels like ${w.feelsLike.round()}°C' : '';
    String condition = today != null ? today.conditionDescription : (w?.condition ?? '—');
    String wind = today != null ? '${today.windSpeedMax.round()} km/h' : (w != null ? '${w.windMax.round()} km/h' : '—');
    String rain = today != null ? '${today.precipitationSum}' : (w != null ? '${w.rain24h}' : '—');
    String tempRange = today != null
      ? '${today.tempMin.round()}°C - ${today.tempMax.round()}°C'
      : (w != null ? '${w.tempMin.round()}°C - ${w.tempMax.round()}°C' : '—');

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF162A45), Color(0xFF0F3D4E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color.fromRGBO(0, 0, 0, 0.3),
            blurRadius: 15,
            offset: Offset(0, 8),
          )
        ],
        border: Border.all(color: const Color(0x554AA3BA), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'TODAY\'S SUMMARY', 
                    style: TextStyle(color: const Color(0xFFFAAB1A), fontWeight: FontWeight.bold, fontSize: 13 * scaleFactor, letterSpacing: 1.1),
                  ),
                  const SizedBox(height: 6),
                  Builder(builder: (_) {
                    final dt = w?.updatedAt.toLocal();
                    if (dt == null) return const SizedBox();
                    final monthNames = [
                      '', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
                    ];
                    return Text(
                      '${monthNames[dt.month]} ${dt.day}, ${dt.year} | ${dt.hour % 12 == 0 ? 12 : dt.hour % 12}:${dt.minute.toString().padLeft(2, '0')} ${dt.hour >= 12 ? 'PM' : 'AM'}', 
                      style: TextStyle(color: Colors.white70, fontSize: 12 * scaleFactor),
                    );
                  })
                ],
              ),
              Icon(Icons.wb_sunny, size: 48 * scaleFactor, color: const Color(0xFFFFD54F)),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tempText, 
                      style: TextStyle(fontSize: 48 * scaleFactor, fontWeight: FontWeight.w900, color: Colors.white, height: 1.1),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      condition, 
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 16 * scaleFactor),
                    ),
                    if (feels.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        feels, 
                        style: TextStyle(color: Colors.white60, fontSize: 12 * scaleFactor),
                      ),
                    ]
                  ],
                ),
              ),
              Builder(builder: (_) {
                final statusLabel = today != null ? today.statusLabel : (weather != null && weather!.daily.isNotEmpty ? weather!.daily.first.statusLabel : '-');
                final statusColor = statusLabel == 'NO-GO'
                    ? Colors.red
                    : (statusLabel == 'GO' ? Colors.green : const Color(0xFFFAAB1A));
                final statusIcon = statusLabel == 'NO-GO'
                    ? Icons.block
                    : (statusLabel == 'GO' ? Icons.check : Icons.warning_amber_rounded);

                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: statusColor,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: const [BoxShadow(color: Color.fromRGBO(0, 0, 0, 0.15), blurRadius: 6)],
                  ),
                  child: Column(
                    children: [
                      Icon(statusIcon, color: Colors.white, size: 24 * scaleFactor),
                      const SizedBox(height: 4),
                      Text(
                        statusLabel,
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11 * scaleFactor),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(color: Colors.white24, thickness: 1),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _MetricSmall(icon: Icons.air, label: 'Wind', value: wind, scaleFactor: scaleFactor),
              _MetricSmall(icon: Icons.cloud, label: 'Rain', value: rain, scaleFactor: scaleFactor),
              _MetricSmall(icon: Icons.thermostat, label: 'Range', value: tempRange, scaleFactor: scaleFactor),
            ],
          ),
          const SizedBox(height: 16),
          // Location Badge placed at the lowest part of the card right above the forecast slider
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0x33071026),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0x33FAAB1A)),
            ),
            child: Row(
              children: [
                Icon(
                  usingCurrentLocation ? Icons.my_location : Icons.location_on,
                  color: const Color(0xFFFAAB1A),
                  size: 16 * scaleFactor,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    usingCurrentLocation 
                        ? 'Outside Campus (Live GPS)' 
                        : 'Batangas State University - TNEU - Lipa Campus',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11.5 * scaleFactor,
                      fontWeight: FontWeight.w600,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricSmall extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final double scaleFactor;

  const _MetricSmall({required this.icon, required this.label, required this.value, required this.scaleFactor});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14 * scaleFactor, color: Colors.white60),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  label, 
                  style: TextStyle(color: Colors.white60, fontSize: 11 * scaleFactor), 
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value, 
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12 * scaleFactor),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _KeyMetricsGrid extends StatelessWidget {
  final WeatherModel? weather;
  final double scaleFactor;

  const _KeyMetricsGrid({this.weather, required this.scaleFactor});

  @override
  Widget build(BuildContext context) {
    final w = weather;
    final metrics = [
      _MetricTile(icon: Icons.air, title: 'Wind (Max)', value: w != null ? '${w.windMax.round()} km/h' : '—', subtitle: 'Moderate', scaleFactor: scaleFactor),
      _MetricTile(icon: Icons.water_drop, title: 'Rain (24h)', value: w != null ? '${w.rain24h} mm' : '—', subtitle: 'Low', scaleFactor: scaleFactor),
      _MetricTile(icon: Icons.opacity, title: 'Humidity', value: w != null ? '${w.humidity}%' : '—', subtitle: 'Moderate', scaleFactor: scaleFactor),
      _MetricTile(icon: Icons.wb_sunny, title: 'UV Index', value: w != null ? '${w.uvIndex.round()}' : '—', subtitle: 'High', scaleFactor: scaleFactor),
      _MetricTile(icon: Icons.speed, title: 'Pressure', value: w != null ? '${w.pressure.round()} hPa' : '—', subtitle: 'Stable', scaleFactor: scaleFactor),
      _MetricTile(icon: Icons.remove_red_eye, title: 'Visibility', value: w != null ? '${w.visibility.round()} km' : '—', subtitle: 'Excellent', scaleFactor: scaleFactor),
      _MetricTile(icon: Icons.park, title: 'Dew Point', value: w != null ? '${w.dewPoint.round()}°C' : '—', subtitle: 'Comfortable', scaleFactor: scaleFactor),
      _MetricTile(icon: Icons.cloud, title: 'Weather Code', value: w != null ? '${w.weatherCode}' : '—', subtitle: w?.condition ?? '', scaleFactor: scaleFactor),
    ];

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 1.35,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      children: metrics,
    );
  }
}

class _MetricTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final String subtitle;
  final double scaleFactor;

  const _MetricTile({
    required this.icon, 
    required this.title, 
    required this.value, 
    required this.subtitle,
    required this.scaleFactor
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0x1120363A),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0x22333C55)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  title, 
                  style: TextStyle(color: Colors.white54, fontSize: 11 * scaleFactor, fontWeight: FontWeight.w500),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Icon(icon, color: Colors.white38, size: 18 * scaleFactor),
            ],
          ),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  value, 
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16 * scaleFactor),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle, 
                  style: TextStyle(color: _subtitleColor(subtitle), fontSize: 11 * scaleFactor, fontWeight: FontWeight.w600),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          )
        ],
      ),
    );
  }

  Color _subtitleColor(String subtitle) {
    final s = subtitle.toLowerCase();
    if (s.contains('high')) return Colors.redAccent;
    if (s.contains('low')) return Colors.lightBlueAccent;
    if (s.contains('moderate')) return Colors.amber;
    if (s.contains('stable') || s.contains('excellent') || s.contains('comfortable') || s.contains('good')) return Colors.green;
    return Colors.amber;
  }
}

class _SkeletonLoadingLayout extends StatelessWidget {
  final double scaleFactor;
  const _SkeletonLoadingLayout({required this.scaleFactor});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 260 * scaleFactor,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color.fromRGBO(17, 32, 54, 0.5),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0x22333C55)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _ShimmerBox(width: 120 * scaleFactor, height: 16 * scaleFactor),
                  _ShimmerBox(width: 48 * scaleFactor, height: 48 * scaleFactor, borderRadius: 24),
                ],
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _ShimmerBox(width: 140 * scaleFactor, height: 50 * scaleFactor),
                  _ShimmerBox(width: 80 * scaleFactor, height: 40 * scaleFactor, borderRadius: 10),
                ],
              ),
              const Divider(color: Colors.white10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _ShimmerBox(width: 80 * scaleFactor, height: 24 * scaleFactor),
                  _ShimmerBox(width: 80 * scaleFactor, height: 24 * scaleFactor),
                  _ShimmerBox(width: 80 * scaleFactor, height: 24 * scaleFactor),
                ],
              ),
              _ShimmerBox(width: double.infinity, height: 32 * scaleFactor, borderRadius: 8),
            ],
          ),
        ),
        const SizedBox(height: 24),
        _ShimmerBox(width: 100 * scaleFactor, height: 16 * scaleFactor),
        const SizedBox(height: 10),
        Container(
          height: 210,
          decoration: BoxDecoration(
            color: const Color.fromRGBO(17, 32, 54, 0.5),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0x22333C55)),
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _ShimmerBox(width: 80 * scaleFactor, height: 20 * scaleFactor),
                  _ShimmerBox(width: 60 * scaleFactor, height: 24 * scaleFactor, borderRadius: 6),
                ],
              ),
              Row(
                children: [
                  _ShimmerBox(width: 40 * scaleFactor, height: 40 * scaleFactor, borderRadius: 20),
                  const SizedBox(width: 14),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _ShimmerBox(width: 100 * scaleFactor, height: 18 * scaleFactor),
                      const SizedBox(height: 6),
                      _ShimmerBox(width: 70 * scaleFactor, height: 14 * scaleFactor),
                    ],
                  )
                ],
              ),
              _ShimmerBox(width: double.infinity, height: 16 * scaleFactor),
            ],
          ),
        ),
        const SizedBox(height: 34),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 1.35,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          children: List.generate(6, (index) {
            return Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color.fromRGBO(17, 32, 54, 0.5),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0x22333C55)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _ShimmerBox(width: 60 * scaleFactor, height: 12 * scaleFactor),
                      _ShimmerBox(width: 18 * scaleFactor, height: 18 * scaleFactor, borderRadius: 9),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _ShimmerBox(width: 80 * scaleFactor, height: 18 * scaleFactor),
                      const SizedBox(height: 6),
                      _ShimmerBox(width: 50 * scaleFactor, height: 12 * scaleFactor),
                    ],
                  )
                ],
              ),
            );
          }),
        ),
      ],
    );
  }
}

class _ShimmerBox extends StatefulWidget {
  final double width;
  final double height;
  final double borderRadius;

  const _ShimmerBox({
    required this.width,
    required this.height,
    this.borderRadius = 6,
  });

  @override
  State<_ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<_ShimmerBox> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Color?> _colorAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);

    _colorAnimation = ColorTween(
      begin: const Color(0x22333C55),
      end: const Color(0x444A5C80),
    ).animate(_controller);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _colorAnimation,
      builder: (context, child) {
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: _colorAnimation.value,
            borderRadius: BorderRadius.circular(widget.borderRadius),
          ),
        );
      },
    );
  }
}