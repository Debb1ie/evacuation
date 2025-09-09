import 'package:flutter/material.dart';

//  class will manage  fake authentication state.
class AuthService extends ChangeNotifier {
  bool _isLoggedIn = false;

  bool get isLoggedIn => _isLoggedIn;

  //  simulates a user logging in.
  void login() {
    _isLoggedIn = true;
    notifyListeners(); // This tells the rest of the app that the state has changed.
  }

  //  simulates a user logging out.
  void logout() {
    _isLoggedIn = false;
    notifyListeners();
  }
}