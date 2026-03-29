import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

class RevenueCatService {
  RevenueCatService._();

  static const String _iosApiKey = 'appl_nAkQamuAOhIVXkDKcOqwmnGNYoK';
  static bool _configured = false;
  static String _activeApiKey = '';

  static Future<void> configure() async {
    if (kIsWeb || !Platform.isIOS) {
      _configured = false;
      return;
    }

    final apiKey = _iosApiKey;

    _activeApiKey = apiKey;
    if (_configured) return;

    try {
      await Purchases.setLogLevel(
        kDebugMode ? LogLevel.debug : LogLevel.warn,
      ).timeout(const Duration(seconds: 3));
      await Purchases.configure(
        PurchasesConfiguration(apiKey),
      ).timeout(const Duration(seconds: 5));
      _configured = true;
    } catch (_) {
      _configured = false;
    }
  }

  static bool get isConfigured => _configured;
  static bool get hasApiKey => _activeApiKey.isNotEmpty;

  static String get missingKeyHint {
    if (kIsWeb || !Platform.isIOS) {
      return 'Billing is configured for iOS builds only.';
    }
    return 'RevenueCat could not be configured. Check iOS network and key.';
  }

  static Future<CustomerInfo> getCustomerInfo() {
    return Purchases.getCustomerInfo();
  }

  static Future<Offerings> getOfferings() {
    return Purchases.getOfferings();
  }

  static Future<CustomerInfo> purchasePackage(Package package) async {
    final result = await Purchases.purchase(PurchaseParams.package(package));
    return result.customerInfo;
  }

  static Future<CustomerInfo> restorePurchases() {
    return Purchases.restorePurchases();
  }

  static bool isCreditPack(Package package) {
    final id = package.storeProduct.identifier.toLowerCase();
    return id.contains('credit');
  }

  static bool isWeeklyPackage(Package package) {
    return package.packageType == PackageType.weekly ||
        package.identifier.toLowerCase().contains('week') ||
        package.storeProduct.identifier.toLowerCase().contains('week');
  }

  static bool isMonthlyPackage(Package package) {
    final identifier = package.identifier.toLowerCase();
    final productId = package.storeProduct.identifier.toLowerCase();
    return package.packageType == PackageType.monthly ||
        identifier.contains('month') ||
        productId.contains('month');
  }

  static int subscriptionCreditsForProductId(String productId) {
    final id = productId.toLowerCase();
    if (id.contains('week')) {
      return 150;
    }
    if (id.contains('month')) {
      return 660;
    }
    return 0;
  }
}
