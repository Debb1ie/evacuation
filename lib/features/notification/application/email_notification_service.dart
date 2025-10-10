import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server.dart';
import 'package:marikina_flood_forecast/features/notification/domain/notification_model.dart';
import 'package:marikina_flood_forecast/features/notification/domain/station_model.dart';
import 'package:marikina_flood_forecast/services/water_api_client.dart';
import 'package:marikina_flood_forecast/services/river_prediction_api_client.dart';

class EmailNotificationService {
  static const Map<String, String> _stationIdToObscd = {
    'nangka': '11103202',
    'san_mateo': '11103201',
    'montalban': '11102202',
    'tumana_bridge': '11103203',
    'sto_nino': '11104201',
  };

  final RiverPredictionApiClient _riverPredictionApiClient;

  EmailNotificationService({RiverPredictionApiClient? riverPredictionApiClient})
      : _riverPredictionApiClient = riverPredictionApiClient ?? RiverPredictionApiClient();

  Future<EmailSendResult> sendTestEmail({
    required StationModel station,
    required String recipientEmail,
  }) async {
    final smtpHost = dotenv.env['SMTP_HOST'];
    final smtpPortRaw = dotenv.env['SMTP_PORT'];
    final smtpUsername = dotenv.env['SMTP_USERNAME'];
    final smtpPassword = dotenv.env['SMTP_PASSWORD'];

    if ([smtpHost, smtpPortRaw, smtpUsername, smtpPassword]
        .any((element) => element == null || element.isEmpty)) {
      throw EmailConfigurationException(
        'Missing SMTP configuration. Please ensure SMTP_HOST, SMTP_PORT, SMTP_USERNAME, and SMTP_PASSWORD are set.',
      );
    }

    final port = int.tryParse(smtpPortRaw!);
    if (port == null) {
      throw EmailConfigurationException('Invalid SMTP_PORT value: $smtpPortRaw');
    }

    final obscd = _stationIdToObscd[station.id];
    if (obscd == null) {
      throw EmailConfigurationException('No PAGASA obscd mapping found for station ${station.name}.');
    }

    final measurementTimestamp = DateTime.now();
    final double? waterLevel = await _fetchLatestWaterLevel(obscd);
    final stationStatus = station.getStatus(waterLevel);

    final forecastResult = await _fetchOneHourForecast(station.name);

    final message = Message()
      ..from = Address(smtpUsername!, 'HydroCast Notifications')
      ..recipients.add(recipientEmail)
      ..subject = 'HydroCast Water Level Update – ${station.name}'
      ..html = _buildEmailHtml(
        station: station,
        waterLevel: waterLevel,
        status: stationStatus,
        timestamp: measurementTimestamp,
        forecast: forecastResult,
      );

    final smtpServer = SmtpServer(
      smtpHost!,
      port: port,
      username: smtpUsername,
      password: smtpPassword,
      ignoreBadCertificate: false,
      allowInsecure: false,
      ssl: false,
    );

    try {
      await send(message, smtpServer);
      return EmailSendResult(
        station: station,
        waterLevel: waterLevel,
        status: stationStatus,
        timestamp: measurementTimestamp,
        forecast: forecastResult,
      );
    } on MailerException catch (e) {
      throw EmailSendException('Failed to send email: ${e.message}', e);
    } catch (e) {
      throw EmailSendException('Unexpected error while sending email: $e', e);
    }
  }

  Future<double?> _fetchLatestWaterLevel(String obscd) async {
    final client = WaterApiClient();
    try {
      final list = await client.fetchRecent(obscd, 1);
      if (list.isEmpty) return null;
      final raw = list.last['wl']?.toString() ?? '';
      final cleaned = raw.replaceAll(RegExp(r'[^0-9.\-+]'), '');
      double? level = double.tryParse(cleaned);
      if (level == null || level.isNaN || level.isInfinite) {
        return null;
      }
      if (level < 0) {
        level = 0;
      }
      return level;
    } catch (_) {
      return null;
    } finally {
      client.close();
    }
  }

  Future<ForecastSnapshot?> _fetchOneHourForecast(String stationName) async {
    try {
      final prediction = await _riverPredictionApiClient.getStationPrediction(stationName);
      if (prediction == null) return null;
      final value = prediction.getPrediction('1h');
      if (value == null) return null;
      final thresholds = _extractThresholds(prediction.alertLevels);
      final insight = _buildForecastInsight(value, thresholds);
      return ForecastSnapshot(
        forecastValue: value,
        thresholds: thresholds,
        insight: insight,
      );
    } catch (e) {
      debugPrint('Email forecast fetch error: $e');
      return null;
    }
  }

  AlertThresholds _extractThresholds(Map<String, double> alertLevels) {
    return AlertThresholds(
      alert: alertLevels['alert'],
      alarm: alertLevels['alarm'],
      critical: alertLevels['critical'],
    );
  }

