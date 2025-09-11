import 'package:flutter/material.dart';
import 'package:marikina_flood_forecast/features/profile/domain/user_model.dart';
import 'package:marikina_flood_forecast/features/profile/presentation/pages/contact_support_page.dart';
import 'package:marikina_flood_forecast/features/profile/presentation/pages/change_password_page.dart';

class UpdatePersonalInfoPage extends StatelessWidget {
  const UpdatePersonalInfoPage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = UserModel(name: 'Jasper Mariano', email: 'jaspermariano@gmail.com');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Account Settings'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            _buildInfoTile(context, 'Name', user.name, () {}),
            const Divider(),
            _buildInfoTile(context, 'Email', user.email, () {}),
            const Divider(),
            _buildInfoTile(context, 'Password', '********', () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ChangePasswordPage()),
              );
            }),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: Text(
                'Changing your password log out to anywhere this account is logged in.',
                style: TextStyle(color: Colors.grey, fontSize: 12),
              ),
            ),
            const Spacer(),
            TextButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => ContactSupportPage(user: user)),
                );
              },
              child: const Text(
                'Contact Support',
                style: TextStyle(color: Colors.green),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoTile(
      BuildContext context, String title, String subtitle, VoidCallback onTap) {
    return ListTile(
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
      onTap: onTap,
    );
  }
}
