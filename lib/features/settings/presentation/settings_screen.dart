import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/app/app_settings.dart';
import '../../../core/billing/credit_service.dart';
import '../../../core/billing/revenuecat_service.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/localization/app_localizations.dart';
import '../../character_creation/presentation/character_state.dart';
import '../../paywall/presentation/paywall_screen.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _loadingBilling = true;
  bool _processingPurchase = false;

  String? _billingError;
  CustomerInfo? _customerInfo;

  @override
  void initState() {
    super.initState();
    Future.microtask(_loadBillingState);
  }

  bool get _isPro => _customerInfo?.entitlements.active.isNotEmpty ?? false;

  String get _appUserId {
    final id = _customerInfo?.originalAppUserId;
    if (id == null || id.isEmpty) {
      final configuredId = RevenueCatService.configuredAppUserId;
      return configuredId.isEmpty ? 'Not available' : configuredId;
    }
    return id;
  }

  Future<void> _loadBillingState() async {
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

      final customerInfo = await RevenueCatService.getCustomerInfo();
      await ref
          .read(creditServiceProvider.notifier)
          .syncSubscriptionCredits(customerInfo);

      if (!mounted) return;
      setState(() {
        _customerInfo = customerInfo;
        _loadingBilling = false;
      });
    } on PlatformException catch (error) {
      if (!mounted) return;
      setState(() {
        _billingError = error.message ?? context.tr('billing_load_failed');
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

  Future<void> _showAlert(String title, String message) {
    return showCupertinoDialog<void>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(context).pop(),
            isDefaultAction: true,
            child: Text(context.tr('ok')),
          ),
        ],
      ),
    );
  }

  Future<void> _upgradeToPro() async {
    if (_processingPurchase) return;
    context.push('/paywall');
  }

  void _showCreditPurchaseSheet() {
    showCupertinoModalPopup<void>(
      context: context,
      builder: (_) => const CreditPurchaseSheet(),
    );
  }

  Future<void> _restorePurchases() async {
    if (_processingPurchase) return;

    if (!RevenueCatService.isConfigured) {
      await _showAlert('RevenueCat', RevenueCatService.missingKeyHint);
      return;
    }

    setState(() => _processingPurchase = true);
    try {
      final restored = await RevenueCatService.restorePurchases();
      await ref
          .read(creditServiceProvider.notifier)
          .syncSubscriptionCredits(restored);
      if (!mounted) return;

      setState(() {
        _customerInfo = restored;
      });

      final hasActiveEntitlement = restored.entitlements.active.isNotEmpty;
      await _showAlert(
        context.tr('restore_completed'),
        hasActiveEntitlement
            ? context.tr('restore_success')
            : context.tr('restore_none'),
      );
    } on PlatformException catch (error) {
      if (!mounted) return;
      await _showAlert(
        context.tr('restore_failed'),
        error.message ?? context.tr('restore_failed'),
      );
    } catch (error) {
      if (!mounted) return;
      await _showAlert(context.tr('restore_failed'), error.toString());
    } finally {
      if (mounted) {
        setState(() => _processingPurchase = false);
      }
    }
  }

  Future<void> _copyUserId() async {
    await Clipboard.setData(ClipboardData(text: _appUserId));
    if (!mounted) return;
    await _showAlert(context.tr('copied'), context.tr('revenuecat_id_copied'));
  }

  Future<void> _pickLanguage() async {
    final settings = ref.read(appSettingsProvider);
    await showCupertinoModalPopup<void>(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: Text(context.tr('language')),
        actions: [
          for (final code in AppSettingsController.supportedLanguageCodes)
            CupertinoActionSheetAction(
              onPressed: () async {
                Navigator.of(context).pop();
                await ref.read(appSettingsProvider.notifier).setLanguage(code);
              },
              isDefaultAction: settings.languageCode == code,
              child: Text(context.l10n.languageName(code)),
            ),
        ],
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.tr('cancel')),
        ),
      ),
    );
  }

  Future<void> _openUrl(String value) async {
    final uri = Uri.tryParse(value);
    if (uri == null) {
      await _showAlert(context.tr('notice'), context.tr('invalid_url'));
      return;
    }

    try {
      // Use platformDefault for mailto and externalApplication for web
      final mode = (uri.scheme == 'http' || uri.scheme == 'https')
          ? LaunchMode.externalApplication
          : LaunchMode.platformDefault;

      final launched = await launchUrl(uri, mode: mode);

      if (!launched && mounted) {
        if (uri.scheme == 'mailto') {
          _showEmailFallback(uri.path);
        } else {
          await _showAlert(
            context.tr('notice'),
            context.tr('could_not_open_link'),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        if (value.startsWith('mailto:')) {
          final email = value.replaceFirst('mailto:', '').split('?').first;
          _showEmailFallback(email);
        } else {
          await _showAlert(
            context.tr('notice'),
            context.tr('could_not_open_link'),
          );
        }
      }
    }
  }

  void _showEmailFallback(String email) {
    showCupertinoDialog(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text(context.tr('help_center')),
        content: Column(
          children: [
            const SizedBox(height: 12),
            Text(
              context.tr('no_email_app_desc'),
              style: const TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
              decoration: BoxDecoration(
                color: AppConstants.elevatedSurface(context),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                email,
                style: TextStyle(
                  color: AppConstants.primaryColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ),
          ],
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(ctx),
            child: Text(context.tr('cancel')),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () {
              Clipboard.setData(ClipboardData(text: email));
              Navigator.pop(ctx);
              _showAlert(context.tr('notice'), context.tr('copied'));
            },
            child: Text(context.tr('copy')),
          ),
        ],
      ),
    );
  }

  Future<void> _showDeleteAllCharactersDialog() async {
    final confirmed = await showCupertinoDialog<bool>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: Text(context.tr('delete_all_characters')),
        content: Text(context.tr('delete_all_characters_confirm')),
        actions: [
          CupertinoDialogAction(
            child: Text(context.tr('cancel')),
            onPressed: () => Navigator.pop(context, false),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            child: Text(context.tr('delete')),
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      ref.read(characterControllerProvider.notifier).deleteAllCharacters();
      context.go('/home');
    }
  }

  // ─────────────────────────────────────────────
  // UI (v1.1)
  // ─────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final credits = ref.watch(creditServiceProvider);

    return CupertinoPageScaffold(
      backgroundColor: AppConstants.background(context),
      child: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr('settings'),
                style: TextStyle(
                  color: AppConstants.textPrimary(context),
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.8,
                ),
              ),
              const SizedBox(height: 16),
              _buildMembershipCard(credits),
              if (_billingError != null) ...[
                const SizedBox(height: 10),
                Text(
                  _billingError!,
                  style: const TextStyle(
                    color: CupertinoColors.systemRed,
                    fontSize: 12,
                  ),
                ),
              ],
              const SizedBox(height: 28),
              _SettingsSection(
                title: context.tr('app_settings'),
                children: [
                  _SettingsRow(
                    icon: CupertinoIcons.globe,
                    iconBackground: const Color(0xFF0A84FF),
                    title: context.tr('language'),
                    trailingText: context.l10n.languageName(
                      settings.languageCode,
                    ),
                    onTap: _pickLanguage,
                  ),
                  _SettingsRow(
                    icon: settings.isDarkMode
                        ? CupertinoIcons.moon_fill
                        : CupertinoIcons.sun_max_fill,
                    iconBackground: const Color(0xFF5E5CE6),
                    title: settings.isDarkMode
                        ? context.tr('dark_mode')
                        : context.tr('light_mode'),
                    trailing: CupertinoSwitch(
                      value: settings.isDarkMode,
                      activeTrackColor: AppConstants.primaryColor,
                      onChanged: (value) => ref
                          .read(appSettingsProvider.notifier)
                          .setDarkMode(value),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              _SettingsSection(
                title: context.tr('support'),
                children: [
                  _SettingsRow(
                    icon: CupertinoIcons.chat_bubble_2_fill,
                    iconBackground: const Color(0xFF30D158),
                    title: context.tr('help_center'),
                    onTap: () => _openUrl(
                      'mailto:masyersoccer20@gmail.com?subject=InstaGen%20Support%20Request',
                    ),
                  ),
                  _SettingsRow(
                    icon: CupertinoIcons.arrow_clockwise,
                    iconBackground: const Color(0xFFFF9F0A),
                    title: context.tr('restore_purchases'),
                    trailing: _processingPurchase
                        ? const CupertinoActivityIndicator()
                        : null,
                    onTap: _processingPurchase ? null : _restorePurchases,
                  ),
                ],
              ),
              const SizedBox(height: 24),
              _SettingsSection(
                title: context.tr('legal'),
                children: [
                  _SettingsRow(
                    icon: CupertinoIcons.lock_shield_fill,
                    iconBackground: const Color(0xFF8E8E93),
                    title: context.tr('privacy_policy'),
                    external: true,
                    onTap: () => _openUrl(
                      'https://burakozkan.com/instagen_privacy.html',
                    ),
                  ),
                  _SettingsRow(
                    icon: CupertinoIcons.doc_text_fill,
                    iconBackground: const Color(0xFF8E8E93),
                    title: context.tr('terms_of_use'),
                    external: true,
                    onTap: () => _openUrl(
                      'https://burakozkan.com/instagen_terms.html',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              _SettingsSection(
                children: [
                  _SettingsRow(
                    icon: CupertinoIcons.trash_fill,
                    iconBackground: const Color(0xFFFF453A),
                    title: context.tr('delete_all_characters'),
                    titleColor: CupertinoColors.systemRed,
                    trailing: const SizedBox.shrink(),
                    onTap: _showDeleteAllCharactersDialog,
                  ),
                ],
              ),
              const SizedBox(height: 32),
              _buildFooter(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMembershipCard(int credits) {
    String? sinceDate;
    if (_isPro) {
      final active = _customerInfo?.entitlements.active;
      if (active != null && active.isNotEmpty) {
        final d = DateTime.tryParse(active.values.first.originalPurchaseDate);
        if (d != null) {
          sinceDate =
              '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';
        }
      }
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppConstants.accentGradient,
        borderRadius: BorderRadius.circular(AppConstants.radiusL),
        boxShadow: [
          BoxShadow(
            color: AppConstants.primaryColor.withValues(alpha: 0.30),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: CupertinoColors.white.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _isPro
                          ? CupertinoIcons.checkmark_seal_fill
                          : CupertinoIcons.star_fill,
                      color: CupertinoColors.white,
                      size: 13,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      _isPro ? context.tr('pro_active') : context.tr('get_pro'),
                      style: const TextStyle(
                        color: CupertinoColors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              if (sinceDate != null)
                Text(
                  sinceDate,
                  style: TextStyle(
                    color: CupertinoColors.white.withValues(alpha: 0.8),
                    fontSize: 13,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$credits',
                style: const TextStyle(
                  color: CupertinoColors.white,
                  fontSize: 44,
                  height: 1,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1.5,
                ),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Text(
                  context.tr('credits_remaining'),
                  style: TextStyle(
                    color: CupertinoColors.white.withValues(alpha: 0.85),
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          if (!_isPro) ...[
            const SizedBox(height: 6),
            Text(
              context.tr('unlock_unlimited'),
              style: TextStyle(
                color: CupertinoColors.white.withValues(alpha: 0.85),
                fontSize: 14,
              ),
            ),
          ],
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _cardButton(
                  label: _isPro
                      ? context.tr('buy_extra_credits')
                      : context.tr('upgrade'),
                  icon: _isPro
                      ? CupertinoIcons.bolt_fill
                      : CupertinoIcons.sparkles,
                  filled: true,
                  loading: _loadingBilling && !_isPro,
                  onTap: _processingPurchase
                      ? null
                      : _isPro
                      ? _showCreditPurchaseSheet
                      : _upgradeToPro,
                ),
              ),
              if (!_isPro) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: _cardButton(
                    label: context.tr('buy_credits'),
                    icon: CupertinoIcons.bolt_fill,
                    filled: false,
                    onTap: _processingPurchase
                        ? null
                        : _showCreditPurchaseSheet,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _cardButton({
    required String label,
    required IconData icon,
    required bool filled,
    required VoidCallback? onTap,
    bool loading = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 46,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: filled
              ? CupertinoColors.white
              : CupertinoColors.white.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(23),
        ),
        child: loading
            ? const CupertinoActivityIndicator()
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    icon,
                    size: 15,
                    color: filled
                        ? AppConstants.primaryColor
                        : CupertinoColors.white,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: filled
                            ? AppConstants.primaryColor
                            : CupertinoColors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildFooter() {
    return Center(
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(44 * 0.2237),
            child: Image.asset(
              'assets/images/app_logo.png',
              width: 44,
              height: 44,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'InstaGen',
            style: TextStyle(
              color: AppConstants.textSecondary(context),
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          GestureDetector(
            onTap: _copyUserId,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    'ID: $_appUserId',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppConstants.textTertiary(context),
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  CupertinoIcons.doc_on_doc,
                  size: 12,
                  color: AppConstants.textTertiary(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              context.tr('ai_disclaimer'),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppConstants.textTertiary(context),
                fontSize: 12,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsSection extends StatelessWidget {
  const _SettingsSection({this.title, required this.children});

  final String? title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title != null)
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              title!.toUpperCase(),
              style: TextStyle(
                color: AppConstants.sectionLabel(context),
                letterSpacing: 0.8,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppConstants.radiusM),
          child: ColoredBox(
            color: AppConstants.surface(context),
            child: Column(
              children: [
                for (var i = 0; i < children.length; i++) ...[
                  children[i],
                  if (i != children.length - 1)
                    Padding(
                      padding: const EdgeInsets.only(left: 60),
                      child: Container(
                        height: 0.5,
                        color: AppConstants.border(context),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.icon,
    required this.iconBackground,
    required this.title,
    this.trailingText,
    this.trailing,
    this.onTap,
    this.titleColor,
    this.external = false,
  });

  final IconData icon;
  final Color iconBackground;
  final String title;
  final String? trailingText;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color? titleColor;
  final bool external;

  @override
  Widget build(BuildContext context) {
    final trailingWidget =
        trailing ??
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (trailingText != null) ...[
              Text(
                trailingText!,
                style: TextStyle(
                  color: AppConstants.textSecondary(context),
                  fontSize: 15,
                ),
              ),
              const SizedBox(width: 6),
            ],
            Icon(
              external
                  ? CupertinoIcons.arrow_up_right
                  : CupertinoIcons.chevron_right,
              color: AppConstants.textTertiary(context),
              size: external ? 14 : 16,
            ),
          ],
        );

    return CupertinoButton(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 0),
      minimumSize: const Size.fromHeight(54),
      pressedOpacity: 0.6,
      onPressed: onTap,
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: iconBackground,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: CupertinoColors.white, size: 18),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: titleColor ?? AppConstants.textPrimary(context),
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          trailingWidget,
        ],
      ),
    );
  }
}
