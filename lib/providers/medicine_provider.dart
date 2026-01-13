import 'package:flutter/foundation.dart';
import '../models/medicine_model.dart';
import '../services/storage_service.dart';
import '../services/notification_service.dart';

/// Provider for managing medicine state and operations
/// Uses ChangeNotifier for state management
class MedicineProvider extends ChangeNotifier {
  List<Medicine> _medicines = [];
  bool _isLoading = false;
  String? _error;

  List<Medicine> get medicines => _medicines;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Load all medicines from storage
  Future<void> loadMedicines() async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      _medicines = StorageService.getAllMedicines();
      _sortMedicines();

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = 'Failed to load medicines: $e';
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Add a new medicine
  Future<bool> addMedicine({
    required String name,
    required String dose,
    required int hour,
    required int minute,
  }) async {
    try {
      _error = null;
      print('📝 Adding medicine: $name, $dose at $hour:$minute');

      // Create medicine object
      final medicine = Medicine(
        name: name,
        dose: dose,
        hour: hour,
        minute: minute,
      );
      print('✓ Medicine object created');

      // Schedule notification and get ID
      print('📱 Scheduling notification...');
      final notificationId = await NotificationService.scheduleMedicineReminder(medicine);
      medicine.notificationId = notificationId;
      print('✓ Notification scheduled with ID: $notificationId');

      // Save to storage
      print('💾 Saving to storage...');
      await StorageService.addMedicine(medicine);
      print('✓ Medicine saved to storage');

      // Reload medicines
      print('🔄 Reloading medicines...');
      await loadMedicines();
      print('✓ Medicine added successfully!');

      return true;
    } catch (e, stackTrace) {
      _error = 'Failed to add medicine: $e';
      print('❌ Error adding medicine: $e');
      print('Stack trace: $stackTrace');
      notifyListeners();
      return false;
    }
  }

  /// Delete a medicine
  Future<bool> deleteMedicine(Medicine medicine) async {
    try {
      _error = null;

      // Cancel notification if exists
      if (medicine.notificationId != null) {
        await NotificationService.cancelNotification(medicine.notificationId!);
      }

      // Delete from storage
      await medicine.delete();

      // Reload medicines
      await loadMedicines();

      return true;
    } catch (e) {
      _error = 'Failed to delete medicine: $e';
      notifyListeners();
      return false;
    }
  }

  /// Sort medicines by time (earliest first)
  void _sortMedicines() {
    _medicines.sort((a, b) => a.getTimeInMinutes().compareTo(b.getTimeInMinutes()));
  }

  /// Clear all medicines
  Future<void> clearAllMedicines() async {
    try {
      // Cancel all notifications
      await NotificationService.cancelAllNotifications();

      // Clear storage
      await StorageService.clearAll();

      // Reload
      await loadMedicines();
    } catch (e) {
      _error = 'Failed to clear medicines: $e';
      notifyListeners();
    }
  }
}
