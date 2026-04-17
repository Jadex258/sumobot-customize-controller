import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsProvider extends ChangeNotifier {
  bool _isLeftHanded = false;
  bool _enableMacros = false;
  bool _enableSpeedControls = true;
  bool _useJoystick = true;

  bool get isLeftHanded => _isLeftHanded;
  bool get enableMacros => _enableMacros;
  bool get enableSpeedControls => _enableSpeedControls;
  bool get useJoystick => _useJoystick;

  SettingsProvider() {
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _isLeftHanded = prefs.getBool('isLeftHanded') ?? false;
    _enableMacros = prefs.getBool('enableMacros') ?? false;
    _enableSpeedControls = prefs.getBool('enableSpeedControls') ?? true;
    _useJoystick = prefs.getBool('useJoystick') ?? true;
    notifyListeners();
  }

  Future<void> toggleLeftHanded(bool value) async {
    _isLeftHanded = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isLeftHanded', value);
    notifyListeners();
  }

  Future<void> toggleMacros(bool value) async {
    _enableMacros = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('enableMacros', value);
    notifyListeners();
  }

  Future<void> toggleSpeedControls(bool value) async {
    _enableSpeedControls = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('enableSpeedControls', value);
    notifyListeners();
  }

  // NEW: Toggle and save Joystick preference
  Future<void> toggleJoystick(bool value) async {
    _useJoystick = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('useJoystick', value);
    notifyListeners();
  }
}