import 'package:url_launcher/url_launcher.dart';
import 'package:logger/logger.dart';

class MapsDirectionsLauncher {
  static final Logger _logger = Logger();

  static Future<void> open({
    required double originLat,
    required double originLon,
    required double destLat,
    required double destLon,
  }) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1'
      '&origin=$originLat,$originLon'
      '&destination=$destLat,$destLon'
      '&travelmode=driving',
    );
    try {
      final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched) {
        throw Exception('Failed to launch Google Maps directions');
      }
    } catch (e) {
      _logger.e('Launch error: $e');
      rethrow;
    }
  }
}