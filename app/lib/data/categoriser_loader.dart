import 'dart:convert';

import 'package:clutch_engine/clutch_engine.dart';
import 'package:flutter/services.dart' show rootBundle;

/// The merchant categoriser weights shipped with the engine (about 2.7 MB).
/// Null if the asset is missing, in which case the app asks for a category.
Future<MerchantCategoriser?> loadCategoriser() async {
  try {
    final s = await rootBundle.loadString(
      'packages/clutch_engine/assets/categoriser.json',
    );
    return MerchantCategoriser.fromJson(jsonDecode(s) as Map<String, dynamic>);
  } on Object {
    return null;
  }
}
