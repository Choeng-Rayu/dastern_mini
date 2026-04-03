import 'package:flutter/material.dart';
import '../../services/database_service.dart';
import '../../models/reminder.dart';
import '../../models/medication.dart';

/// Provider to manage reminders with auto-generation from medications
class ReminderProvider extends ChangeNotifier {
  final DatabaseService _dbService = DatabaseService.instance;

  List<Reminder> _reminders = [];
  bool _isLoading = true;

  List<Reminder> get reminders => _reminders;
  bool get isLoading => _isLoading;

  /// Initialize reminders from storage
  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();

    _reminders = await _dbService.getReminders();

    _isLoading = false;
    notifyListeners();
  }

  /// Get reminders for a specific medication
  List<Reminder> getRemindersForMedication(String medicationId) {
    return _reminders.where((rem) => rem.medicationId == medicationId).toList();
  }

  /// Get active reminders for today
  List<Reminder> getTodayReminders() {
    return _reminders.where((rem) => rem.shouldFireToday()).toList();
  }

  /// Auto-generate default reminders when a medication is created
  /// Creates 3 reminders: morning, afternoon, evening
  Future<List<Reminder>> autoGenerateReminders({
    required Medication medication,
    int dosageAmount = 1,
  }) async {
    final now = DateTime.now();

    // Define default times
    final morningTime = DateTime(now.year, now.month, now.day, 8, 0); // 8:00 AM
    final afternoonTime = DateTime(
      now.year,
      now.month,
      now.day,
      14,
      0,
    ); // 2:00 PM
    final eveningTime = DateTime(
      now.year,
      now.month,
      now.day,
      20,
      0,
    ); // 8:00 PM

    // All days of the week
    final allDays = WeekDay.values;

    final reminders = [
      Reminder(
        medicationId: medication.id,
        time: morningTime,
        dosageAmount: dosageAmount,
        timeOfDay: MedicationTimeOfDay.morning,
        activeDays: allDays,
        isActive: true,
      ),
      Reminder(
        medicationId: medication.id,
        time: afternoonTime,
        dosageAmount: dosageAmount,
        timeOfDay: MedicationTimeOfDay.afternoon,
        activeDays: allDays,
        isActive: true,
      ),
      Reminder(
        medicationId: medication.id,
        time: eveningTime,
        dosageAmount: dosageAmount,
        timeOfDay: MedicationTimeOfDay.evening,
        activeDays: allDays,
        isActive: true,
      ),
    ];

    for (var reminder in reminders) {
      await addReminder(reminder);
    }

    return reminders;
  }

  /// Add new reminder
  Future<Reminder> addReminder(Reminder reminder) async {
    _reminders.add(reminder);
    await _dbService.saveReminder(reminder);
    notifyListeners();
    return reminder;
  }

  /// Update existing reminder
  Future<void> updateReminder(Reminder reminder) async {
    final index = _reminders.indexWhere((rem) => rem.id == reminder.id);
    if (index != -1) {
      _reminders[index] = reminder;
      await _dbService.updateReminder(reminder);
      notifyListeners();
    }
  }

  /// Delete reminder
  Future<void> deleteReminder(String reminderId) async {
    _reminders.removeWhere((rem) => rem.id == reminderId);
    await _dbService.deleteReminder(reminderId);
    notifyListeners();
  }

  /// Delete all reminders for a medication
  Future<void> deleteRemindersForMedication(String medicationId) async {
    final remindersToDelete = _reminders
        .where((rem) => rem.medicationId == medicationId)
        .toList();
    _reminders.removeWhere((rem) => rem.medicationId == medicationId);
    for (final reminder in remindersToDelete) {
      await _dbService.deleteReminder(reminder.id);
    }
    notifyListeners();
  }

  /// Toggle reminder active status
  Future<void> toggleReminderActive(String reminderId) async {
    final index = _reminders.indexWhere((rem) => rem.id == reminderId);
    if (index != -1) {
      _reminders[index] = _reminders[index].copyWith(
        isActive: !_reminders[index].isActive,
      );
      await _dbService.updateReminder(_reminders[index]);
      notifyListeners();
    }
  }

  /// Clear all reminders
  Future<void> clearAllReminders() async {
    for (final reminder in _reminders) {
      await _dbService.deleteReminder(reminder.id);
    }
    _reminders.clear();
    notifyListeners();
  }
}
