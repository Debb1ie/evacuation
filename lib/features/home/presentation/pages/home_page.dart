import 'package:flutter/material.dart';
// Import the newly created/renamed pages
import 'package:marikina_flood_forecast/features/home/presentation/pages/main_home_page.dart'; 
import '../../../dashboard/presentation/pages/monitoring_dashboard_page.dart';
import '../../../evacuation/presentation/pages/evacuation_page.dart';
import '../../../profile/presentation/pages/profile_page.dart';
import '../../../dashboard/presentation/pages/flood_forecast_page.dart';


class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _pageIndex = 0;
  
  void _onItemTapped(int index) {
    setState(() {
      _pageIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> _pages = [
      MainHomePage(                      // 1st Tab: The page with the green header
        onDashboardTap: () => _onItemTapped(1),    // Navigate to Monitoring Dashboard
        onEvacuationTap: () => _onItemTapped(2),   // Navigate to Evacuation
        onForecastTap: () => _onItemTapped(4),     // Navigate to River Forecast
      ),
      const MonitoringDashboardPage(),   // 2nd Tab: The page with the forecast cards
      const EvacuationPage(),            // 3rd Tab
      const ProfilePage(),               // 4th Tab
      const RiverForecastPage(),         // 5th Tab: River Forecast (accessed via FAB)
    ];
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    
    // Define colors based on theme
    final bottomNavBarColor = isDarkMode ? Colors.green.shade700 : null;
    final activeIconColor = isDarkMode ? Colors.white : Theme.of(context).primaryColor;
    final inactiveIconColor = isDarkMode ? Colors.green.shade200 : Colors.grey;

    return Scaffold(
      body: _pages[_pageIndex],
      
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          // Switch to River Forecast tab (index 4)
          setState(() {
            _pageIndex = 4;
          });
        },
        backgroundColor: Theme.of(context).primaryColor,
        elevation: 2.0,
        child: Icon(Icons.trending_up, color: _pageIndex == 4 ? Colors.white : (isDarkMode ? Colors.green.shade200 : Colors.white54)), // Line graph icon for forecast
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      
      bottomNavigationBar: BottomAppBar(
        shape: const CircularNotchedRectangle(),
        notchMargin: 8.0,
        color: bottomNavBarColor,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: <Widget>[
            // --- Home Icon (Index 0) ---
            IconButton(
              icon: Icon(
                Icons.home, 
                color: _pageIndex == 0 ? activeIconColor : inactiveIconColor
              ),
              onPressed: () => _onItemTapped(0),
            ),
            // --- Grid/Dashboard Icon (Index 1) ---
            IconButton(
              icon: Icon(
                Icons.grid_view_rounded, 
                color: _pageIndex == 1 ? activeIconColor : inactiveIconColor
              ),
              onPressed: () => _onItemTapped(1),
            ),
            const SizedBox(width: 40), // The space for the FAB
            // --- Evacuation Icon (Index 2) ---
            IconButton(
              icon: ImageIcon(
                const AssetImage('assets/icons/ambulance_icon.png'),
                color: _pageIndex == 2 ? activeIconColor : inactiveIconColor,
              ),
              onPressed: () => _onItemTapped(2),
            ),
            // --- Profile Icon (Index 3) ---
            IconButton(
              icon: Icon(
                Icons.person, 
                color: _pageIndex == 3 ? activeIconColor : inactiveIconColor
              ),
              onPressed: () => _onItemTapped(3),
            ),
          ],
        ),
      ),
    );
  }
}