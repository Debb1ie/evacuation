import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import '../../../home/data/datasources/weather_remote_data_source.dart';
import '../../../home/data/models/weather_model.dart';
import '../../../home/data/repositories/weather_repository_impl.dart';
import '../../../home/domain/repositories/weather_repository.dart';

class MainHomePage  extends StatelessWidget {
  const MainHomePage ({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      // use a Stack to allow the header and search bar to overlap
      body: Stack(
        children: [
          // The main scrollable content
          SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _Header(), // The green header
                const SizedBox(height: 60), // Space for the overlapping search bar
                _buildSectionTitle('Location: Marikina River'),
                const SizedBox(height: 16),
                const _ImageCardListView(),
                const SizedBox(height: 24),
                _buildSectionTitle('Data', subtitle: '(See Weather Updates)'),
                const SizedBox(height: 16),
                const _DataIconListView(),
                const SizedBox(height: 100), // Padding at the bottom
              ],
            ),
          ),
          // The search bar positioned on top of the stack
          const _SearchBar(),
        ],
      ),
    );
  }

  // Helper widget for section titles
  Widget _buildSectionTitle(String title, {String? subtitle}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Row(
        children: [
          Text(
            title,
            style: GoogleFonts.poppins(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(width: 8),
            Text(
              subtitle,
              style: GoogleFonts.poppins(
                fontSize: 14,
                color: Colors.green,
                fontWeight: FontWeight.w500,
              ),
            ),
          ]
        ],
      ),
    );
  }
}


// --- WIDGETS FOR THE DASHBOARD PAGE ---

class _DataItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _DataItem({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 100,
      margin: const EdgeInsets.only(right: 12),
      child: Column(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: color.withOpacity(0.2),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: color, size: 30),
          ),
          const SizedBox(height: 8),
          Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
          Text(value, style: const TextStyle(color: Colors.grey, fontSize: 12)),
        ],
      ),
    );
  }
}

// 1. The Green Header
class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return ClipPath(
      clipper: WaveClipper(),
      child: Container(
        height: 220,
        width: double.infinity,
        color: const Color(0xFF66BB6A),
        padding: const EdgeInsets.only(top: 40, left: 16, right: 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Weather and Flood\nLevel Updates',
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
            // Placeholder for weather icon image
            const Icon(Icons.wb_cloudy, color: Colors.white, size: 60),
          ],
        ),
      ),
    );
  }
}

// Custom Clipper for the wave effect
class WaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    var path = Path();
    path.lineTo(0, size.height - 50);
    var firstControlPoint = Offset(size.width / 4, size.height);
    var firstEndPoint = Offset(size.width / 2.25, size.height - 30.0);
    path.quadraticBezierTo(firstControlPoint.dx, firstControlPoint.dy,
        firstEndPoint.dx, firstEndPoint.dy);

    var secondControlPoint =
        Offset(size.width - (size.width / 3.25), size.height - 65);
    var secondEndPoint = Offset(size.width, size.height - 40);
    path.quadraticBezierTo(secondControlPoint.dx, secondControlPoint.dy,
        secondEndPoint.dx, secondEndPoint.dy);

    path.lineTo(size.width, size.height - 40);
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}

// 2. The Search Bar
class _SearchBar extends StatelessWidget {
  const _SearchBar();

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 180,
      left: 16,
      right: 16,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(30),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: const TextField(
          decoration: InputDecoration(
            hintText: 'Search for a Location or River',
            border: InputBorder.none,
            icon: Icon(Icons.search),
          ),
        ),
      ),
    );
  }
}

// 3. Horizontally scrolling image cards
class _ImageCardListView extends StatelessWidget {
  const _ImageCardListView();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 180,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.only(left: 16),
        children: const [
          _LocationImageCard(
            imagePath: 'assets/images/river_view1.png',
            title: 'River Level Insights',
            subtitle: '50 meters high',
          ),
          _LocationImageCard(
            imagePath: 'assets/images/river_view2.png',
            title: 'Windy River View',
            subtitle: '50 meters high',
          ),
        ],
      ),
    );
  }
}

class _LocationImageCard extends StatelessWidget {
  final String imagePath;
  final String title;
  final String subtitle;
  const _LocationImageCard({
    required this.imagePath,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 160,
      margin: const EdgeInsets.only(right: 16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Image.asset(
              imagePath,
              height: 120,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text(subtitle, style: const TextStyle(color: Colors.grey)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// 4. Horizontally scrolling data icons
class _DataIconListView extends StatefulWidget {
  const _DataIconListView();

  @override
  State<_DataIconListView> createState() => _DataIconListViewState();
}

class _DataIconListViewState extends State<_DataIconListView> {
  // hold the repository instance here
  late final WeatherRepository weatherRepository;
  late Future<CurrentWeather> _weatherFuture;

  @override
  void initState() {
    super.initState();
    // Initialize the repository. This is a simple form of dependency injection.
    weatherRepository = WeatherRepositoryImpl(
      remoteDataSource: WeatherRemoteDataSourceImpl(client: http.Client()),
    );
    // Start the API call when the widget is first created
    _weatherFuture = weatherRepository.getCurrentWeather();
  }

  @override
  Widget build(BuildContext context) {
    // FutureBuilder will handle the loading, error, and success states
    return FutureBuilder<CurrentWeather>(
      future: _weatherFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          // While the data is loading, show a spinner.
          return const SizedBox(
            height: 110,
            child: Center(child: CircularProgressIndicator()),
          );
        } else if (snapshot.hasError) {
          // If something went wrong, show an error message.
          return SizedBox(
            height: 110,
            child: Center(child: Text('Error: ${snapshot.error}')),
          );
        } else if (snapshot.hasData) {
          // If the data is loaded successfully, display it.
          final weather = snapshot.data!;
          return SizedBox(
            height: 110,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(left: 16),
              children: [
                _DataItem(
                  icon: Icons.waves,
                  label: 'River Level',
                  value: '${weather.riverLevel} m', // Placeholder
                  color: Colors.blue,
                ),
                _DataItem(
                  icon: Icons.thermostat,
                  label: 'Temperature',
                  value: '${weather.temperature}°C', // REAL DATA
                  color: Colors.orange,
                ),
                _DataItem(
                  icon: Icons.water_drop,
                  label: 'Precipitation',
                  value: '${weather.precipitation} mm', // REAL DATA
                  color: Colors.purple,
                ),
                _DataItem(
                  icon: Icons.opacity,
                  label: 'Humidity',
                  value: '${weather.humidity}%', // REAL DATA
                  color: Colors.teal,
                ),
                _DataItem(
                  icon: Icons.air,
                  label: 'Wind',
                  value: '${weather.windSpeed} km/h', // REAL DATA
                  color: Colors.lightBlue,
                ),
              ],
            ),
          );
        }
        // Default case
        return const SizedBox(height: 110);
      },
    );
  }
}