  String _buildForecastInsight(double forecastValue, AlertThresholds thresholds) {
    final alert = thresholds.alert;
    final alarm = thresholds.alarm;
    final critical = thresholds.critical;

    if (critical != null && forecastValue >= critical) {
      return 'Forecast exceeds critical threshold. Immediate evacuation preparations recommended.';
    }
    if (alarm != null && forecastValue >= alarm) {
      return 'Forecast reaches alarm threshold. High risk of severe flooding—monitor closely.';
    }
    if (alert != null && forecastValue >= alert) {
      return 'Forecast meets the alert threshold. Expect elevated water levels and prepare accordingly.';
    }

    if (alert != null) {
      final gap = alert - forecastValue;
      if (gap <= 0.3) {
        return 'Forecast remains below alert threshold but is within ${gap.toStringAsFixed(2)} m—stay vigilant.';
      }
      if (gap <= 0.6) {
        return 'Forecast is ${gap.toStringAsFixed(2)} m below alert threshold. Continue monitoring conditions.';
      }
      return 'Forecast is safely below alert threshold. No immediate risk expected in the next hour.';
    }

    return 'Forecast remains below known thresholds for the next hour.';
  }

  String _buildEmailHtml({
    required StationModel station,
    required double? waterLevel,
    required StationStatus status,
    required DateTime timestamp,
    ForecastSnapshot? forecast,
  }) {
    final levelDisplay = waterLevel != null
        ? '${waterLevel.toStringAsFixed(2)} m'
        : 'Not Available';
    final timestampDisplay = _formatTimestamp(timestamp);

    final forecastSection = forecast != null
        ? '''
      <div class="metric" style="background: #ecfdf5;">
        <div class="metric-title" style="color:#047857;">Next Hour Forecast</div>
        <div class="metric-value" style="color:#047857;">${forecast.forecastValue.toStringAsFixed(2)} m</div>
        <p style="margin-top:12px; margin-bottom:0; color:#065f46; line-height:1.5;">${forecast.insight}</p>
      </div>
'''
        : '''
      <div class="metric" style="background:#fef3c7;">
        <div class="metric-title" style="color:#92400e;">Next Hour Forecast</div>
        <p style="margin:0; color:#92400e; line-height:1.5;">Unable to retrieve forecast data at this time. Please check again later.</p>
      </div>
''';

    return '''
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <title>HydroCast Water Level Update</title>
  <style>
    body { font-family: Arial, sans-serif; background: #f5f7fa; color: #1f2933; margin: 0; padding: 0; }
    .container { max-width: 520px; margin: 24px auto; background: white; border-radius: 12px; box-shadow: 0 10px 30px rgba(15, 23, 42, 0.08); overflow: hidden; }
    .header { background: linear-gradient(120deg, #1d4ed8, #2563eb); color: white; padding: 24px; }
    .header h1 { margin: 0; font-size: 24px; }
    .content { padding: 24px; }
    .metric { border-radius: 10px; padding: 16px; margin-bottom: 16px; }
    .metric-title { font-size: 14px; letter-spacing: 0.04em; text-transform: uppercase; margin-bottom: 8px; }
    .metric-value { font-size: 28px; font-weight: 700; }
    .status { padding: 16px; border-radius: 10px; background: #eff6ff; }
    .footer { font-size: 12px; color: #64748b; padding: 16px 24px 24px; }
  </style>
</head>
<body>
  <div class="container">
    <div class="header">
      <h1>HydroCast Water Level Update</h1>
      <p style="margin-top: 8px;">Station: ${station.name}</p>
      <p style="margin: 4px 0 0 0; font-size: 14px; opacity: 0.85;">${timestampDisplay}</p>
    </div>
    <div class="content">
      <div class="metric" style="background:#eef2ff;">
        <div class="metric-title" style="color:#4f46e5;">Current Water Level</div>
        <div class="metric-value" style="color:#1f2937;">${levelDisplay}</div>
      </div>
      $forecastSection
      <div class="status">
        <p style="margin: 0; font-weight: 600;">Status: ${status.displayName}</p>
        <p style="margin-top: 8px;">Location: ${station.location}</p>
      </div>
    </div>
    <div class="footer">
      This is a test email from HydroCast. Please verify the layout and metrics above.
    </div>
  </div>
</body>
</html>
''';
  }

  String _formatTimestamp(DateTime dt) {
    String two(int value) => value.toString().padLeft(2, '0');
    return '${dt.year}-${two(dt.month)}-${two(dt.day)} ${two(dt.hour)}:${two(dt.minute)}';
  }
}

class EmailSendResult {
  const EmailSendResult({
    required this.station,
    required this.waterLevel,
    required this.status,
    required this.timestamp,
    this.forecast,
  });

  final StationModel station;
  final double? waterLevel;
  final StationStatus status;
  final DateTime timestamp;
  final ForecastSnapshot? forecast;
}

class EmailNotificationException implements Exception {
  EmailNotificationException(this.message, [this.cause]);

  final String message;
  final Object? cause;

  @override
  String toString() {
    if (cause != null) {
      return 'EmailNotificationException: $message (cause: $cause)';
    }
    return 'EmailNotificationException: $message';
  }
}

class EmailConfigurationException extends EmailNotificationException {
  EmailConfigurationException(String message, [Object? cause])
      : super(message, cause);
}

class EmailSendException extends EmailNotificationException {
  EmailSendException(String message, [Object? cause]) : super(message, cause);
}

class ForecastSnapshot {
  const ForecastSnapshot({
    required this.forecastValue,
    required this.thresholds,
    required this.insight,
  });

  final double forecastValue;
  final AlertThresholds thresholds;
  final String insight;
}

class AlertThresholds {
  const AlertThresholds({
    this.alert,
    this.alarm,
    this.critical,
  });

  final double? alert;
  final double? alarm;
  final double? critical;
}
