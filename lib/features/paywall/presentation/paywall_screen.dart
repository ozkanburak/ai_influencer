import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/billing/credit_service.dart';
import '../../../core/billing/revenuecat_service.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/widgets/gradient_button.dart';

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

  String _packagePrice(Package? package) {
    return package?.storeProduct.priceString ?? '—';
  }

  /// Aylık planın kredi başına haftalığa göre ne kadar ucuz olduğu (%).
  int? _monthlySavingPercent(Package? monthly, Package? weekly) {
    if (monthly == null || weekly == null) return null;
    final m = monthly.storeProduct.price / _monthlyCredits;
    final w = weekly.storeProduct.price / _weeklyCredits;
    if (w <= 0 || m >= w) return null;
    return ((1 - m / w) * 100).round();
  }

  static const int _monthlyCredits = 660;
  static const int _weeklyCredits = 150;

  /// En ucuz fotoğraf (Düşük kalite) kaç kredi.
  static const int _cheapestPhotoCost = 15;

  Future<void> _openLink(String url) async {
    final uri = Uri.parse(url);
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  // ── Build ────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final monthly = _monthlyPackage();
    final weekly = _weeklyPackage();
    final creditPacks = _creditPackages;
    final saving = _monthlySavingPercent(monthly, weekly);
    final size = MediaQuery.sizeOf(context);
    final topInset = MediaQuery.paddingOf(context).top;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: CupertinoPageScaffold(
        backgroundColor: AppConstants.immersiveBackground,
        child: Stack(
          children: [
            // Üst görsel, koyu zemine yumuşak geçiş
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: size.height * 0.30,
              child: ShaderMask(
                shaderCallback: (rect) => const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [CupertinoColors.white, Color(0x00FFFFFF)],
                  stops: [0.55, 1.0],
                ).createShader(rect),
                blendMode: BlendMode.dstIn,
                child: Image.asset(
                  'assets/images/onboarding_1.png',
                  fit: BoxFit.cover,
                  alignment: const Alignment(0, -0.4),
                ),
              ),
            ),
            Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      20,
                      size.height * 0.30 - 92,
                      20,
                      16,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _proBadge(),
                        const SizedBox(height: 10),
                        Text(
                          context.tr('pw_title'),
                          style: const TextStyle(
                            color: CupertinoColors.white,
                            fontSize: 28,
                            height: 1.12,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.8,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          context.tr('pw_subtitle'),
                          style: TextStyle(
                            color: CupertinoColors.white.withValues(
                              alpha: 0.68,
                            ),
                            fontSize: 15.5,
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: 14),
                        _benefits(),
                        const SizedBox(height: 14),
                        _tabs(),
                        const SizedBox(height: 14),
                        if (_billingError != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Text(
                              _billingError!,
                              style: const TextStyle(
                                color: CupertinoColors.systemRed,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        if (_tabIndex == 0) ...[
                          _PlanCard(
                            title: context.tr('monthly_plan'),
                            price: _packagePrice(monthly),
                            period: context.tr('month'),
                            detail: context
                                .tr('pw_plan_detail')
                                .replaceAll('{credits}', '$_monthlyCredits')
                                .replaceAll(
                                  '{photos}',
                                  '${_monthlyCredits ~/ _cheapestPhotoCost}',
                                ),
                            badge: saving != null
                                ? context
                                      .tr('pw_saving')
                                      .replaceAll('{percent}', '$saving')
                                : context.tr('best_value'),
                            selected:
                                monthly != null &&
                                _selectedPackage?.identifier ==
                                    monthly.identifier,
                            onTap: monthly == null
                                ? null
                                : () =>
                                      setState(() => _selectedPackage = monthly),
                          ),
                          const SizedBox(height: 10),
                          _PlanCard(
                            title: context.tr('weekly'),
                            price: _packagePrice(weekly),
                            period: context.tr('week'),
                            detail: context
                                .tr('pw_plan_detail')
                                .replaceAll('{credits}', '$_weeklyCredits')
                                .replaceAll(
                                  '{photos}',
                                  '${_weeklyCredits ~/ _cheapestPhotoCost}',
                                ),
                            selected:
                                weekly != null &&
                                _selectedPackage?.identifier ==
                                    weekly.identifier,
                            onTap: weekly == null
                                ? null
                                : () =>
                                      setState(() => _selectedPackage = weekly),
                          ),
                        ] else ...[
                          for (var i = 0; i < creditPacks.length; i++) ...[
                            if (i > 0) const SizedBox(height: 10),
                            _CreditCard(
                              credits: _creditAmount(creditPacks[i]),
                              price: creditPacks[i].storeProduct.priceString,
                              photos:
                                  _creditAmount(creditPacks[i]) ~/
                                  _cheapestPhotoCost,
                              highlight: i == creditPacks.length - 1,
                              onTap: _processing
                                  ? null
                                  : () => _purchaseCreditPackage(
                                      creditPacks[i],
                                    ),
                            ),
                          ],
                          if (creditPacks.isEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 24,
                              ),
                              child: Center(
                                child: _loadingBilling
                                    ? const CupertinoActivityIndicator(
                                        color: CupertinoColors.white,
                                      )
                                    : Text(
                                        context.tr('no_credit_packs'),
                                        style: TextStyle(
                                          color: CupertinoColors.white
                                              .withValues(alpha: 0.6),
                                        ),
                                      ),
                              ),
                            ),
                        ],
                      ],
                    ),
                  ),
                ),
                _bottomBar(),
              ],
            ),
            // Kapat
            Positioned(
              top: topInset + 8,
              right: 16,
              child: GestureDetector(
                onTap: _closePaywall,
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: CupertinoColors.black.withValues(alpha: 0.45),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    CupertinoIcons.xmark,
                    color: CupertinoColors.white,
                    size: 16,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _proBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        gradient: AppConstants.accentGradient,
        borderRadius: BorderRadius.circular(999),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(CupertinoIcons.star_fill, color: CupertinoColors.white, size: 12),
          SizedBox(width: 5),
          Text(
            'PRO',
            style: TextStyle(
              color: CupertinoColors.white,
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _benefits() {
    final items = [
      (CupertinoIcons.bolt_fill, context.tr('pw_benefit_credits')),
      (CupertinoIcons.videocam_fill, context.tr('pw_benefit_video')),
      (CupertinoIcons.sparkles, context.tr('pw_benefit_quality')),
      (CupertinoIcons.square_grid_2x2_fill, context.tr('pw_benefit_library')),
    ];
    Widget cell((IconData, String) item) {
      final (icon, text) = item;
      return Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppConstants.immersiveSurface,
          borderRadius: BorderRadius.circular(AppConstants.radiusS),
          border: Border.all(color: AppConstants.immersiveBorder),
        ),
        child: Row(
          children: [
            Icon(icon, size: 16, color: const Color(0xFFC9B8FF)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                text,
                maxLines: 2,
                style: const TextStyle(
                  color: CupertinoColors.white,
                  fontSize: 12.5,
                  height: 1.2,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        Row(
          children: [
            Expanded(child: cell(items[0])),
            const SizedBox(width: 8),
            Expanded(child: cell(items[1])),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(child: cell(items[2])),
            const SizedBox(width: 8),
            Expanded(child: cell(items[3])),
          ],
        ),
      ],
    );
  }

  Widget _tabs() {
    Widget tab(int index, String label) {
      final selected = _tabIndex == index;
      return Expanded(
        child: GestureDetector(
          onTap: () => setState(() => _tabIndex = index),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? CupertinoColors.white : null,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              label,
              style: TextStyle(
                color: selected
                    ? AppConstants.immersiveBackground
                    : CupertinoColors.white.withValues(alpha: 0.7),
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppConstants.immersiveSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppConstants.immersiveBorder),
      ),
      child: Row(
        children: [
          tab(0, context.tr('subscriptions')),
          tab(1, context.tr('buy_credits')),
        ],
      ),
    );
  }

  Widget _bottomBar() {
    final linkStyle = TextStyle(
      color: CupertinoColors.white.withValues(alpha: 0.5),
      fontSize: 11,
      fontWeight: FontWeight.w500,
    );
    Widget link(String label, VoidCallback? onTap) => GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: Text(label, style: linkStyle),
      ),
    );
    Widget dot() => Text('·', style: linkStyle);

    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        MediaQuery.paddingOf(context).bottom + 6,
      ),
      decoration: const BoxDecoration(
        color: AppConstants.immersiveBackground,
        border: Border(
          top: BorderSide(color: AppConstants.immersiveBorder, width: 0.5),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_tabIndex == 0) ...[
            GradientButton(
              label: _loadingBilling
                  ? '…'
                  : context.tr('start_my_subscription'),
              trailingIcon: CupertinoIcons.arrow_right,
              loading: _processing,
              onPressed: _loadingBilling || _selectedPackage == null
                  ? null
                  : _purchaseSelectedPackage,
            ),
            const SizedBox(height: 8),
            Text(
              context.tr('pw_autorenew'),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: CupertinoColors.white.withValues(alpha: 0.5),
                fontSize: 11.5,
              ),
            ),
          ],
          const SizedBox(height: 4),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              link(
                context.tr('restore_purchases'),
                _processing ? null : _restorePurchases,
              ),
              dot(),
              link(
                context.tr('terms_of_use'),
                () => _openLink('https://burakozkan.com/instagen_terms.html'),
              ),
              dot(),
              link(
                context.tr('privacy_policy'),
                () => _openLink('https://burakozkan.com/instagen_privacy.html'),
              ),
            ],
          ),
          GestureDetector(
            onTap: _processing ? null : _continueWithoutSubscribing,
            child: Padding(
              padding: const EdgeInsets.only(top: 2, bottom: 4),
              child: Text(
                context.tr('continue_free'),
                style: TextStyle(
                  color: CupertinoColors.white.withValues(alpha: 0.7),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────
// Abonelik planı kartı (v1.1)
// ──────────────────────────────────────────────────────────────
class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.title,
    required this.price,
    required this.period,
    required this.detail,
    required this.selected,
    required this.onTap,
    this.badge,
  });

  final String title;
  final String price;
  final String period;
  final String detail;
  final String? badge;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap == null
          ? null
          : () {
              HapticFeedback.selectionClick();
              onTap!();
            },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          gradient: selected ? AppConstants.accentGradient : null,
          color: selected ? null : AppConstants.immersiveBorder,
          borderRadius: BorderRadius.circular(AppConstants.radiusL),
        ),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          decoration: BoxDecoration(
            color: selected
                ? const Color(0xFF1C1630)
                : AppConstants.immersiveSurface,
            borderRadius: BorderRadius.circular(AppConstants.radiusL - 2),
          ),
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: selected ? AppConstants.accentGradient : null,
                  border: selected
                      ? null
                      : Border.all(
                          color: CupertinoColors.white.withValues(alpha: 0.3),
                          width: 1.5,
                        ),
                ),
                child: selected
                    ? const Icon(
                        CupertinoIcons.checkmark,
                        size: 13,
                        color: CupertinoColors.white,
                      )
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            color: CupertinoColors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (badge != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              gradient: AppConstants.accentGradient,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              badge!,
                              style: const TextStyle(
                                color: CupertinoColors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      detail,
                      style: TextStyle(
                        color: CupertinoColors.white.withValues(alpha: 0.6),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    price,
                    style: const TextStyle(
                      color: CupertinoColors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    '/ $period',
                    style: TextStyle(
                      color: CupertinoColors.white.withValues(alpha: 0.5),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────
// Kredi paketi kartı (paywall Kredi sekmesi, v1.1)
// ──────────────────────────────────────────────────────────────
class _CreditCard extends StatelessWidget {
  const _CreditCard({
    required this.credits,
    required this.price,
    required this.photos,
    required this.highlight,
    required this.onTap,
  });

  final int credits;
  final String price;
  final int photos;
  final bool highlight;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          gradient: highlight ? AppConstants.accentGradient : null,
          color: highlight ? null : AppConstants.immersiveBorder,
          borderRadius: BorderRadius.circular(AppConstants.radiusL),
        ),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppConstants.immersiveSurface,
            borderRadius: BorderRadius.circular(AppConstants.radiusL - 2),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  gradient: AppConstants.accentGradient,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  CupertinoIcons.bolt_fill,
                  color: CupertinoColors.white,
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$credits ${context.tr('credits')}',
                      style: const TextStyle(
                        color: CupertinoColors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      context
                          .tr('pw_credit_detail')
                          .replaceAll('{photos}', '$photos'),
                      style: TextStyle(
                        color: CupertinoColors.white.withValues(alpha: 0.6),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: CupertinoColors.white,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  price,
                  style: const TextStyle(
                    color: AppConstants.immersiveBackground,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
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

