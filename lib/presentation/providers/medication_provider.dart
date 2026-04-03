import 'package:flutter/material.dart';
import '../../services/database_service.dart';
import '../../models/medication.dart';

/// Provider to manage medications with CRUD operations
class MedicationProvider extends ChangeNotifier {
  final DatabaseService _dbService = DatabaseService.instance;

  List<Medication> _medications = [];
  bool _isLoading = true;

  List<Medication> get medications => _medications;
  bool get isLoading => _isLoading;

  /// Initialize medications from storage
  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();

    _medications = await _dbService.getMedications();

    _isLoading = false;
    notifyListeners();
  }

  /// Get medication by ID
  Medication? getMedicationById(String id) {
    try {
      return _medications.firstWhere((med) => med.id == id);
    } catch (e) {
      return null;
    }
  }

  /// Add new medication
  Future<Medication> addMedication(Medication medication) async {
    _medications.add(medication);
    await _dbService.saveMedication(medication);
    notifyListeners();
    return medication;
  }

  /// Update existing medication
  Future<void> updateMedication(Medication medication) async {
    final index = _medications.indexWhere((med) => med.id == medication.id);
    if (index != -1) {
      _medications[index] = medication;
      await _dbService.updateMedication(medication);
      notifyListeners();
    }
  }

  /// Delete medication
  Future<void> deleteMedication(String medicationId) async {
    _medications.removeWhere((med) => med.id == medicationId);
    await _dbService.deleteMedication(medicationId);
    notifyListeners();
  }

  /// Clear all medications
  Future<void> clearAllMedications() async {
    for (final medication in _medications) {
      await _dbService.deleteMedication(medication.id);
    }
    _medications.clear();
    notifyListeners();
  }
}
