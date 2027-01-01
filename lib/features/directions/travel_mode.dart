import 'package:flutter/material.dart';

enum TravelMode {
  automatic('Automatic', 'Auto', Icons.alt_route),
  walking('Walking', 'Walk', Icons.directions_walk_rounded),
  motorcycle('Motorcycle', 'Motorcycle', Icons.two_wheeler_rounded),
  bicycle('Bicycle', 'Cycle', Icons.directions_bike_rounded),
  car('Car', 'Drive', Icons.directions_car_rounded);

  const TravelMode(this.label, this.action, this.icon);
  final String label;
  final String action;
  final IconData icon;

  bool get vehicle => this != walking && this != automatic;
  String get profile => switch (this) {
    walking => 'foot',
    bicycle => 'bike',
    _ => 'car',
  };
}
