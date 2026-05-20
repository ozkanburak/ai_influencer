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

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final credits = ref.watch(creditServiceProvider);

    return CupertinoPageScaffold(
      backgroundColor: AppConstants.background(context),
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _buildTopBar(context),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionLabel(context.tr('account')),
                    _buildProCard(credits),
                    const SizedBox(height: 8),
                    _buildRevenueIdRow(),
                    if (_isPro) ...[
                      const SizedBox(height: 8),
                      _SettingsCard(
                        children: [
                          _SettingsRow(
                            icon: CupertinoIcons.bolt_fill,
                            iconBackground: const Color(0xFF5A4A16),
                            title: context.tr('buy_extra_credits'),
                            subtitle: context.tr('get_more_credits_desc'),
                            onTap: () => _showCreditPurchaseSheet(),
                          ),
                        ],
                      ),
                    ] else ...[
                      const SizedBox(height: 12),
                      _SettingsCard(
                        children: [
                          _SettingsRow(
                            icon: CupertinoIcons.bolt_fill,
                            iconBackground: const Color(0xFF5A4A16),
                            title: context.tr('credits'),
                            trailingText: credits.toString(),
                            onTap: () => _showCreditPurchaseSheet(),
                          ),
                        ],
                      ),
                    ],
                    if (_billingError != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        _billingError!,
                        style: TextStyle(
                          color: CupertinoColors.systemRed.withValues(
                            alpha: 0.95,
                          ),
                          fontSize: 12,
                        ),
                      ),
                    ],
                    const SizedBox(height: 22),
                    _buildSectionLabel(context.tr('app_settings')),
                    _SettingsCard(
                      children: [
                        _SettingsRow(
                          icon: CupertinoIcons.globe,
                          iconBackground: const Color(0xFF11395C),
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
                          iconBackground: const Color(0xFF273246),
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
                        _SettingsRow(
                          icon: CupertinoIcons.trash,
                          iconBackground: CupertinoColors.systemRed.withValues(
                            alpha: 0.2,
                          ),
                          title: context.tr('delete_all_characters'),
                          titleColor: CupertinoColors.systemRed,
                          iconColor: CupertinoColors.systemRed,
                          trailing: const SizedBox.shrink(),
                          onTap: _showDeleteAllCharactersDialog,
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    _buildSectionLabel(context.tr('support')),
                    _SettingsCard(
                      children: [
                        _SettingsRow(
                          icon: CupertinoIcons.question_circle,
                          iconBackground: const Color(0xFF113D33),
                          title: context.tr('help_center'),
                          onTap: () => _openUrl(
                            'mailto:masyersoccer20@gmail.com?subject=InstaGen%20Support%20Request',
                          ),
                        ),
                        _SettingsRow(
                          icon: CupertinoIcons.arrow_clockwise,
                          iconBackground: const Color(0xFF10344F),
                          title: context.tr('restore_purchases'),
                          onTap: _processingPurchase ? null : _restorePurchases,
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    _buildSectionLabel(context.tr('legal')),
                    _SettingsCard(
                      children: [
                        _SettingsRow(
                          icon: CupertinoIcons.doc_text,
                          iconBackground: const Color(0xFF242A3A),
                          title: context.tr('privacy_policy'),
                          trailing: const Icon(
                            CupertinoIcons.arrow_up_right_square,
                            color: CupertinoColors.systemGrey,
                          ),
                          onTap: () => _openUrl(
                            'https://burakozkan.com/instagen_privacy.html',
                          ),
                        ),
                        _SettingsRow(
                          icon: CupertinoIcons.doc_text_fill,
                          iconBackground: const Color(0xFF273246),
                          title: context.tr('terms_of_use'),
                          trailing: const Icon(
                            CupertinoIcons.arrow_up_right_square,
                            color: CupertinoColors.systemGrey,
                          ),
                          onTap: () => _openUrl(
                            'https://burakozkan.com/instagen_terms.html',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 40),
                        child: Text(
                          context.tr('ai_disclaimer'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppConstants.textTertiary(context),
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 48),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
      child: Center(
        child: Text(
          context.tr('settings'),
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppConstants.textPrimary(context),
            fontSize: 36,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _buildSectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          color: AppConstants.sectionLabel(context),
          letterSpacing: 1.8,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildProCard(int credits) {
    String? sinceDate;
    if (_isPro) {
      final active = _customerInfo?.entitlements.active;
      if (active != null && active.isNotEmpty) {
        final entry = active.values.first;
        final purchaseDate = entry.originalPurchaseDate;
        final d = DateTime.tryParse(purchaseDate);
        if (d != null) {
          sinceDate = 'Since ${d.day}/${d.month}/${d.year}';
        }
      }
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppConstants.surface(context),
            AppConstants.elevatedSurface(context),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppConstants.border(context)),
        boxShadow: AppConstants.cardShadow(context),
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppConstants.resolve(
                context,
                AppConstants.warningSurfaceColor,
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              CupertinoIcons.star_fill,
              color: Color(0xFFF7C84A),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isPro ? context.tr('pro_active') : context.tr('get_pro'),
                  style: TextStyle(
                    color: AppConstants.textPrimary(context),
                    fontSize: 20, // Reduced from 24
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  _isPro
                      ? '$credits ${context.tr('credits_remaining')}'
                      : context.tr('unlock_unlimited'),
                  style: TextStyle(
                    color: _isPro
                        ? AppConstants.primaryColor
                        : AppConstants.textSecondary(context),
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
          if (_isPro && sinceDate != null)
            Text(
              sinceDate,
              style: TextStyle(
                color: AppConstants.textSecondary(context),
                fontSize: 13,
              ),
            )
          else
            CupertinoButton(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: AppConstants.primaryColor,
              borderRadius: BorderRadius.circular(14),
              onPressed: _processingPurchase ? null : _upgradeToPro,
              child: _loadingBilling
                  ? const CupertinoActivityIndicator()
                  : Text(
                      context.tr('upgrade'),
                      style: const TextStyle(
                        color: CupertinoColors.white,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.3,
                      ),
                    ),
            ),
        ],
      ),
    );
  }

  Widget _buildRevenueIdRow() {
    return Row(
      children: [
        const Icon(
          CupertinoIcons.person_crop_circle,
          color: CupertinoColors.systemGrey,
          size: 18,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            'ID: $_appUserId',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: AppConstants.textTertiary(context),
              fontSize: 13,
            ),
          ),
        ),
        CupertinoButton(
          minimumSize: Size.zero,
          padding: const EdgeInsets.all(6),
          onPressed: _copyUserId,
          child: Icon(
            CupertinoIcons.doc_on_doc,
            color: AppConstants.textTertiary(context),
            size: 18,
          ),
        ),
      ],
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppConstants.surface(context),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppConstants.border(context)),
        boxShadow: AppConstants.cardShadow(context),
      ),
      child: Column(
        children: [
          for (var index = 0; index < children.length; index++) ...[
            children[index],
            if (index != children.length - 1)
              Container(
                height: 0.4,
                margin: const EdgeInsets.only(left: 84),
                color: AppConstants.border(context),
              ),
          ],
        ],
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  final IconData icon;
  final Color iconBackground;
  final String title;
  final String? subtitle;
  final String? trailingText;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color? titleColor;
  final Color iconColor;

  const _SettingsRow({
    required this.icon,
    required this.iconBackground,
    required this.title,
    this.subtitle,
    this.trailingText,
    this.trailing,
    this.onTap,
    this.titleColor,
    this.iconColor = CupertinoColors.white,
  });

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
              const SizedBox(width: 8),
            ],
            const Icon(
              CupertinoIcons.chevron_right,
              color: CupertinoColors.systemGrey,
              size: 18,
            ),
          ],
        );

    return CupertinoButton(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      onPressed: onTap,
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: iconBackground,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: iconColor),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: titleColor ?? AppConstants.textPrimary(context),
                    fontSize: 18,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: TextStyle(
                      color: AppConstants.textSecondary(context),
                      fontSize: 13,
                    ),
                  ),
                ],
              ],
            ),
          ),
          trailingWidget,
        ],
      ),
    );
  }
}
