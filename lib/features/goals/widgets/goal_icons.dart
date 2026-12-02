import 'package:flutter/material.dart';

IconData goalIconForName(String name) => switch (name) {
  'savings' => Icons.savings,
  'work' => Icons.work,
  'flight' => Icons.flight_takeoff,
  'home' => Icons.home,
  _ => Icons.emoji_events,
};
