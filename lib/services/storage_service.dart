import 'package:hive_flutter/hive_flutter.dart';
import '../models/medicine_model.dart';

/// Service responsible for local data persistence using Hive
class StorageService {
  static const String _medicineBoxName = 'medicines';
  static Box<Medicine>? _medicineBox;

  /// Initialize Hive and register adapters
  static Future<void> init() async {
    await Hive.initFlutter();
    
    // Register the Medicine adapter
    if (!Hive.isAdapterRegistered(0)) {
      Hive.registerAdapter(MedicineAdapter());
    }
    
    // Open the medicine box
    _medicineBox = await Hive.openBox<Medicine>(_medicineBoxName);
  }

  /// Get the medicine box
  static Box<Medicine> get medicineBox {
    if (_medicineBox == null || !_medicineBox!.isOpen) {
      throw Exception('Medicine box not initialized. Call init() first.');
    }
    return _medicineBox!;
  }

  /// Add a new medicine to storage
  static Future<void> addMedicine(Medicine medicine) async {
    await medicineBox.add(medicine);
  }

  /// Get all medicines from storage
  static List<Medicine> getAllMedicines() {
    return medicineBox.values.toList();
  }

  /// Update a medicine at a specific index
  static Future<void> updateMedicine(int index, Medicine medicine) async {
    await medicineBox.putAt(index, medicine);
  }

  /// Delete a medicine at a specific index
  static Future<void> deleteMedicine(int index) async {
    await medicineBox.deleteAt(index);
  }

  /// Delete a medicine by key
  static Future<void> deleteMedicineByKey(dynamic key) async {
    await medicineBox.delete(key);
  }

  /// Clear all medicines from storage
  static Future<void> clearAll() async {
    await medicineBox.clear();
  }

  /// Close the storage
  static Future<void> close() async {
    await _medicineBox?.close();
  }
}
