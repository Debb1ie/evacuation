import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:marikina_flood_forecast/features/auth/application/auth_service.dart';
import 'package:marikina_flood_forecast/features/profile/domain/user_model.dart';
import 'package:marikina_flood_forecast/features/profile/presentation/pages/contact_support_page.dart';
import 'package:marikina_flood_forecast/features/profile/presentation/pages/change_password_page.dart';
import 'package:marikina_flood_forecast/features/profile/presentation/pages/edit_name_page.dart';

class UpdatePersonalInfoPage extends StatefulWidget {
  const UpdatePersonalInfoPage({super.key});

  @override
  State<UpdatePersonalInfoPage> createState() => _UpdatePersonalInfoPageState();
}

class _UpdatePersonalInfoPageState extends State<UpdatePersonalInfoPage> {
  late UserModel user;

  @override
  void initState() {
    super.initState();
    final authService = context.read<AuthService>();
    final currentUser = authService.currentUser;
    user = UserModel(
      name: currentUser?.userMetadata?['name'] as String?,
      email: currentUser?.email ?? '',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Account Settings'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildInfoTile(
              context,
              'Name',
              (user.name?.isNotEmpty ?? false) ? user.name! : 'Set up your Name',
              () async {
                final newName = await Navigator.push<String>(
                  context,
                  MaterialPageRoute(
                    builder: (context) => EditNamePage(currentName: user.name),
                  ),
                );
                if (newName != null) {
                  setState(() {
                    user = UserModel(name: newName, email: user.email);
                  });
                }
              },
            ),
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
            TextButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => ContactSupportPage(user: user)),
                );
              },
              style: ButtonStyle(
                padding: MaterialStateProperty.all<EdgeInsets>(
                    const EdgeInsets.symmetric(horizontal: 16.0)),
                foregroundColor: MaterialStateProperty.resolveWith<Color>(
                  (Set<MaterialState> states) {
                    if (states.contains(MaterialState.pressed)) {
                      return Colors.green.shade700;
                    }
                    return Colors.green;
                  },
                ),
              ),
              child: const Text('Contact Support'),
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
