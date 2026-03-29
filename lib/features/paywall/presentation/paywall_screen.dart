import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../../../core/billing/credit_service.dart';
import '../../../core/billing/revenuecat_service.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/localization/app_localizations.dart';

// ──────────────────────────────────────────────────────────────
// Paywall Screen (Full-screen modal with tabs)
// ──────────────────────────────────────────────────────────────
class PaywallScreen extends ConsumerStatefulWidget {
  final int initialTabIndex;
  const PaywallScreen({super.key, this.initialTabIndex = 0});

  @override
  ConsumerState<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends ConsumerState<PaywallScreen> {
  bool _loadingBilling = true;
  bool _processing = false;
  String? _billingError;

  Offerings? _offerings;
  Package? _selectedPackage;

  late int _tabIndex; // 0 = Subscriptions, 1 = Credits

  @override
  void initState() {
    super.initState();
    _tabIndex = widget.initialTabIndex;
    Future.microtask(_loadOfferings);
  }

  // ── Package helpers ──────────────────────────────────────────

  List<Package> get _allPackages {
    if (_offerings == null) return const <Package>[];
    final current = _offerings!.current?.availablePackages ?? const <Package>[];
    if (current.isNotEmpty) {
      return current;
    }

    final all = <Package>[];
    for (final offering in _offerings!.all.values) {
      all.addAll(offering.availablePackages);
    }
    return all;
  }

  List<Package> get _allOfferingPackages {
    if (_offerings == null) return const <Package>[];
    final all = <Package>[];
    for (final offering in _offerings!.all.values) {
      all.addAll(offering.availablePackages);
    }
    return all;
  }

  Package? _monthlyPackage() {
    for (final p in _allPackages) {
      if (RevenueCatService.isMonthlyPackage(p)) return p;
    }
    return null;
  }

  Package? _weeklyPackage() {
    for (final p in _allPackages) {
      if (RevenueCatService.isWeeklyPackage(p)) return p;
    }
    return null;
  }

  List<Package> get _creditPackages {
    return _allOfferingPackages.where(RevenueCatService.isCreditPack).toList();
  }

  int _creditAmount(Package package) {
    final id = package.storeProduct.identifier.toLowerCase();
    final match = RegExp(r'(\d+)').firstMatch(id);
    return match != null ? int.tryParse(match.group(1)!) ?? 0 : 0;
  }

  // ── Loading ──────────────────────────────────────────────────

  Future<void> _loadOfferings() async {
    setState(() {
      _loadingBilling = true;
      _billingError = null;
    });

    try {
      if (!RevenueCatService.isConfigured) {
        await RevenueCatService.configure();
      }

      if (!RevenueCatService.isConfigured) {
        if (!mounted) return;
        setState(() {
          _billingError = RevenueCatService.missingKeyHint;
          _loadingBilling = false;
        });
        return;
      }

      final offerings = await RevenueCatService.getOfferings();
      if (!mounted) return;

      Package? monthly;
      Package? weekly;
      for (final p in offerings.current?.availablePackages ?? <Package>[]) {
        if (monthly == null && RevenueCatService.isMonthlyPackage(p)) {
          monthly = p;
        }
        if (weekly == null && RevenueCatService.isWeeklyPackage(p)) {
          weekly = p;
        }
      }

      setState(() {
        _offerings = offerings;
        _selectedPackage = monthly ?? weekly;
        _loadingBilling = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _billingError = error.toString();
        _loadingBilling = false;
      });
    }
  }

  // ── Actions ──────────────────────────────────────────────────

  bool _isUserCancellation(Object error) {
    // Check string representation for ANY exception type
    final errorStr = error.toString().toLowerCase();
    if (errorStr.contains('purchase_cancelled') ||
        errorStr.contains('purchase_canceled') ||
        errorStr.contains('usercancelled: true') ||
        errorStr.contains('user cancelled') ||
        errorStr.contains('user canceled')) {
      return true;
    }
    // Also check PlatformException specifically
    if (error is PlatformException) {
      final details = error.details;
      if (details is Map && details['userCancelled'] == true) return true;
      if (error.code == '1') return true;
    }
    return false;
  }

  Future<void> _showAlert(String title, String message) {
    return showCupertinoDialog<void>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(context).pop(),
            child: Text(context.tr('ok')),
          ),
        ],
      ),
    );
  }

  void _closePaywall() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/home');
    }
  }

  void _continueWithoutSubscribing() {
    // Force navigation to home screen instead of just popping.
    // This handles the user request to "go to the home screen from there".
    context.go('/home');
  }

  Future<void> _purchaseSelectedPackage() async {
    final package = _selectedPackage;
    if (_processing || package == null) return;

    setState(() => _processing = true);
    try {
      final customerInfo = await RevenueCatService.purchasePackage(package);
      await ref
          .read(creditServiceProvider.notifier)
          .syncSubscriptionCredits(customerInfo);
      if (!mounted) return;
      await _showAlert(
        context.tr('success'),
        context.tr('subscription_activated'),
      );
      _closePaywall();
    } on Exception catch (error) {
      if (!mounted) return;
      if (_isUserCancellation(error)) return;
      await _showAlert(context.tr('purchase_failed'), error.toString());
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  Future<void> _purchaseCreditPackage(Package package) async {
    if (_processing) return;

    setState(() => _processing = true);
    try {
      await RevenueCatService.purchasePackage(package);
      if (!mounted) return;
      final credits = _creditAmount(package);
      ref.read(creditServiceProvider.notifier).addCredits(credits);
      await _showAlert(
        context.tr('success'),
        '$credits ${context.tr('credits_added')}',
      );
    } on Exception catch (error) {
      if (!mounted) return;
      if (_isUserCancellation(error)) return;
      await _showAlert(context.tr('purchase_failed'), error.toString());
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  Future<void> _restorePurchases() async {
    if (_processing) return;
    setState(() => _processing = true);

    try {
      final restored = await RevenueCatService.restorePurchases();
      await ref
          .read(creditServiceProvider.notifier)
          .syncSubscriptionCredits(restored);
      if (!mounted) return;
      final restoredActive = restored.entitlements.active.isNotEmpty;
      await _showAlert(
        context.tr('restore_completed'),
        restoredActive
            ? context.tr('restore_success')
            : context.tr('restore_none'),
      );
      if (restoredActive) _closePaywall();
    } on Exception catch (error) {
      if (!mounted) return;
      await _showAlert(context.tr('restore_failed'), error.toString());
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  String _packagePrice(Package? package, String fallback) {
    return package?.storeProduct.priceString ?? fallback;
  }

  // ── Build ────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final monthly = _monthlyPackage();
    final weekly = _weeklyPackage();
    final creditPacks = _creditPackages;

    return CupertinoPageScaffold(
      backgroundColor: AppConstants.background(context),
      child: Column(
        children: [
          // Hero image
          Expanded(
            flex: 3,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(28),
                  ),
                  child: Image.asset(
                    'assets/images/onboarding_1.png',
                    fit: BoxFit.cover,
                  ),
                ),
                Positioned(
                  top: MediaQuery.of(context).padding.top + 8,
                  right: 16,
                  child: GestureDetector(
                    onTap: _closePaywall,
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: CupertinoColors.black.withValues(alpha: 0.5),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        CupertinoIcons.clear_thick,
                        color: CupertinoColors.white,
                        size: 18,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Bottom content
          Expanded(
            flex: 5,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: Column(
                children: [
                  Text(
                    context.tr('create_your_path'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppConstants.textPrimary(context),
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    context.tr('paywall_desc'),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.3,
                      color: AppConstants.textSecondary(context),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _FeatureRow(
                    icon: CupertinoIcons.wand_stars,
                    text: context.tr('unlock_all_styles'),
                  ),
                  const SizedBox(height: 12),
                  _FeatureRow(
                    icon: CupertinoIcons.hare_fill,
                    text: context.tr('fast_generation'),
                  ),
                  const SizedBox(height: 12),
                  _FeatureRow(
                    icon: CupertinoIcons.lock_shield_fill,
                    text: context.tr('no_ads_and_watermarks'),
                  ),
                  const Spacer(flex: 2),
                  // ── Segmented control ──
                  SizedBox(
                    width: double.infinity,
                    child: CupertinoSlidingSegmentedControl<int>(
                      groupValue: _tabIndex,
                      backgroundColor:
                          AppConstants.elevatedSurface(context),
                      thumbColor: AppConstants.primaryColor,
                      children: {
                        0: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 6,
                            horizontal: 8,
                          ),
                          child: Text(
                            context.tr('subscriptions'),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: _tabIndex == 0
                                  ? CupertinoColors.white
                                  : AppConstants.textSecondary(context),
                            ),
                          ),
                        ),
                        1: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 6,
                            horizontal: 8,
                          ),
                          child: Text(
                            context.tr('buy_credits'),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: _tabIndex == 1
                                  ? CupertinoColors.white
                                  : AppConstants.textSecondary(context),
                            ),
                          ),
                        ),
                      },
                      onValueChanged: (value) {
                        if (value != null) setState(() => _tabIndex = value);
                      },
                    ),
                  ),
                  const Spacer(flex: 3),
                  if (_billingError != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text(
                        _billingError!,
                        style: TextStyle(
                          color: CupertinoColors.systemRed
                              .withValues(alpha: 0.92),
                          fontSize: 11,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  // ── Tab content ──
                  if (_tabIndex == 0) ...[
                    _SubscriptionOption(
                      title: context.tr('monthly_plan'),
                      price: _packagePrice(monthly, '\$49.99'),
                      description:
                          '660 ${context.tr('credits')} / ${context.tr('month')}',
                      tag: context.tr('best_value'),
                      selected:
                          _selectedPackage?.identifier == monthly?.identifier,
                      onTap: monthly == null
                          ? null
                          : () => setState(() => _selectedPackage = monthly),
                    ),
                    const SizedBox(height: 8),
                    _SubscriptionOption(
                      title: context.tr('weekly'),
                      price: _packagePrice(weekly, '\$9.99'),
                      description:
                          '150 ${context.tr('credits')} / ${context.tr('week')}',
                      tag: null,
                      selected: _selectedPackage?.identifier ==
                          weekly?.identifier,
                      onTap: weekly == null
                          ? null
                          : () => setState(
                              () => _selectedPackage = weekly),
                    ),
                    const SizedBox(height: 12),
                    _buildActionButton(
                      label: context.tr('start_my_subscription'),
                      onPressed: _loadingBilling || _processing
                          ? null
                          : _purchaseSelectedPackage,
                    ),
                  ] else ...[
                    // Credits tab
                    for (var i = 0; i < creditPacks.length; i++) ...[
                      if (i > 0) const SizedBox(height: 8),
                      _CreditPackOption(
                        credits: _creditAmount(creditPacks[i]),
                        price: creditPacks[i].storeProduct.priceString,
                        isBestValue: i == creditPacks.length - 1,
                        onTap: _processing
                            ? null
                            : () => _purchaseCreditPackage(creditPacks[i]),
                      ),
                    ],
                    if (creditPacks.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Text(
                          _loadingBilling
                              ? '...'
                              : context.tr('no_credit_packs'),
                          style: TextStyle(
                            color: AppConstants.textSecondary(context),
                            fontSize: 14,
                          ),
                        ),
                      ),
                    const SizedBox(height: 12),
                  ],
                  const SizedBox(height: 6),
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    minSize: 0,
                    onPressed: _processing ? null : _restorePurchases,
                    child: Text(
                      context.tr('restore_purchases'),
                      style: TextStyle(
                        color: AppConstants.textSecondary(context),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    minSize: 0,
                    onPressed: _processing ? null : _continueWithoutSubscribing,
                    child: Text(
                      context.tr('continue_free'),
                      style: TextStyle(
                        color: AppConstants.textSecondary(context).withValues(alpha: 0.8),
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                  SizedBox(
                      height: MediaQuery.of(context).padding.bottom + 8),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required String label,
    required VoidCallback? onPressed,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        color: AppConstants.primaryColor,
        borderRadius: BorderRadius.circular(25),
        onPressed: onPressed,
        child: _processing
            ? const CupertinoActivityIndicator()
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _loadingBilling ? '...' : label,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: CupertinoColors.white,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Icon(
                    CupertinoIcons.arrow_right_circle_fill,
                    color: CupertinoColors.white,
                    size: 20,
                  ),
                ],
              ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────
// Credit Pack Option (for Credits tab)
// ──────────────────────────────────────────────────────────────
class _CreditPackOption extends StatelessWidget {
  const _CreditPackOption({
    required this.credits,
    required this.price,
    required this.isBestValue,
    required this.onTap,
  });

  final int credits;
  final String price;
  final bool isBestValue;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppConstants.surface(context),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isBestValue
                ? AppConstants.primaryColor
                : AppConstants.border(context),
            width: isBestValue ? 2 : 1,
          ),
          boxShadow: isBestValue
              ? [
                  BoxShadow(
                    color: AppConstants.primaryColor.withValues(alpha: 0.18),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  )
                ]
              : null,
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: const Color(0xFF5A4A16),
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: Text(
                '$credits',
                style: const TextStyle(
                  color: Color(0xFFF7C84A),
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$credits Credits',
                    style: TextStyle(
                      color: AppConstants.textPrimary(context),
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '≈ ${credits ~/ 15} images',
                    style: TextStyle(
                      color: AppConstants.textSecondary(context),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            if (isBestValue) ...[
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppConstants.primaryColor,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      context.tr('best_value'),
                      style: const TextStyle(
                        color: CupertinoColors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    price,
                    style: const TextStyle(
                      color: CupertinoColors.systemRed,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ] else
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: CupertinoColors.systemRed,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  price,
                  style: const TextStyle(
                    color: CupertinoColors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────
// Subscription Option (existing)
// ──────────────────────────────────────────────────────────────
class _SubscriptionOption extends StatelessWidget {
  const _SubscriptionOption({
    required this.title,
    required this.price,
    required this.description,
    required this.tag,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String price;
  final String description;
  final String? tag;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected
              ? AppConstants.primarySurface(context)
              : AppConstants.surface(context),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected
                ? AppConstants.primaryColor
                : AppConstants.border(context),
            width: selected ? 2 : 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: AppConstants.primaryColor.withValues(alpha: 0.2),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  )
                ]
              : null,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          color: AppConstants.textPrimary(context),
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (tag != null) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppConstants.primaryColor,
                            borderRadius: BorderRadius.circular(7),
                          ),
                          child: Text(
                            tag!,
                            style: const TextStyle(
                              color: CupertinoColors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    description,
                    style: TextStyle(
                      color: AppConstants.textSecondary(context),
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              price,
              style: TextStyle(
                color: AppConstants.textPrimary(context),
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────
// Credit Purchase Bottom Sheet (for Settings)
// ──────────────────────────────────────────────────────────────
class CreditPurchaseSheet extends ConsumerStatefulWidget {
  const CreditPurchaseSheet({super.key});

  @override
  ConsumerState<CreditPurchaseSheet> createState() =>
      _CreditPurchaseSheetState();
}

class _CreditPurchaseSheetState extends ConsumerState<CreditPurchaseSheet> {
  bool _loading = true;
  bool _processing = false;
  List<Package> _creditPacks = [];

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  int _creditAmount(Package package) {
    final id = package.storeProduct.identifier.toLowerCase();
    final match = RegExp(r'(\d+)').firstMatch(id);
    return match != null ? int.tryParse(match.group(1)!) ?? 0 : 0;
  }

  Future<void> _load() async {
    try {
      if (!RevenueCatService.isConfigured) {
        await RevenueCatService.configure();
      }
      if (!RevenueCatService.isConfigured) {
        if (mounted) setState(() => _loading = false);
        return;
      }

      final offerings = await RevenueCatService.getOfferings();
      if (!mounted) return;

      final List<Package> packs = [];
      final packageSource = offerings.all.values.expand(
        (offering) => offering.availablePackages,
      );
      for (final package in packageSource) {
        if (RevenueCatService.isCreditPack(package)) {
          packs.add(package);
        }
      }

      setState(() {
        _creditPacks = packs;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _purchase(Package package) async {
    if (_processing) return;
    setState(() => _processing = true);

    try {
      await RevenueCatService.purchasePackage(package);
      if (!mounted) return;
      final credits = _creditAmount(package);
      ref.read(creditServiceProvider.notifier).addCredits(credits);
      Navigator.of(context).pop();
      await showCupertinoDialog<void>(
        context: context,
        builder: (ctx) => CupertinoAlertDialog(
          title: Text(context.tr('success')),
          content: Text('$credits ${context.tr('credits_added')}'),
          actions: [
            CupertinoDialogAction(
              isDefaultAction: true,
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(context.tr('ok')),
            ),
          ],
        ),
      );
    } on Exception catch (_) {
      // Purchase cancelled or failed
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        MediaQuery.of(context).padding.bottom + 16,
      ),
      decoration: BoxDecoration(
        color: AppConstants.background(context),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle bar
          Container(
            width: 36,
            height: 5,
            decoration: BoxDecoration(
              color: CupertinoColors.systemGrey3,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFF5A4A16),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  CupertinoIcons.bolt_fill,
                  color: Color(0xFFF7C84A),
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr('buy_extra_credits'),
                    style: TextStyle(
                      color: AppConstants.textPrimary(context),
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    context.tr('get_more_credits_desc'),
                    style: TextStyle(
                      color: AppConstants.textSecondary(context),
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(20),
              child: CupertinoActivityIndicator(),
            )
          else
            for (var i = 0; i < _creditPacks.length; i++) ...[
              if (i > 0) const SizedBox(height: 10),
              _CreditPackOption(
                credits: _creditAmount(_creditPacks[i]),
                price: _creditPacks[i].storeProduct.priceString,
                isBestValue: i == _creditPacks.length - 1,
                onTap: _processing
                    ? null
                    : () => _purchase(_creditPacks[i]),
              ),
            ],
        ],
      ),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({
    required this.icon,
    required this.text,
  });

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AppConstants.primaryColor, size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: AppConstants.textPrimary(context),
            ),
          ),
        ),
      ],
    );
  }
}
