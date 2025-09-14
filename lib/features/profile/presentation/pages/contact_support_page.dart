import 'dart:async';

import 'package:flutter/material.dart';
import 'package:marikina_flood_forecast/features/profile/domain/user_model.dart';
import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server/gmail.dart';

class ContactSupportPage extends StatefulWidget {
  final UserModel user;

  const ContactSupportPage({super.key, required this.user});

  @override
  _ContactSupportPageState createState() => _ContactSupportPageState();
}

class _ContactSupportPageState extends State<ContactSupportPage> {
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  final _phoneController = TextEditingController();
  final _descriptionController = TextEditingController();

  String? _descriptionError;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.user.name ?? '');
    _emailController = TextEditingController(text: widget.user.email);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _submitForm() async {
    // Validation
    if (_descriptionController.text.trim().isEmpty) {
      setState(() {
        _descriptionError = 'Please enter a description before submitting.';
      });
      return; // Stop submission
    } else {
      setState(() {
        _descriptionError = null; // Clear error if validation passes
      });
    }

    // Print to console
    print('--- Contact Support Submission ---');
    print('Name: ${_nameController.text}');
    print('Email: ${_emailController.text}');
    print('Phone: ${_phoneController.text}');
    print('Description: ${_descriptionController.text}');
    print('---------------------------------');

    await _sendEmail();

    // Show SnackBar
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Your support request has been submitted.'),
        backgroundColor: Colors.green,
      ),
    );

    // Wait for 2 seconds and then navigate back
    await Future.delayed(const Duration(seconds: 2));
    if (mounted) {
      Navigator.pop(context);
    }
  }

  Future<void> _sendEmail() async {
    final smtpServer = gmail('marikina.floodwatch@gmail.com', 'MarikinaRiver24/7!mon');

    final message = Message()
      ..from = Address(_emailController.text, _nameController.text)
      ..recipients.add('marikina.floodwatch@gmail.com')
      ..subject = 'Support Request from ' + _nameController.text
      ..html =
          '''
      <p>Name: ${_nameController.text}</p>
      <p>Email: ${_emailController.text}</p>
      <p>Phone: ${_phoneController.text}</p>
      <p>Description: ${_descriptionController.text}</p>
      ''';

    try {
      await send(message, smtpServer);
    } catch (e) {
      print('Error sending email: $e');
    }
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
            const Center(
              child: CircleAvatar(
                radius: 50,
                backgroundColor: Color(0xFFD4F4D6),
                child: Icon(Icons.person, size: 60, color: Color(0xFF63C564)),
              ),
            ),
            const SizedBox(height: 40),
            _buildTextField(
              controller: _nameController,
              label: 'Your Name (optional)',
            ),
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
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Submit',
                style: TextStyle(color: Colors.white),
              ),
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
        fillColor: const Color(0xFFE8F5E9),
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
