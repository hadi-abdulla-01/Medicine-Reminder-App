import 'package:hive/hive.dart';

part 'medicine_model.g.dart';

/// Medicine model representing a scheduled medicine reminder
/// Uses Hive for local persistence
@HiveType(typeId: 0)
class Medicine extends HiveObject {
  @HiveField(0)
  String name;

  @HiveField(1)
  String dose;

  @HiveField(2)
  int hour; // 24-hour format

  @HiveField(3)
  int minute;

  @HiveField(4)
  int? notificationId; // Unique ID for scheduled notification

  Medicine({
    required this.name,
    required this.dose,
    required this.hour,
    required this.minute,
    this.notificationId,
  });

  /// Get formatted time string in 12-hour AM/PM format
  String getFormattedTime() {
    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
    final displayMinute = minute.toString().padLeft(2, '0');
    return '$displayHour:$displayMinute $period';
  }

  /// Get time in minutes since midnight for sorting
  int getTimeInMinutes() {
    return hour * 60 + minute;
  }

  /// Create a copy of this medicine with updated fields
  Medicine copyWith({
    String? name,
    String? dose,
    int? hour,
    int? minute,
    int? notificationId,
  }) {
    return Medicine(
      name: name ?? this.name,
      dose: dose ?? this.dose,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      notificationId: notificationId ?? this.notificationId,
    );
  }
}
