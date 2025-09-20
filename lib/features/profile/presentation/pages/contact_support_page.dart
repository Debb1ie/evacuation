import 'dart:async';
import 'package:flutter/material.dart';
import 'package:marikina_flood_forecast/features/profile/domain/user_model.dart';
import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ContactSupportPage extends StatefulWidget {
  final UserModel user;
  const ContactSupportPage({super.key, required this.user});

  @override
  State<ContactSupportPage> createState() => _ContactSupportPageState();
}

class _ContactSupportPageState extends State<ContactSupportPage> {
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  final _phoneController = TextEditingController();
  final _descriptionController = TextEditingController();

  String? _descriptionError;
  String? _profileImageUrl;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.user.name ?? '');
    _emailController = TextEditingController(text: widget.user.email);
    _loadProfileImage();
  }

  Future<void> _loadProfileImage() async {
    try {
      final currentUser = Supabase.instance.client.auth.currentUser;
      if (currentUser != null && currentUser.appMetadata['provider'] == 'google') {
        // Get profile image from user metadata or identities
        final profileImage = currentUser.userMetadata?['avatar_url'] ??
                           currentUser.userMetadata?['picture'] ??
                           _getGoogleProfileImageFromIdentities(currentUser);
        setState(() {
          _profileImageUrl = profileImage;
        });
      }
    } catch (e) {
      print('Error loading profile image: $e');
    }
  }

  String? _getGoogleProfileImageFromIdentities(User user) {
    try {
      if (user.identities != null && user.identities!.isNotEmpty) {
        final googleIdentity = user.identities!.firstWhere(
          (identity) => identity.provider == 'google',
          orElse: () => user.identities!.first,
        );
        return googleIdentity.identityData?['avatar_url'] as String?;
      }
    } catch (e) {
      print('Error getting Google profile image from identities: $e');
    }
    return null;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submitForm() async {
    if (_descriptionController.text.trim().isEmpty) {
      setState(() => _descriptionError = 'Please enter a description before submitting.');
      return;
    }
    setState(() => _descriptionError = null);

    final ok = await _sendEmail();
    if (!mounted) return;

    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Your support request has been submitted.'), backgroundColor: Colors.green),
      );
      await Future.delayed(const Duration(seconds: 2));
      if (mounted) Navigator.pop(context);
    }
  }

  Future<bool> _sendEmail() async {
    if (!dotenv.isInitialized) {
      _showError('Email credentials are not configured (dotenv not loaded).');
      return false;
    }

    // Use non-nullable getters with fallbacks to avoid String? warnings
    final host = dotenv.get('SMTP_HOST', fallback: '');
    final portStr = dotenv.get('SMTP_PORT', fallback: '');
    final username = dotenv.get('SMTP_USERNAME', fallback: '');
    final password = dotenv.get('SMTP_PASSWORD', fallback: '');

    if (host.isEmpty || portStr.isEmpty || username.isEmpty || password.isEmpty) {
      _showError('Email credentials are not configured.');
      return false;
    }

    final port = int.tryParse(portStr);
    if (port == null) {
      _showError('Invalid SMTP port.');
      return false;
    }

    // Gmail over STARTTLS (587)
    final smtpServer = SmtpServer(
      host,
      port: port,
      username: username,
      password: password,
      ssl: false, // STARTTLS
      ignoreBadCertificate: false,
    );

    final userName = _nameController.text.trim();
    final userEmail = _emailController.text.trim();
    final phone = _phoneController.text.trim();
    final desc = _descriptionController.text.trim();

    final message = Message()
      ..from = const Address('marikina.floodwatch@gmail.com', 'FloodWatch Support')
      ..recipients.add('marikina.floodwatch@gmail.com')
      ..subject = 'Support Request from ${userName.isEmpty ? "User" : userName}'
      ..text = '''
Name: ${userName.isEmpty ? '(not provided)' : userName}
Email: ${userEmail.isEmpty ? '(not provided)' : userEmail}
Phone: ${phone.isEmpty ? '(not provided)' : phone}
Description: $desc
'''
      ..html = _buildEmailHtml(
        name: userName,
        email: userEmail,
        phone: phone,
        desc: desc,
      );

    // Set Reply-To via headers (Message has no replyTo setter in your version)
    if (userEmail.isNotEmpty) {
      // headers is non-nullable in recent versions; assign directly
      message.headers['Reply-To'] =
          userName.isNotEmpty ? Address(userEmail, userName) : userEmail;
    }

    try {
      final report = await send(message, smtpServer);
      debugPrint('Email sent: $report');
      return true;
    } on SmtpClientAuthenticationException catch (e) {
      debugPrint('SMTP auth failed: ${e.message}');
      _showError('SMTP authentication failed. Use a Gmail App Password.');
      return false;
    } on MailerException catch (e) {
      debugPrint('Mailer error: $e');
      _showError('Could not send email. Please try again.');
      return false;
    } catch (e) {
      debugPrint('Email send error: $e');
      _showError('Failed to send email.');
      return false;
    }
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.red),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Contact Support')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 20),
            Center(
              child: CircleAvatar(
                radius: 50,
                backgroundColor: const Color(0xFFD4F4D6),
                backgroundImage: _profileImageUrl != null ? NetworkImage(_profileImageUrl!) : null,
                child: _profileImageUrl == null
                  ? const Icon(Icons.person, size: 60, color: Color(0xFF63C564))
                  : null,
              ),
            ),
            const SizedBox(height: 40),
            _buildTextField(controller: _nameController, label: 'Your Name (optional)'),
            const SizedBox(height: 16),
            _buildTextField(
              controller: _emailController,
              label: 'E-mail',
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 16),
            _buildTextField(
              controller: _phoneController,
              label: 'Phone Number',
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 16),
            _buildTextField(
              controller: _descriptionController,
              label: 'Problem/Concern Description',
              maxLines: 5,
              errorText: _descriptionError,
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: _submitForm,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF63C564),
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Submit', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    int maxLines = 1,
    TextInputType? keyboardType,
    String? errorText,
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        errorText: errorText,
        filled: true,
        fillColor: Theme.of(context).brightness == Brightness.dark
            ? Colors.grey[800]
            : const Color(0xFFE8F5E9),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.red, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.red, width: 1.5),
        ),
      ),
    );
  }
}

String _buildEmailHtml({
  required String name,
  required String email,
  required String phone,
  required String desc,
}) => '''
<div style="background-color:#E8F5E9; padding:20px; font-family:Arial,sans-serif;">
  <h2 style="color:#63C564;">FloodWatch Support Request</h2>
  <p style="color:#333;"><strong>Name:</strong> ${name.isEmpty ? '(not provided)' : _escapeHtml(name)}</p>
  <p style="color:#333;"><strong>Email:</strong> ${email.isEmpty ? '(not provided)' : _escapeHtml(email)}</p>
  <p style="color:#333;"><strong>Phone:</strong> ${phone.isEmpty ? '(not provided)' : _escapeHtml(phone)}</p>
  <p style="color:#333;"><strong>Description:</strong> ${_escapeHtml(desc)}</p>
</div>
''';

String _escapeHtml(String input) =>
    input.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;');