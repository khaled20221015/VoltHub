import 'package:flutter/material.dart';

import '../../../core/charger.dart';

// One bay while the form is still being filled in: its speed, and the two text
// fields the owner types its price and its power into. It is not a model of
// anything the API knows about — it becomes a NewBay only when Save is pressed.
//
// Used by: AddChargerPage and BayCard.
class BayDraft {
  BayDraft({required this.speed, String price = '', String power = ''})
      : priceController = TextEditingController(text: price),
        powerController = TextEditingController(text: power);

  ChargingSpeed speed;
  final TextEditingController priceController;
  final TextEditingController powerController;

  void dispose() {
    priceController.dispose();
    powerController.dispose();
  }
}
