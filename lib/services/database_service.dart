import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/patient.dart';
import '../models/medication.dart';
import '../models/reminder.dart';
import '../models/intakeHistory.dart';

/// SQLite database service for offline-first data persistence.
/// Handles all CRUD operations for the app's data models without authentication.
class DatabaseService {
  static Database? _database;
  static const String _dbName = 'dastern_mini.db';
  static const int _dbVersion = 1;

  // Singleton pattern
  static final DatabaseService instance = DatabaseService._init();
  DatabaseService._init();

  /// Log debug information
  void _log(String message) {
    debugPrint('[DatabaseService] $message');
  }

  /// Get database instance, initializing if necessary
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  /// Initialize the SQLite database
  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, _dbName);

    _log('Initializing database at: $path');

    return await openDatabase(
      path,
      version: _dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  /// Create database tables
  Future<void> _onCreate(Database db, int version) async {
    _log('Creating database tables (version $version)');

    // Patient table (single local user)
    await db.execute('''
      CREATE TABLE patients (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        dateOfBirth TEXT NOT NULL,
        address TEXT,
        tel TEXT NOT NULL,
        bloodtype TEXT,
        familyContact TEXT,
        weight REAL
      )
    ''');

    // Medication table
    await db.execute('''
      CREATE TABLE medications (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        dosageAmount REAL NOT NULL,
        dosageUnit TEXT NOT NULL,
        instruction TEXT NOT NULL,
        prescribeBy TEXT NOT NULL,
        color INTEGER,
        icon INTEGER
      )
    ''');

    // Reminder table
    await db.execute('''
      CREATE TABLE reminders (
        id TEXT PRIMARY KEY,
        medicationId TEXT NOT NULL,
        time TEXT NOT NULL,
        dosageAmount INTEGER NOT NULL,
        timeOfDay TEXT NOT NULL,
        activeDays TEXT NOT NULL,
        isActive INTEGER NOT NULL DEFAULT 1,
        FOREIGN KEY (medicationId) REFERENCES medications(id) ON DELETE CASCADE
      )
    ''');

    // IntakeHistory table
    await db.execute('''
      CREATE TABLE intake_histories (
        id TEXT PRIMARY KEY,
        medicationId TEXT NOT NULL,
        reminderId TEXT NOT NULL,
        scheduledTime TEXT NOT NULL,
        takenAt TEXT,
        status TEXT NOT NULL,
        FOREIGN KEY (medicationId) REFERENCES medications(id) ON DELETE CASCADE,
        FOREIGN KEY (reminderId) REFERENCES reminders(id) ON DELETE CASCADE
      )
    ''');

    // App settings table (key-value store)
    await db.execute('''
      CREATE TABLE app_settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');

    _log('Database tables created successfully');
  }

  /// Handle database upgrades
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    _log('Upgrading database from version $oldVersion to $newVersion');
    // Handle future migrations here
  }

  // ============ PATIENT CRUD ============

  /// Save a new patient to the database
  Future<void> savePatient(Patient patient) async {
    try {
      final db = await database;
      await db.insert(
        'patients',
        _patientToMap(patient),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      _log('Patient saved: ${patient.name}');
    } catch (e) {
      _log('Error saving patient: $e');
      rethrow;
    }
  }

  /// Get the single local user (patient)
  Future<Patient?> getPatient() async {
    try {
      final db = await database;
      final List<Map<String, dynamic>> maps = await db.query(
        'patients',
        limit: 1,
      );

      if (maps.isEmpty) {
        _log('No patient found');
        return null;
      }

      final patient = _patientFromMap(maps.first);
      _log('Patient loaded: ${patient.name}');
      return patient;
    } catch (e) {
      _log('Error loading patient: $e');
      return null;
    }
  }

  /// Update an existing patient
  Future<void> updatePatient(Patient patient) async {
    try {
      final db = await database;
      await db.update(
        'patients',
        _patientToMap(patient),
        where: 'id = ?',
        whereArgs: [patient.id],
      );
      _log('Patient updated: ${patient.name}');
    } catch (e) {
      _log('Error updating patient: $e');
      rethrow;
    }
  }

  /// Convert Patient to database map
  Map<String, dynamic> _patientToMap(Patient patient) {
    return {
      'id': patient.id,
      'name': patient.name,
      'dateOfBirth': patient.dateOfBirth.toIso8601String(),
      'address': patient.address,
      'tel': patient.tel,
      'bloodtype': patient.bloodtype,
      'familyContact': patient.familyContact,
      'weight': patient.weight,
    };
  }

  /// Convert database map to Patient
  Patient _patientFromMap(Map<String, dynamic> map) {
    return Patient(
      id: map['id'] as String,
      name: map['name'] as String,
      dateOfBirth: DateTime.parse(map['dateOfBirth'] as String),
      address: map['address'] as String?,
      tel: map['tel'] as String,
      bloodtype: map['bloodtype'] as String?,
      familyContact: map['familyContact'] as String?,
      weight: map['weight'] != null ? (map['weight'] as num).toDouble() : null,
    );
  }

  // ============ MEDICATION CRUD ============

  /// Save a new medication to the database
  Future<void> saveMedication(Medication medication) async {
    try {
      final db = await database;
      await db.insert(
        'medications',
        _medicationToMap(medication),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      _log('Medication saved: ${medication.name}');
    } catch (e) {
      _log('Error saving medication: $e');
      rethrow;
    }
  }

  /// Get all medications from the database
  Future<List<Medication>> getMedications() async {
    try {
      final db = await database;
      final List<Map<String, dynamic>> maps = await db.query('medications');

      final medications = maps.map((map) => _medicationFromMap(map)).toList();
      _log('Loaded ${medications.length} medications');
      return medications;
    } catch (e) {
      _log('Error loading medications: $e');
      return [];
    }
  }

  /// Update an existing medication
  Future<void> updateMedication(Medication medication) async {
    try {
      final db = await database;
      await db.update(
        'medications',
        _medicationToMap(medication),
        where: 'id = ?',
        whereArgs: [medication.id],
      );
      _log('Medication updated: ${medication.name}');
    } catch (e) {
      _log('Error updating medication: $e');
      rethrow;
    }
  }

  /// Delete a medication by ID
  Future<void> deleteMedication(String id) async {
    try {
      final db = await database;
      await db.delete('medications', where: 'id = ?', whereArgs: [id]);
      _log('Medication deleted: $id');
    } catch (e) {
      _log('Error deleting medication: $e');
      rethrow;
    }
  }

  /// Convert Medication to database map
  Map<String, dynamic> _medicationToMap(Medication medication) {
    return {
      'id': medication.id,
      'name': medication.name,
      'dosageAmount': medication.dosage.amount,
      'dosageUnit': medication.dosage.unit.name,
      'instruction': medication.instruction,
      'prescribeBy': medication.prescribeBy,
      'color': medication.color?.value,
      'icon': medication.icon?.codePoint,
    };
  }

  /// Convert database map to Medication
  Medication _medicationFromMap(Map<String, dynamic> map) {
    return Medication(
      id: map['id'] as String,
      name: map['name'] as String,
      dosage: Dosage(
        amount: (map['dosageAmount'] as num).toDouble(),
        unit: Unit.values.firstWhere((e) => e.name == map['dosageUnit']),
      ),
      instruction: map['instruction'] as String,
      prescribeBy: map['prescribeBy'] as String,
      color: map['color'] != null ? Color(map['color'] as int) : null,
      icon: map['icon'] != null
          ? IconData(map['icon'] as int, fontFamily: 'MaterialIcons')
          : null,
    );
  }

  // ============ REMINDER CRUD ============

  /// Save a new reminder to the database
  Future<void> saveReminder(Reminder reminder) async {
    try {
      final db = await database;
      await db.insert(
        'reminders',
        _reminderToMap(reminder),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      _log('Reminder saved: ${reminder.id}');
    } catch (e) {
      _log('Error saving reminder: $e');
      rethrow;
    }
  }

  /// Get all reminders from the database
  Future<List<Reminder>> getReminders() async {
    try {
      final db = await database;
      final List<Map<String, dynamic>> maps = await db.query('reminders');

      final reminders = maps.map((map) => _reminderFromMap(map)).toList();
      _log('Loaded ${reminders.length} reminders');
      return reminders;
    } catch (e) {
      _log('Error loading reminders: $e');
      return [];
    }
  }

  /// Update an existing reminder
  Future<void> updateReminder(Reminder reminder) async {
    try {
      final db = await database;
      await db.update(
        'reminders',
        _reminderToMap(reminder),
        where: 'id = ?',
        whereArgs: [reminder.id],
      );
      _log('Reminder updated: ${reminder.id}');
    } catch (e) {
      _log('Error updating reminder: $e');
      rethrow;
    }
  }

  /// Delete a reminder by ID
  Future<void> deleteReminder(String id) async {
    try {
      final db = await database;
      await db.delete('reminders', where: 'id = ?', whereArgs: [id]);
      _log('Reminder deleted: $id');
    } catch (e) {
      _log('Error deleting reminder: $e');
      rethrow;
    }
  }

  /// Convert Reminder to database map
  Map<String, dynamic> _reminderToMap(Reminder reminder) {
    return {
      'id': reminder.id,
      'medicationId': reminder.medicationId,
      'time': reminder.time.toIso8601String(),
      'dosageAmount': reminder.dosageAmount,
      'timeOfDay': reminder.timeOfDay.name,
      'activeDays': jsonEncode(reminder.activeDays.map((d) => d.name).toList()),
      'isActive': reminder.isActive ? 1 : 0,
    };
  }

  /// Convert database map to Reminder
  Reminder _reminderFromMap(Map<String, dynamic> map) {
    final List<dynamic> activeDaysJson = jsonDecode(
      map['activeDays'] as String,
    );
    return Reminder(
      id: map['id'] as String,
      medicationId: map['medicationId'] as String,
      time: DateTime.parse(map['time'] as String),
      dosageAmount: map['dosageAmount'] as int,
      timeOfDay: MedicationTimeOfDay.values.firstWhere(
        (e) => e.name == map['timeOfDay'],
      ),
      activeDays: activeDaysJson
          .map((day) => WeekDay.values.firstWhere((e) => e.name == day))
          .toList(),
      isActive: map['isActive'] == 1,
    );
  }

  // ============ INTAKE HISTORY CRUD ============

  /// Save a new intake history to the database
  Future<void> saveIntakeHistory(IntakeHistory history) async {
    try {
      final db = await database;
      await db.insert(
        'intake_histories',
        _intakeHistoryToMap(history),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      _log('IntakeHistory saved: ${history.id}');
    } catch (e) {
      _log('Error saving intake history: $e');
      rethrow;
    }
  }

  /// Get all intake histories from the database
  Future<List<IntakeHistory>> getIntakeHistories() async {
    try {
      final db = await database;
      final List<Map<String, dynamic>> maps = await db.query(
        'intake_histories',
      );

      final histories = maps.map((map) => _intakeHistoryFromMap(map)).toList();
      _log('Loaded ${histories.length} intake histories');
      return histories;
    } catch (e) {
      _log('Error loading intake histories: $e');
      return [];
    }
  }

  /// Update an existing intake history
  Future<void> updateIntakeHistory(IntakeHistory history) async {
    try {
      final db = await database;
      await db.update(
        'intake_histories',
        _intakeHistoryToMap(history),
        where: 'id = ?',
        whereArgs: [history.id],
      );
      _log('IntakeHistory updated: ${history.id}');
    } catch (e) {
      _log('Error updating intake history: $e');
      rethrow;
    }
  }

  /// Delete an intake history by ID
  Future<void> deleteIntakeHistory(String id) async {
    try {
      final db = await database;
      await db.delete('intake_histories', where: 'id = ?', whereArgs: [id]);
      _log('IntakeHistory deleted: $id');
    } catch (e) {
      _log('Error deleting intake history: $e');
      rethrow;
    }
  }

  /// Convert IntakeHistory to database map
  Map<String, dynamic> _intakeHistoryToMap(IntakeHistory history) {
    return {
      'id': history.id,
      'medicationId': history.medicationId,
      'reminderId': history.reminderId,
      'scheduledTime': history.scheduledTime.toIso8601String(),
      'takenAt': history.takenAt?.toIso8601String(),
      'status': history.status.name,
    };
  }

  /// Convert database map to IntakeHistory
  IntakeHistory _intakeHistoryFromMap(Map<String, dynamic> map) {
    return IntakeHistory(
      id: map['id'] as String,
      medicationId: map['medicationId'] as String,
      reminderId: map['reminderId'] as String,
      scheduledTime: DateTime.parse(map['scheduledTime'] as String),
      takenAt: map['takenAt'] != null
          ? DateTime.parse(map['takenAt'] as String)
          : null,
      status: IntakeStatus.values.firstWhere((e) => e.name == map['status']),
    );
  }

  // ============ APP SETTINGS ============

  /// Save app settings as key-value pairs
  Future<void> saveAppSettings(Map<String, dynamic> settings) async {
    try {
      final db = await database;
      final batch = db.batch();

      for (final entry in settings.entries) {
        batch.insert(
            'app_settings',
            {
              'key': entry.key,
              'value': jsonEncode(entry.value),
            },
            conflictAlgorithm: ConflictAlgorithm.replace);
      }

      await batch.commit(noResult: true);
      _log('App settings saved: ${settings.keys.join(', ')}');
    } catch (e) {
      _log('Error saving app settings: $e');
      rethrow;
    }
  }

  /// Get all app settings
  Future<Map<String, dynamic>?> getAppSettings() async {
    try {
      final db = await database;
      final List<Map<String, dynamic>> maps = await db.query('app_settings');

      if (maps.isEmpty) {
        _log('No app settings found');
        return null;
      }

      final settings = <String, dynamic>{};
      for (final map in maps) {
        settings[map['key'] as String] = jsonDecode(map['value'] as String);
      }

      _log('App settings loaded: ${settings.keys.join(', ')}');
      return settings;
    } catch (e) {
      _log('Error loading app settings: $e');
      return null;
    }
  }

  /// Check if this is the first app launch
  Future<bool> isFirstLaunch() async {
    try {
      final db = await database;
      final List<Map<String, dynamic>> maps = await db.query(
        'app_settings',
        where: 'key = ?',
        whereArgs: ['first_launch_complete'],
      );

      final isFirst = maps.isEmpty;
      _log('Is first launch: $isFirst');
      return isFirst;
    } catch (e) {
      _log('Error checking first launch: $e');
      return true; // Assume first launch on error
    }
  }

  /// Mark first launch as complete
  Future<void> setFirstLaunchComplete() async {
    try {
      final db = await database;
      await db.insert(
          'app_settings',
          {
            'key': 'first_launch_complete',
            'value': jsonEncode(true),
          },
          conflictAlgorithm: ConflictAlgorithm.replace);
      _log('First launch marked as complete');
    } catch (e) {
      _log('Error setting first launch complete: $e');
      rethrow;
    }
  }

  // ============ DATABASE UTILITIES ============

  /// Close the database connection
  Future<void> close() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
      _log('Database closed');
    }
  }

  /// Delete all data from the database (for testing or reset)
  Future<void> clearAllData() async {
    try {
      final db = await database;
      await db.delete('intake_histories');
      await db.delete('reminders');
      await db.delete('medications');
      await db.delete('patients');
      await db.delete('app_settings');
      _log('All data cleared from database');
    } catch (e) {
      _log('Error clearing database: $e');
      rethrow;
    }
  }
}
