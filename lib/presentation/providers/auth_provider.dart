import 'package:flutter/material.dart';
import '../../services/database_service.dart';
import '../../models/patient.dart';

/// Provider to manage user state (offline mode - no authentication)
class AuthProvider extends ChangeNotifier {
  final DatabaseService _dbService = DatabaseService.instance;

  // Default local user for first launch
  static final Patient _defaultPatient = Patient(
    name: 'User',
    tel: 'local_user',
    familyContact: '',
    bloodtype: '',
    dateOfBirth: DateTime(2000, 1, 1),
    address: '',
    weight: null,
  );

  Patient? _currentPatient;
  bool _isLoading = true;
  bool _isFirstLaunch = false;

  Patient? get currentPatient => _currentPatient;
  String? get userName => _currentPatient?.name;
  String? get userPhone => _currentPatient?.tel;
  bool get isLoading => _isLoading;
  bool get isReady => !_isLoading && _currentPatient != null;
  bool get isFirstLaunch => _isFirstLaunch;

  // For backwards compatibility with existing code
  bool get isLoggedIn => isReady;

  void _log(String message) {
    debugPrint('👤 [AuthProvider] $message');
  }

  /// Initialize - load existing patient or create default
  Future<void> initialize() async {
    _log('Initializing auth state...');
    _isLoading = true;
    notifyListeners();

    try {
      // Check if this is first launch
      _isFirstLaunch = await _dbService.isFirstLaunch();

      // Try to load existing patient
      _currentPatient = await _dbService.getPatient();

      if (_currentPatient == null) {
        // First launch - create default patient
        _log('First launch - creating default patient');
        await _dbService.savePatient(_defaultPatient);
        _currentPatient = _defaultPatient;
      } else {
        _log('✅ Patient loaded: ${_currentPatient?.name}');
      }
    } catch (e) {
      _log('❌ Error initializing: $e');
      // Create default patient on error
      _currentPatient = _defaultPatient;
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Mark first launch as complete (after splash screen)
  Future<void> completeFirstLaunch() async {
    await _dbService.setFirstLaunchComplete();
    _isFirstLaunch = false;
    notifyListeners();
  }

  /// Update patient data
  Future<void> updatePatient(Patient patient) async {
    await _dbService.updatePatient(patient);
    _currentPatient = patient;
    notifyListeners();
    _log('✅ Patient updated: ${patient.name}');
  }

  /// Logout (for backwards compatibility - clears current patient)
  Future<void> logout() async {
    _currentPatient = null;
    notifyListeners();
    _log('✅ User logged out');
  }

  /// Login (for backwards compatibility - returns success)
  Future<bool> login({required String phone, required String password}) async {
    _log('Logging in user: $phone');
    await initialize();
    return _currentPatient != null;
  }

  /// Register (for backwards compatibility - creates/updates patient with full data)
  Future<void> register(
      {required Patient patient, required String password}) async {
    await _dbService.savePatient(patient);
    _currentPatient = patient;
    notifyListeners();
    _log('✅ User registered: ${patient.name}');
  }
}
