import 'package:flutter/material.dart';

class DaySchedule {
  const DaySchedule({
    required this.name,
    this.active = true,
    this.open = const TimeOfDay(hour: 6, minute: 0),
    this.close = const TimeOfDay(hour: 11, minute: 0),
  });

  final String name;
  final bool active;
  final TimeOfDay open;
  final TimeOfDay close;

  DaySchedule copyWith({bool? active, TimeOfDay? open, TimeOfDay? close}) {
    return DaySchedule(
      name: name,
      active: active ?? this.active,
      open: open ?? this.open,
      close: close ?? this.close,
    );
  }
}
