import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../widgets/forecast_card_item.dart';
import '../models/flood_forecast_data.dart';
import '../../../home/application/station_provider.dart';
import '../../application/river_prediction_provider.dart';
import '../../application/river_forecast_service.dart';

/// Available prediction models for river forecasting
enum PredictionModel {
  stgaeGat('STGAE-GAT Model'),
  gat('GAT Model');

  const PredictionModel(this.displayName);
  final String displayName;
}

/// Dedicated page for detailed river water level forecasting with multiple time periods
class RiverForecastPage extends StatefulWidget {
  const RiverForecastPage({super.key});

  @override
  State<RiverForecastPage> createState() => _RiverForecastPageState();
}

class _RiverForecastPageState extends State<RiverForecastPage> {
  List<RiverForecast> forecasts = [];
  bool isLoading = true;
  PredictionModel selectedModel = PredictionModel.stgaeGat;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeProvider();
    });
  }

  Future<void> _initializeProvider() async {
    final riverProvider = context.read<RiverPredictionProvider>();

    // Check if provider is already initialized
    if (!riverProvider.hasAnyData && !riverProvider.isInitializing) {
      debugPrint('🚀 Initializing RiverPredictionProvider with preloading...');
      setState(() {
        isLoading = true;
      });

      try {
        await riverProvider.initialize();
        await _updateForecastsFromCache();
      } catch (e) {
        debugPrint('❌ Provider initialization failed: $e');
        setState(() {
          forecasts = FloodForecastData.getDummyForecastData();
          isLoading = false;
        });
      }
    } else {
      // Provider already has data, just update display
      await _updateForecastsFromCache();
    }
  }

  Future<void> _loadForecastData() async {
    final riverProvider = context.read<RiverPredictionProvider>();

    // Determine model type from selection
    final modelType =
        selectedModel == PredictionModel.stgaeGat ? 'full' : 'ablated';
    debugPrint('Switching to model: $modelType (${selectedModel.displayName})');

    // Switch model instantly (uses cached data)
    riverProvider.switchModel(modelType);

    // Update forecasts immediately from cache
    await _updateForecastsFromCache();
  }

  Future<void> _updateForecastsFromCache() async {
    final riverProvider = context.read<RiverPredictionProvider>();
    final stationProvider = context.read<StationProvider>();

    setState(() {
      isLoading = false; // No loading needed - instant from cache
    });

    if (riverProvider.latestPredictions != null) {
      // Get prediction for selected station
      final selectedStationName = stationProvider.selectedStation.name;
      final stationPrediction =
          riverProvider.getStationPrediction(selectedStationName);

      if (stationPrediction != null) {
        // Determine model type from selection
        final modelType =
            selectedModel == PredictionModel.stgaeGat ? 'full' : 'ablated';
        
        // Convert API data to UI format (now async to fetch model info)
        final convertedForecasts = await RiverForecastService.convertToRiverForecasts(
          stationPrediction: stationPrediction,
          selectedStation: selectedStationName,
          modelType: modelType,
          station: stationProvider
              .selectedStation, // Pass local station for correct thresholds
        );
        
        setState(() {
          forecasts = convertedForecasts;
        });
        
        debugPrint(
            'Loaded ${forecasts.length} forecasts for station: $selectedStationName using ${selectedModel.displayName}');
      } else {
        // Fallback to summary if station not found
        forecasts = RiverForecastService.createStationSummaryForecasts(
          riverProvider.latestPredictions!.predictions,
        );
        debugPrint(
            'Station $selectedStationName not found, using summary data');
      }
    } else {
      // Fallback to dummy data if no cache available
      forecasts = FloodForecastData.getDummyForecastData();
      debugPrint('No cached data available, using dummy data');
    }
  }

  /// Force refresh from API (for pull-to-refresh)
  Future<void> _forceRefresh() async {
    final riverProvider = context.read<RiverPredictionProvider>();

    setState(() {
      isLoading = true;
    });

    try {
      await riverProvider.refreshPredictions();
      await _updateForecastsFromCache();
    } catch (e) {
      debugPrint('Error refreshing predictions: $e');
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDarkMode ? const Color(0xFF121212) : Colors.grey[50],
      body: SafeArea(
        child: Column(
          children: [
            // Page title and station selector
            Container(
              margin: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'River Forecast',
                    style: GoogleFonts.poppins(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: isDarkMode ? Colors.white : Colors.black,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildStationSelector(context, isDarkMode),
                  const SizedBox(height: 16),
                  _buildModelSelector(isDarkMode),
                ],
              ),
            ),
            // Forecast cards list
            Expanded(
              child: Consumer<RiverPredictionProvider>(
                builder: (context, riverProvider, child) {
                  if (riverProvider.isInitializing) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const CircularProgressIndicator(
                            color: Color(0xFF2E7D32),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Loading river predictions...',
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              color:
                                  isDarkMode ? Colors.white70 : Colors.black54,
                            ),
                          ),
                          const SizedBox(height: 8),
                          LinearProgressIndicator(
                            value: riverProvider.preloadProgress,
                            backgroundColor: Colors.grey.withOpacity(0.3),
                            valueColor: const AlwaysStoppedAnimation<Color>(
                                Color(0xFF2E7D32)),
                          ),
                        ],
                      ),
                    );
                  }

                  if (isLoading) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: Color(0xFF2E7D32),
                      ),
                    );
                  }

                  return RefreshIndicator(
                    onRefresh: _forceRefresh,
                    child: ListView(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      children: forecasts
                          .map((forecast) =>
                              ForecastCardItem(forecast: forecast))
                          .toList(),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: "river_forecast_info_fab",
        onPressed: () => _showInfoDialog(context),
        backgroundColor: const Color(0xFF2E7D32),
        mini: true,
        child: const Icon(Icons.info_outline, color: Colors.white),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }

  Widget _buildStationSelector(BuildContext context, bool isDarkMode) {
    return Consumer<StationProvider>(
      builder: (context, stationProvider, child) {
        final selectedStation = stationProvider.selectedStation;

        return Column(
          children: [
            // Station dropdown selector - clickable for details
            GestureDetector(
              onTap: () => _showStationDetailsModal(
                  context, selectedStation, isDarkMode),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDarkMode ? const Color(0xFF2A2A2A) : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header row with icon and title
                    Row(
                      children: [
                        Icon(
                          Icons.location_on_outlined,
                          color: const Color(0xFF2E7D32),
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'River Station',
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            color: isDarkMode
                                ? Colors.grey[400]
                                : Colors.grey[600],
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFF2E7D32).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.info_outline,
                                color: const Color(0xFF2E7D32),
                                size: 14,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Tap for details',
                                style: GoogleFonts.poppins(
                                  fontSize: 10,
                                  color: const Color(0xFF2E7D32),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    // Dropdown section
                    GestureDetector(
                      onTap:
                          () {}, // Prevent parent tap when dropdown is tapped
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: isDarkMode
                              ? const Color(0xFF3A3A3A)
                              : Colors.grey[50],
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isDarkMode
                                ? Colors.grey[600]!
                                : Colors.grey[200]!,
                            width: 1,
                          ),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            isExpanded: true,
                            value: selectedStation.name,
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: isDarkMode ? Colors.white : Colors.black,
                            ),
                            dropdownColor: isDarkMode
                                ? const Color(0xFF2A2A2A)
                                : Colors.white,
                            icon: Icon(
                              Icons.keyboard_arrow_down,
                              color: const Color(0xFF2E7D32),
                              size: 20,
                            ),
                            items: stationProvider.stations.map((station) {
                              return DropdownMenuItem<String>(
                                value: station.name,
                                child: Text(
                                  station.name,
                                  style: GoogleFonts.poppins(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              );
                            }).toList(),
                            onChanged: (String? newStationName) {
                              if (newStationName != null) {
                                final newStation = stationProvider.stations
                                    .firstWhere((station) =>
                                        station.name == newStationName);
                                context
                                    .read<StationProvider>()
                                    .selectStation(newStation);
                                // Reload forecast data for the new station
                                _loadForecastData();
                              }
                            },
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Station info preview
                    Row(
                      children: [
                        Icon(
                          Icons.place_outlined,
                          color:
                              isDarkMode ? Colors.grey[500] : Colors.grey[400],
                          size: 14,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            selectedStation.location,
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              color: isDarkMode
                                  ? Colors.grey[400]
                                  : Colors.grey[600],
                              fontWeight: FontWeight.w400,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          Icons.water_outlined,
                          color:
                              isDarkMode ? Colors.grey[500] : Colors.grey[400],
                          size: 14,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Normal: ${selectedStation.baselineWaterLevel.toStringAsFixed(2)}m',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: isDarkMode
                                ? Colors.grey[400]
                                : Colors.grey[600],
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  /// Builds the prediction model selector widget with tab control design
  Widget _buildModelSelector(bool isDarkMode) {
    return Container(
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF2A2A2A) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(
                  Icons.model_training_outlined,
                  color: const Color(0xFF2E7D32),
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  'Prediction Model',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: isDarkMode ? Colors.white : Colors.black,
                  ),
                ),
              ],
            ),
          ),
          // Tab Control
          Container(
            margin: const EdgeInsets.only(left: 16, right: 16, bottom: 16),
            decoration: BoxDecoration(
              color: isDarkMode ? const Color(0xFF3A3A3A) : Colors.grey[100],
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: PredictionModel.values.map((model) {
                final isSelected = selectedModel == model;
                final isFirst = model == PredictionModel.values.first;
                final isLast = model == PredictionModel.values.last;

                return Expanded(
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        selectedModel = model;
                      });
                      // Reload forecast data with new model
                      _loadForecastData();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? const Color(0xFF2E7D32)
                            : Colors.transparent,
                        borderRadius: BorderRadius.only(
                          topLeft:
                              isFirst ? const Radius.circular(8) : Radius.zero,
                          bottomLeft:
                              isFirst ? const Radius.circular(8) : Radius.zero,
                          topRight:
                              isLast ? const Radius.circular(8) : Radius.zero,
                          bottomRight:
                              isLast ? const Radius.circular(8) : Radius.zero,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          model.displayName,
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: isSelected
                                ? Colors.white
                                : (isDarkMode ? Colors.white : Colors.black),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  /// Shows detailed station information in a modal dialog
  void _showStationDetailsModal(
      BuildContext context, station, bool isDarkMode) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: isDarkMode ? const Color(0xFF2A2A2A) : Colors.white,
          title: Row(
            children: [
              Icon(
                Icons.location_on,
                color: const Color(0xFF2E7D32),
                size: 24,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  station.name,
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.bold,
                    color: isDarkMode ? Colors.white : Colors.black,
                  ),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildDetailRow('Location', station.location,
                    Icons.place_outlined, isDarkMode),
                const SizedBox(height: 16),
                _buildDetailRow(
                    'Coordinates',
                    '${station.latitude.toStringAsFixed(6)}, ${station.longitude.toStringAsFixed(6)}',
                    Icons.gps_fixed_outlined,
                    isDarkMode),
                const SizedBox(height: 20),
                // Three-level Alarm System Section
                Text(
                  'Three-level Alarm System',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: isDarkMode ? Colors.white : Colors.black,
                  ),
                ),
                const SizedBox(height: 12),
                _buildAlertLevelCard(
                    'Normal',
                    '< ${station.baselineWaterLevel.toStringAsFixed(2)} m',
                    const Color(0xFF4CAF50),
                    isDarkMode),
                const SizedBox(height: 8),
                _buildAlertLevelCard(
                    'Level 1 - Alert',
                    '${station.alertLevel.toStringAsFixed(2)} m',
                    const Color(0xFFFFC107),
                    isDarkMode),
                const SizedBox(height: 8),
                _buildAlertLevelCard(
                    'Level 2 - Alarm',
                    '${station.alarmLevel.toStringAsFixed(2)} m',
                    const Color(0xFFFF9800),
                    isDarkMode),
                const SizedBox(height: 8),
                _buildAlertLevelCard(
                    'Level 3 - Critical',
                    '${station.criticalLevel.toStringAsFixed(2)} m',
                    const Color(0xFFD32F2F),
                    isDarkMode),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF2E7D32).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: const Color(0xFF2E7D32).withOpacity(0.3),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        color: const Color(0xFF2E7D32),
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'This station provides real-time water level monitoring for flood forecasting.',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: isDarkMode
                                ? Colors.grey[300]
                                : Colors.grey[700],
                            height: 1.3,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                'Close',
                style: GoogleFonts.poppins(
                  color: const Color(0xFF2E7D32),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  /// Builds a detail row for the station modal
  Widget _buildDetailRow(
      String label, String value, IconData icon, bool isDarkMode) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 20,
          color: const Color(0xFF2E7D32),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  color: isDarkMode ? Colors.white : Colors.black,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Builds an alert level card for the station modal
  Widget _buildAlertLevelCard(
      String level, String threshold, Color color, bool isDarkMode) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: color.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              level,
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: isDarkMode ? Colors.white : Colors.black,
              ),
            ),
          ),
          Text(
            threshold,
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  void _showInfoDialog(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    final stationProvider =
        Provider.of<StationProvider>(context, listen: false);
    final selectedStation = stationProvider.selectedStation;

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: isDarkMode ? const Color(0xFF2A2A2A) : Colors.white,
          title: Text(
            'River Forecast Information',
            style: GoogleFonts.poppins(
              fontWeight: FontWeight.bold,
              color: isDarkMode ? Colors.white : Colors.black,
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'About River Forecasting',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: isDarkMode ? Colors.white : Colors.black,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Our river forecasting system predicts water levels for the Marikina River using advanced machine learning algorithms and real-time sensor data.',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    color: isDarkMode ? Colors.grey[300] : Colors.grey[700],
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Alert Levels for ${selectedStation.name}',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: isDarkMode ? Colors.white : Colors.black,
                  ),
                ),
                const SizedBox(height: 8),
                _buildAlertLevelInfo(
                  'Normal',
                  const Color(0xFF4CAF50),
                  '< ${selectedStation.baselineWaterLevel.toStringAsFixed(2)} m',
                  isDarkMode,
                ),
                _buildAlertLevelInfo(
                  'Level 1 - Alert',
                  const Color(0xFFFFC107),
                  '${selectedStation.alertLevel.toStringAsFixed(2)} m',
                  isDarkMode,
                ),
                _buildAlertLevelInfo(
                  'Level 2 - Alarm',
                  const Color(0xFFFF9800),
                  '${selectedStation.alarmLevel.toStringAsFixed(2)} m',
                  isDarkMode,
                ),
                _buildAlertLevelInfo(
                  'Level 3 - Critical',
                  const Color(0xFFD32F2F),
                  '${selectedStation.criticalLevel.toStringAsFixed(2)} m',
                  isDarkMode,
                ),
                const SizedBox(height: 16),
                Text(
                  'How to Use',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: isDarkMode ? Colors.white : Colors.black,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '• Tap any forecast card to see detailed prediction methodology\n• Pull down to refresh the latest data\n• Monitor trends using the mini charts\n• Set up notifications for alert changes',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    color: isDarkMode ? Colors.grey[300] : Colors.grey[700],
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                'Got it',
                style: GoogleFonts.poppins(
                  color: const Color(0xFF2E7D32),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildAlertLevelInfo(
      String level, Color color, String range, bool isDarkMode) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '$level: ',
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: isDarkMode ? Colors.white : Colors.black,
            ),
          ),
          Text(
            range,
            style: GoogleFonts.poppins(
              fontSize: 14,
              color: isDarkMode ? Colors.grey[300] : Colors.grey[700],
            ),
          ),
        ],
      ),
    );
  }
}
