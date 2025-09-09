import 'package:flutter/material.dart';
import '../../../dashboard/presentation/pages/dashboard_page.dart';
import '../../../evacuation/presentation/pages/evacuation_page.dart';
import '../../../profile/presentation/pages/profile_page.dart';


class MonitoringDashboardPage extends StatelessWidget {
  const MonitoringDashboardPage({super.key});
  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: Text("Monitoring Dashboard Page")));
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  // manage the page index here
  int _pageIndex = 0;

  // The list of pages that the bottom bar will navigate to.
  // The search button is the FAB, so it's not in this list.
  final List<Widget> _pages = [
    const DashboardPage(),
    const MonitoringDashboardPage(),
    const EvacuationPage(),
    const ProfilePage(),
  ];
  
  void _onItemTapped(int index) {
    setState(() {
      _pageIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // The body will display the page corresponding to the selected index
      body: _pages[_pageIndex],
      
      // The Floating Action Button in the center
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          // TODO: Implement search functionality
        },
        backgroundColor: Theme.of(context).primaryColor,
        child: const Icon(Icons.search, color: Colors.white),
        elevation: 2.0,
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      
      bottomNavigationBar: BottomAppBar(
        shape: const CircularNotchedRectangle(),
        notchMargin: 8.0,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: <Widget>[
            IconButton(
              icon: Icon(Icons.home, color: _pageIndex == 0 ? Theme.of(context).primaryColor : Colors.grey),
              onPressed: () => _onItemTapped(0),
            ),
            IconButton(
              icon: Icon(Icons.grid_view_rounded, color: _pageIndex == 1 ? Theme.of(context).primaryColor : Colors.grey),
              onPressed: () => _onItemTapped(1),
            ),
            const SizedBox(width: 40), // The space for the FAB
            IconButton(
              // Using an ambulance icon for evacuation
              icon: Icon(Icons.emergency_outlined, color: _pageIndex == 2 ? Theme.of(context).primaryColor : Colors.grey),
              onPressed: () => _onItemTapped(2),
            ),
            IconButton(
              icon: Icon(Icons.person, color: _pageIndex == 3 ? Theme.of(context).primaryColor : Colors.grey),
              onPressed: () => _onItemTapped(3),
            ),
          ],
        ),
      ),
    );
  }
}