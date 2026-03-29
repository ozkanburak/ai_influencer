import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import 'revenuecat_service.dart';
import '../storage/app_preferences.dart';

final creditServiceProvider = NotifierProvider<CreditService, int>(() {
  return CreditService();
});

class CreditService extends Notifier<int> {
  late final AppPreferences _prefs;

  @override
  int build() {
    _prefs = ref.watch(appPreferencesProvider);
    return _prefs.credits;
  }

  bool hasEnoughCredits(int amount) {
    return state >= amount;
  }

  bool consumeCredits(int amount) {
    if (state >= amount) {
      final newBalance = state - amount;
      state = newBalance;
      _prefs.setCredits(newBalance);
      return true;
    }
    return false;
  }

  void addCredits(int amount) {
    if (amount > 0) {
      final newBalance = state + amount;
      state = newBalance;
      _prefs.setCredits(newBalance);
    }
  }

  Future<int> syncSubscriptionCredits(CustomerInfo customerInfo) async {
    final markers = _subscriptionMarkers();
    var grantedCredits = 0;
    var changed = false;

    for (final entitlement in customerInfo.entitlements.active.values) {
      final productId = entitlement.productIdentifier;
      final reward = RevenueCatService.subscriptionCreditsForProductId(
        productId,
      );
      if (reward <= 0) continue;

      final marker =
          entitlement.latestPurchaseDate.isNotEmpty
              ? entitlement.latestPurchaseDate
              : entitlement.originalPurchaseDate;
      if (marker.isEmpty) continue;

      if (markers[productId] == marker) {
        continue;
      }

      markers[productId] = marker;
      grantedCredits += reward;
      changed = true;
    }

    if (grantedCredits > 0) {
      final newBalance = state + grantedCredits;
      state = newBalance;
      await _prefs.setCredits(newBalance);
    }

    if (changed) {
      await _prefs.setSubscriptionCreditMarkersJson(jsonEncode(markers));
    }

    return grantedCredits;
  }

  Map<String, String> _subscriptionMarkers() {
    final raw = _prefs.subscriptionCreditMarkersJson;
    if (raw == null || raw.isEmpty) {
      return <String, String>{};
    }

    try {
      return Map<String, String>.from(
        jsonDecode(raw) as Map<String, dynamic>? ?? const {},
      );
    } catch (_) {
      return <String, String>{};
    }
  }
}
