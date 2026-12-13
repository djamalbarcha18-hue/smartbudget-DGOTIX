import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:smartbudget/features/referrals/presentation/invite_rewards_card.dart';
import 'package:smartbudget/features/settings/presentation/optional_features_section.dart';
import 'package:smartbudget/features/settings/presentation/islamic_features_section.dart';
import 'package:smartbudget/features/billing/presentation/upgrade_popup.dart';
import 'package:smartbudget/core/time/clock_sync_controller.dart';
import 'package:smartbudget/core/config/app_config.dart';
import 'package:smartbudget/core/env/app_env.dart';
import 'package:smartbudget/core/l10n/app_lang_context.dart';
import 'package:smartbudget/features/auth/domain/auth_user.dart';
import 'package:smartbudget/features/dashboard/application/dashboard_controller.dart';
import 'package:smartbudget/features/dashboard/presentation/home_card_sheet.dart';
import 'package:smartbudget/features/transactions/domain/category_icon_suggest.dart';
import 'package:smartbudget/core/money/currency.dart';
import 'package:smartbudget/core/money/number_style.dart';
import 'package:smartbudget/core/settings/base_currency_controller.dart';
import 'package:smartbudget/core/settings/number_style_controller.dart';
import 'package:smartbudget/core/theme/theme_controller.dart';
import 'package:smartbudget/core/theme/theme_reveal.dart';
import 'package:smartbudget/core/time/app_clock.dart';
import 'package:smartbudget/design_system/components/currency_flag.dart';
import 'package:smartbudget/design_system/components/ds_button.dart';
import 'package:smartbudget/design_system/components/glass_card.dart';
import 'package:smartbudget/design_system/components/latin_digits_formatter.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_radius.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/backup/application/backup_controller.dart';
import 'package:smartbudget/features/backup/application/backup_export.dart';
import 'package:smartbudget/features/backup/application/backup_status_controller.dart';
import 'package:smartbudget/features/backup/domain/backup_reminder.dart';
import 'package:smartbudget/features/backup/data/file_io.dart';
import 'package:smartbudget/features/sync/application/sync_controller.dart';
import 'package:smartbudget/features/sync/domain/sync_scope.dart';
import 'package:smartbudget/features/auth/application/auth_controller.dart';
import 'package:smartbudget/features/billing/application/entitlement_controller.dart';
import 'package:smartbudget/features/billing/domain/entitlement.dart';
import 'package:smartbudget/features/billing/domain/plan.dart';
import 'package:smartbudget/features/billing/presentation/plan_labels.dart';
import 'package:smartbudget/features/budget/application/budget_controller.dart';
import 'package:smartbudget/features/dev/sample_data_controller.dart';
import 'package:smartbudget/features/exchange_rates/application/rates_controller.dart';
import 'package:smartbudget/features/debts/application/debts_controller.dart';
import 'package:smartbudget/features/goals/application/goals_controller.dart';
import 'package:smartbudget/features/portfolio/application/portfolio_controller.dart';
import 'package:smartbudget/features/account/presentation/delete_account_section.dart';
import 'package:smartbudget/features/app_lock/presentation/app_lock_section.dart';
import 'package:smartbudget/features/install/presentation/install_widgets.dart';
import 'package:smartbudget/features/reminders/data/reminder_notifications.dart';
import 'package:smartbudget/features/reminders/presentation/reminder_section.dart';
import 'package:smartbudget/features/settings/presentation/language_picker.dart';
import 'package:smartbudget/features/offers/application/offers_controller.dart';
import 'package:smartbudget/features/offers/presentation/partner_offer_card.dart';
import 'package:smartbudget/features/settings/presentation/base_currency_change.dart';
import 'package:smartbudget/features/settings/presentation/clock_section.dart';
import 'package:smartbudget/features/transactions/application/category_icon_style.dart';
import 'package:smartbudget/features/transactions/application/category_styles_controller.dart';
import 'package:smartbudget/features/transactions/application/custom_categories_controller.dart';
import 'package:smartbudget/features/transactions/presentation/category_badge.dart';
import 'package:smartbudget/features/transactions/presentation/category_look_picker.dart';
import 'package:smartbudget/features/transactions/application/transactions_controller.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';
import 'package:smartbudget/features/billing/application/feature_gate_provider.dart';
import 'package:smartbudget/features/billing/domain/feature_catalog.dart';
import 'package:smartbudget/features/billing/presentation/upgrade_prompt.dart';
import 'package:smartbudget/features/privacy/presentation/privacy_section.dart';
import 'package:smartbudget/design_system/notifications/app_notify.dart';
import 'package:smartbudget/features/smart_guide/application/smart_guide_controller.dart';

/// Settings, as WhatsApp does it: a short list of areas, each with one line
/// saying what it holds (or its current value), and each opening its own
/// page (`/settings/<area>`). The sections themselves are unchanged; they
/// only live on the page of their area. This screen holds NO financial
/// logic: it wires the per-viewer preference controllers.
enum SettingsArea {
  appearance,
  region,
  categories,
  features,
  reminders,
  security,
  data,
  account,
  help;

  static SettingsArea? byName(String? name) {
    for (final SettingsArea a in values) {
      if (a.name == name) return a;
    }
    return null;
  }
}

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key, this.area});

  /// The area's page; null = the list of areas.
  final SettingsArea? area;

  static String titleOf(AppLocalizations l, SettingsArea a) => switch (a) {
        SettingsArea.appearance => l.settingsAppearance,
        SettingsArea.region => l.setRegionTitle,
        SettingsArea.categories => l.settingsCategories,
        SettingsArea.features => l.settingsFeatures,
        SettingsArea.reminders => l.setRemindersTitle,
        SettingsArea.security => l.setSecurityTitle,
        SettingsArea.data => l.setDataTitle,
        SettingsArea.account => l.setAccountTitle,
        SettingsArea.help => l.setHelpTitle,
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = AppLocalizations.of(context);
    final SettingsArea? a = area;
    if (a == null) return const _SettingsHome();
    final ThemeMode mode = ref.watch(themeModeProvider);
    final String base = ref.watch(baseCurrencyProvider);
    final List<Widget> sections = switch (a) {
      SettingsArea.appearance => <Widget>[
              _SettingsSection(
                icon: Icons.palette_outlined,
                title: l.settingsAppearance,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    _SegmentedRow<ThemeMode>(
                      value: mode,
                      options: <_Segment<ThemeMode>>[
                        _Segment<ThemeMode>(ThemeMode.dark, l.themeDark,
                            Icons.dark_mode_outlined),
                        _Segment<ThemeMode>(ThemeMode.light, l.themeLight,
                            Icons.light_mode_outlined),
                        _Segment<ThemeMode>(ThemeMode.system, l.themeSystem,
                            Icons.brightness_auto_outlined),
                      ],
                      onChanged: (ThemeMode m, BuildContext from) =>
                          ThemeReveal.run(
                              from,
                              to: themeColors(
                                      AppEnv.proThemes
                                          ? ref.read(themeStyleProvider)
                                          : AppThemeStyle.classic,
                                      dark: m == ThemeMode.dark ||
                                          (m == ThemeMode.system &&
                                              MediaQuery.platformBrightnessOf(
                                                      context) ==
                                                  Brightness.dark))
                                  .bgPage,
                              () =>
                                  ref.read(themeModeProvider.notifier).set(m)),
                    ),
                    if (AppEnv.proThemes) ...<Widget>[
                      const SizedBox(height: DsSpacing.lg),
                      _ThemeStylePicker(mode: mode),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: DsSpacing.lg),
              _SettingsSection(
                icon: Icons.dashboard_customize_outlined,
                title: l.homeCustomize,
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: DsButton(
                    label: l.homeCustomize,
                    icon: Icons.tune_rounded,
                    variant: DsButtonVariant.secondary,
                    onPressed: () => HomeCardSheet.show(
                        context,
                        ref.read(dashboardScopeProvider),
                        ref.read(scopedSummaryProvider)),
                  ),
                ),
              ),
            ],
      SettingsArea.region => <Widget>[
              _SettingsSection(
                icon: Icons.translate_outlined,
                title: l.settingsLanguage,
                child: const LanguagePickerField(),
              ),
              const SizedBox(height: DsSpacing.lg),
              _SettingsSection(
                icon: Icons.attach_money_outlined,
                title: l.settingsRegion,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(l.baseCurrency,
                                  style:
                                      Theme.of(context).textTheme.titleSmall),
                            ],
                          ),
                        ),
                        const SizedBox(width: DsSpacing.md),
                        _CurrencyDropdown(
                          value: base,
                          onChanged: (String v) =>
                              changeBaseCurrency(context, ref, v),
                        ),
                      ],
                    ),
                    const SizedBox(height: DsSpacing.lg),
                    const _NumberStyleField(),
                  ],
                ),
              ),
              const SizedBox(height: DsSpacing.lg),
              Consumer(
                builder: (BuildContext context, WidgetRef ref, _) {
                  final ClockStatus s = ref.watch(clockSyncProvider);
                  if (!s.synced ||
                      s.offset.abs() < const Duration(minutes: 1)) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(bottom: DsSpacing.lg),
                    child: _SettingsSection(
                      icon: Icons.schedule_rounded,
                      title: l.settingsTime,
                      child: const ClockSection(),
                    ),
                  );
                },
              ),

            ],
      SettingsArea.categories => <Widget>[
              _SettingsSection(
                icon: Icons.category_outlined,
                title: l.settingsCategories,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Consumer(
                      builder: (BuildContext context, WidgetRef ref, _) =>
                          SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: Text(l.categoryIconsPlain),
                        value: ref.watch(categoryIconsPlainProvider),
                        onChanged: (bool v) => ref
                            .read(categoryIconsPlainProvider.notifier)
                            .set(v),
                      ),
                    ),
                    const SizedBox(height: DsSpacing.lg),
                    _CategoryManager(
                      title: l.customIncomeCategories,
                      type: TransactionType.income,
                    ),
                    const SizedBox(height: DsSpacing.lg),
                    _CategoryManager(
                      title: l.customExpenseCategories,
                      type: TransactionType.expense,
                    ),
                  ],
                ),
              ),
            ],
      SettingsArea.features => <Widget>[
              _SettingsSection(
                icon: Icons.nightlight_round,
                title: l.islamicFeaturesSection,
                child: const IslamicFeaturesSection(),
              ),
              const SizedBox(height: DsSpacing.lg),
              _SettingsSection(
                icon: Icons.tune_rounded,
                title: l.settingsFeatures,
                child: const OptionalFeaturesSection(),
              ),
              const SizedBox(height: DsSpacing.lg),
              if (AppEnv.smartTrip &&
                  AppEnv.partnerOffers &&
                  ref.watch(paidProProvider)) ...<Widget>[
                _SettingsSection(
                  icon: Icons.workspace_premium_outlined,
                  title: l.proSuggestionsTitle,
                  child: const ProSuggestionsSetting(),
                ),
                const SizedBox(height: DsSpacing.lg),
              ],

            ],
      SettingsArea.reminders => <Widget>[
              if (ReminderNotifications.supported) ...<Widget>[
                _SettingsSection(
                  icon: Icons.notifications_active_outlined,
                  title: l.reminderTitle,
                  child: const ReminderSection(),
                ),
                const SizedBox(height: DsSpacing.lg),
              ],
            ],
      SettingsArea.security => <Widget>[
              _SettingsSection(
                icon: Icons.lock_outline_rounded,
                title: l.settingsLock,
                child: const AppLockSection(),
              ),
              const SizedBox(height: DsSpacing.lg),
              _SettingsSection(
                icon: Icons.visibility_off_outlined,
                title: l.settingsPrivacy,
                child: const PrivacySection(),
              ),
            ],
      SettingsArea.data => <Widget>[
              _SettingsSection(
                icon: Icons.backup_outlined,
                title: l.settingsData,
                child: const _BackupSection(),
              ),
              const SizedBox(height: DsSpacing.lg),
              if (AppEnv.hasSupabase) ...<Widget>[
                _SettingsSection(
                  icon: Icons.cloud_sync_outlined,
                  title: l.syncTitle,
                  child: const _SyncSection(),
                ),
                const SizedBox(height: DsSpacing.lg),
              ],

              if (AppEnv.devToolsEnabled) ...<Widget>[
                _SettingsSection(
                  icon: Icons.science_outlined,
                  title: l.settingsDeveloper,
                  child: const _DeveloperSection(),
                ),
                const SizedBox(height: DsSpacing.lg),
              ],
            ],
      SettingsArea.account => <Widget>[
              const InviteRewardsCard(),
              const SizedBox(height: DsSpacing.lg),
              _SettingsSection(
                icon: Icons.manage_accounts_outlined,
                title: l.settingsAccount,
                child: const DeleteAccountSection(),
              ),
            ],
      SettingsArea.help => <Widget>[
              _SettingsSection(
                icon: Icons.explore_outlined,
                title: l.sgTourSettingsTitle,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    DsButton(
                      key: const ValueKey<String>('smart-guide-replay'),
                      label: l.sgTourReplay,
                      icon: Icons.play_circle_outline_rounded,
                      variant: DsButtonVariant.secondary,
                      onPressed: () =>
                          ref.read(smartGuideProvider.notifier).start(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: DsSpacing.lg),
              if (kIsWeb) ...<Widget>[
                _SettingsSection(
                  icon: Icons.install_mobile_rounded,
                  title: l.installSettingsTitle,
                  child: const InstallSection(),
                ),
                const SizedBox(height: DsSpacing.lg),
              ],

              _SettingsSection(
                icon: Icons.info_outline_rounded,
                title: l.settingsAbout,
                child: Column(
                  children: <Widget>[
                    _AboutRow(
                      label: l.aboutAppName,
                      value: '${AppConfig.parentBrand} · ${AppConfig.appName}',
                    ),
                    _AboutRow(label: l.aboutVersion, value: AppConfig.version),
                  ],
                ),
              ),
            ],
    };

    return SingleChildScrollView(
      padding: const EdgeInsets.all(DsSpacing.pageGutter),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // Back to the list, then the area's name.
              Row(
                children: <Widget>[
                  IconButton(
                    tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                    icon: const BackButtonIcon(),
                    onPressed: () => context.go('/settings'),
                  ),
                  const SizedBox(width: DsSpacing.xs),
                  Expanded(
                    child: Text(titleOf(l, a),
                        style: Theme.of(context).textTheme.headlineSmall),
                  ),
                ],
              ),
              const SizedBox(height: DsSpacing.lg),
              ...sections,
            ],
          ),
        ),
      ),
    );
  }
}

/// The list of areas: who you are at the top, then one row per area.
class _SettingsHome extends ConsumerStatefulWidget {
  const _SettingsHome();

  @override
  ConsumerState<_SettingsHome> createState() => _SettingsHomeState();
}

class _SettingsHomeState extends ConsumerState<_SettingsHome> {
  /// Null: not searching; otherwise what is typed.
  String? _query;
  final TextEditingController _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  /// Every setting by its name, with the area it lives in. Names come from
  /// the app's own words, so search works in every language.
  List<(String, SettingsArea)> _index(AppLocalizations l) =>
      <(String, SettingsArea)>[
        for (final String w in <String>[
          l.settingsAppearance,
          l.themeDark,
          l.themeLight,
          l.themeSystem,
          l.homeCustomize,
          if (AppEnv.proThemes) ...<String>[
            l.themeClassic,
            l.themeBeige,
            l.themeSage,
            l.themePomegranate,
            l.themeBlack,
          ],
        ])
          (w, SettingsArea.appearance),
        for (final String w in <String>[
          l.settingsLanguage,
          l.settingsRegion,
          l.baseCurrency,
          l.numberStyleTitle,
          l.settingsTime,
        ])
          (w, SettingsArea.region),
        for (final String w in <String>[
          l.settingsCategories,
          l.customIncomeCategories,
          l.customExpenseCategories,
          l.categoryIconsPlain,
        ])
          (w, SettingsArea.categories),
        for (final String w in <String>[
          l.settingsFeatures,
          l.islamicFeaturesSection,
        ])
          (w, SettingsArea.features),
        if (ReminderNotifications.supported)
          (l.reminderTitle, SettingsArea.reminders),
        for (final String w in <String>[l.settingsLock, l.settingsPrivacy])
          (w, SettingsArea.security),
        for (final String w in <String>[
          l.settingsData,
          if (AppEnv.hasSupabase) l.syncTitle,
          l.backupNow,
          l.exportJson,
          l.importJson,
          l.exportCsv,
        ])
          (w, SettingsArea.data),
        for (final String w in <String>[
          l.settingsAccount,
          l.inviteTitle,
          l.deleteAccount,
        ])
          (w, SettingsArea.account),
        for (final String w in <String>[
          l.sgTourSettingsTitle,
          if (kIsWeb) l.installSettingsTitle,
          l.settingsAbout,
          l.aboutVersion,
        ])
          (w, SettingsArea.help),
      ];

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final ThemeMode mode = ref.watch(themeModeProvider);
    final String base = ref.watch(baseCurrencyProvider);
    final AuthUser? user = ref.watch(authControllerProvider).user;
    final Plan plan = ref.watch(effectivePlanProvider);

    // The current value where it says more than a description.
    final String modeName = switch (mode) {
      ThemeMode.dark => l.themeDark,
      ThemeMode.light => l.themeLight,
      ThemeMode.system => l.themeSystem,
    };
    final String appearanceSub = AppEnv.proThemes
        ? '$modeName · ${_ThemeStylePicker._label(l, ref.watch(themeStyleProvider))}'
        : modeName;

    final List<(SettingsArea, IconData, String)> rows =
        <(SettingsArea, IconData, String)>[
      (SettingsArea.appearance, Icons.palette_outlined, appearanceSub),
      (
        SettingsArea.region,
        Icons.language_rounded,
        '${appLangOf(context).nativeName} · $base'
      ),
      (SettingsArea.categories, Icons.category_outlined, l.setCategoriesSub),
      (SettingsArea.features, Icons.auto_awesome_outlined, l.setFeaturesSub),
      if (ReminderNotifications.supported)
        (
          SettingsArea.reminders,
          Icons.notifications_none_rounded,
          l.reminderTitle
        ),
      (SettingsArea.security, Icons.lock_outline_rounded, l.setSecuritySub),
      (SettingsArea.data, Icons.cloud_outlined, l.setDataSub),
      (SettingsArea.account, Icons.person_outline_rounded, l.setAccountSub),
      (SettingsArea.help, Icons.help_outline_rounded, l.setHelpSub),
    ];

    final String? name = user?.displayName;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(DsSpacing.pageGutter),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // The title and the search, as WhatsApp does: the magnifier
              // turns the title into a search field.
              if (_query == null)
                Row(
                  children: <Widget>[
                    Expanded(
                        child: Text(l.pageSettings, style: t.headlineSmall)),
                    IconButton(
                      key: const ValueKey<String>('settings-search'),
                      tooltip: l.setSearchHint,
                      icon: const Icon(Icons.search_rounded),
                      onPressed: () => setState(() => _query = ''),
                    ),
                  ],
                )
              else
                TextField(
                  controller: _search,
                  autofocus: true,
                  onChanged: (String v) => setState(() => _query = v),
                  decoration: InputDecoration(
                    hintText: l.setSearchHint,
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: IconButton(
                      tooltip: MaterialLocalizations.of(context)
                          .closeButtonTooltip,
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => setState(() {
                        _search.clear();
                        _query = null;
                      }),
                    ),
                    filled: true,
                    fillColor: c.surfaceMuted,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              const SizedBox(height: DsSpacing.lg),
              if ((_query ?? '').trim().isNotEmpty)
                _SearchResults(
                  query: _query!,
                  index: <(String, SettingsArea)>[
                    // The areas themselves, by name and by what they hold.
                    for (final (SettingsArea, IconData, String) r in rows)
                      (SettingsPage.titleOf(l, r.$1), r.$1),
                    ..._index(l),
                  ],
                  icons: <SettingsArea, IconData>{
                    for (final (SettingsArea, IconData, String) r in rows)
                      r.$1: r.$2,
                  },
                )
              else ...<Widget>[
              // Who you are, and your plan: opens the account.
              if (user != null)
                Material(
                  color: c.surface,
                  borderRadius: BorderRadius.circular(18),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => context.go('/settings/account'),
                    child: Padding(
                      padding: const EdgeInsets.all(DsSpacing.lg),
                      child: Row(
                        children: <Widget>[
                          CircleAvatar(
                            radius: 26,
                            backgroundColor: c.brand.withValues(alpha: 0.12),
                            child: Text(
                                ((name ?? user.email).trim().isEmpty
                                        ? '?'
                                        : (name ?? user.email).trim()[0])
                                    .toUpperCase(),
                                style: t.titleLarge?.copyWith(
                                    color: c.brand,
                                    fontWeight: FontWeight.w800)),
                          ),
                          const SizedBox(width: DsSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(name ?? user.email,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: t.titleMedium?.copyWith(
                                        fontWeight: FontWeight.w700)),
                                if (name != null)
                                  Text(user.email,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: t.bodySmall
                                          ?.copyWith(color: c.textMuted)),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 3),
                            decoration: BoxDecoration(
                              color: c.brand.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(planName(l, plan),
                                style: t.labelSmall?.copyWith(
                                    color: c.brand,
                                    fontWeight: FontWeight.w800)),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: DsSpacing.lg),
              Material(
                color: c.surface,
                borderRadius: BorderRadius.circular(18),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: <Widget>[
                    for (int i = 0; i < rows.length; i++) ...<Widget>[
                      if (i > 0)
                        Divider(
                            height: 1,
                            indent: 64,
                            color: c.border),
                      ListTile(
                        key: ValueKey<String>('settings-${rows[i].$1.name}'),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: DsSpacing.lg, vertical: 4),
                        leading: Icon(rows[i].$2, color: c.textMuted),
                        title: Text(SettingsPage.titleOf(l, rows[i].$1),
                            style: t.bodyLarge
                                ?.copyWith(fontWeight: FontWeight.w600)),
                        subtitle: Text(rows[i].$3,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: t.bodySmall?.copyWith(color: c.textMuted)),
                        onTap: () =>
                            context.go('/settings/${rows[i].$1.name}'),
                      ),
                    ],
                  ],
                ),
              ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// What matches the search: each setting with the area it is in; a tap
/// opens that area. Accents, Arabic letter forms and case do not matter.
class _SearchResults extends StatelessWidget {
  const _SearchResults(
      {required this.query, required this.index, required this.icons});
  final String query;
  final List<(String, SettingsArea)> index;
  final Map<SettingsArea, IconData> icons;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final String q = normalizeCategoryWord(query);
    final Set<String> seen = <String>{};
    final List<(String, SettingsArea)> hits = <(String, SettingsArea)>[
      for (final (String, SettingsArea) e in index)
        if (normalizeCategoryWord(e.$1).contains(q) &&
            icons.containsKey(e.$2) &&
            seen.add('${e.$1}|${e.$2.name}'))
          e,
    ];
    if (hits.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: DsSpacing.xl),
        child: Text(l.setSearchNone,
            textAlign: TextAlign.center,
            style: t.bodyMedium?.copyWith(color: c.textMuted)),
      );
    }
    return Material(
      color: c.surface,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: <Widget>[
          for (int i = 0; i < hits.length; i++) ...<Widget>[
            if (i > 0) Divider(height: 1, color: c.border),
            ListTile(
              leading: Icon(icons[hits[i].$2], color: c.textMuted),
              title: Text(hits[i].$1,
                  style: t.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
              subtitle: Text(SettingsPage.titleOf(l, hits[i].$2),
                  style: t.bodySmall?.copyWith(color: c.textMuted)),
              onTap: () => context.go('/settings/${hits[i].$2.name}'),
            ),
          ],
        ],
      ),
    );
  }
}

/// The colours of the light theme: Classic (free), Beige and Sage (Pro),
/// each with a small preview. A Pro theme on the free plan opens the
/// upgrade sheet.
class _ThemeStylePicker extends ConsumerWidget {
  const _ThemeStylePicker({required this.mode});
  final ThemeMode mode;

  static DsColors _preview(AppThemeStyle s) => switch (s) {
        AppThemeStyle.classic => DsColors.light,
        AppThemeStyle.beige => DsColors.beige,
        AppThemeStyle.sage => DsColors.sage,
        AppThemeStyle.pomegranate => DsColors.pomegranate,
        AppThemeStyle.black => DsColors.black,
      };

  static String _label(AppLocalizations l, AppThemeStyle s) => switch (s) {
        AppThemeStyle.classic => l.themeClassic,
        AppThemeStyle.beige => l.themeBeige,
        AppThemeStyle.sage => l.themeSage,
        AppThemeStyle.pomegranate => l.themePomegranate,
        AppThemeStyle.black => l.themeBlack,
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final AppThemeStyle current = ref.watch(themeStyleProvider);

    void choose(AppThemeStyle style, BuildContext from) {
      if (style == current) return;
      final bool pro = style != AppThemeStyle.classic;
      if (pro && !PlanLimits.allow(context, Feature.proThemes)) return;
      final bool dark = style == AppThemeStyle.black ||
          (!pro && Theme.of(context).brightness == Brightness.dark);
      ThemeReveal.run(from, to: themeColors(style, dark: dark).bgPage, () {
        ref.read(themeStyleProvider.notifier).set(style);
        // Black is a dark theme, the other Pro themes are light: show it.
        if (style == AppThemeStyle.black) {
          if (mode != ThemeMode.dark) {
            ref.read(themeModeProvider.notifier).set(ThemeMode.dark);
          }
        } else if (pro && mode != ThemeMode.light) {
          ref.read(themeModeProvider.notifier).set(ThemeMode.light);
        }
      });
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(l.settingsThemeStyle,
            style: t.labelMedium?.copyWith(color: c.textMuted)),
        const SizedBox(height: DsSpacing.sm),
        // One row when there is room, otherwise three per row.
        LayoutBuilder(
          builder: (BuildContext context, BoxConstraints box) {
            final int count = AppThemeStyle.values.length;
            final int cols = box.maxWidth >= 480 ? count : 3;
            final double width =
                (box.maxWidth - DsSpacing.sm * (cols - 1)) / cols;
            return Wrap(
              spacing: DsSpacing.sm,
              runSpacing: DsSpacing.md,
              children: <Widget>[
                for (final AppThemeStyle s in AppThemeStyle.values)
                  SizedBox(
                    width: width,
                    child: _ThemeOption(
                      preview: _preview(s),
                      label: _label(l, s),
                      pro: s != AppThemeStyle.classic,
                      selected: s == current,
                      onTap: (BuildContext from) => choose(s, from),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

/// One theme in the picker: a miniature of its page, card and colours. It
/// dips under the finger; when chosen its frame lights up, the tick springs
/// in and its colours swell gently.
class _ThemeOption extends StatefulWidget {
  const _ThemeOption({
    required this.preview,
    required this.label,
    required this.pro,
    required this.selected,
    required this.onTap,
  });

  final DsColors preview;
  final String label;
  final bool pro;
  final bool selected;
  final ValueChanged<BuildContext> onTap;

  @override
  State<_ThemeOption> createState() => _ThemeOptionState();
}

class _ThemeOptionState extends State<_ThemeOption> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    final DsColors p = widget.preview;
    final bool selected = widget.selected;
    final bool still = MediaQuery.disableAnimationsOf(context);
    Duration d(int ms) => still ? Duration.zero : Duration(milliseconds: ms);

    return Semantics(
      button: true,
      selected: selected,
      label: widget.label,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _down = true),
        onTapUp: (_) => setState(() => _down = false),
        onTapCancel: () => setState(() => _down = false),
        onTap: () => widget.onTap(context),
        child: AnimatedScale(
          scale: _down ? 0.94 : 1,
          duration: d(120),
          curve: Curves.easeOut,
          child: AnimatedContainer(
            duration: d(260),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.all(DsSpacing.sm),
            decoration: BoxDecoration(
              borderRadius: DsRadius.brMd,
              color: selected
                  ? c.brand.withValues(alpha: 0.06)
                  : Colors.transparent,
              border: Border.all(
                  color: selected ? c.brand : c.border,
                  width: selected ? 2 : 1),
              boxShadow: <BoxShadow>[
                if (selected)
                  BoxShadow(
                      color: c.brand.withValues(alpha: 0.18),
                      blurRadius: 12,
                      offset: const Offset(0, 4)),
              ],
            ),
            child: Column(
              children: <Widget>[
                // A miniature: page, card, accent, income and expense; the
                // Pro themes carry the Pro badge in its corner.
                Stack(
                  clipBehavior: Clip.none,
                  children: <Widget>[
                    Container(
                      height: 44,
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: p.bgPage,
                        borderRadius: DsRadius.brSm,
                      ),
                      child: Container(
                        padding: const EdgeInsetsDirectional.symmetric(
                            horizontal: 6),
                        decoration: BoxDecoration(
                          color: p.surface,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: p.border),
                        ),
                        child: Row(
                          children: <Widget>[
                            for (final (int i, Color dot) in <Color>[
                              p.brand,
                              p.income,
                              p.expense,
                            ].indexed) ...<Widget>[
                              // The colours swell a little, in turn, when
                              // chosen.
                              AnimatedScale(
                                scale: selected ? 1.12 : 1,
                                duration: d(260 + 60 * i),
                                curve: Curves.easeOutCubic,
                                child: Container(
                                  width: 9,
                                  height: 9,
                                  decoration: BoxDecoration(
                                      color: dot, shape: BoxShape.circle),
                                ),
                              ),
                              const SizedBox(width: 2),
                            ],
                            const Spacer(),
                            // Gives way first on a narrow phone.
                            Flexible(
                                child: Container(
                                    width: 14, height: 4, color: p.textMuted)),
                          ],
                        ),
                      ),
                    ),
                    // The chosen one is ticked in the other corner, so the
                    // name below keeps its full width.
                    PositionedDirectional(
                      top: -6,
                      start: -6,
                      child: AnimatedScale(
                        scale: selected ? 1 : 0,
                        duration: d(selected ? 420 : 160),
                        curve: selected ? Curves.elasticOut : Curves.easeIn,
                        child: Container(
                          decoration: BoxDecoration(
                              color: c.surface, shape: BoxShape.circle),
                          child: Icon(Icons.check_circle_rounded,
                              size: 20, color: c.brand),
                        ),
                      ),
                    ),
                    if (widget.pro)
                      PositionedDirectional(
                        top: -6,
                        end: -6,
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                              color: c.surface, shape: BoxShape.circle),
                          child: Icon(Icons.workspace_premium_rounded,
                              size: 16, color: c.warning),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: DsSpacing.xs),
                AnimatedDefaultTextStyle(
                  duration: d(200),
                  style: (Theme.of(context).textTheme.bodyMedium ??
                          const TextStyle())
                      .copyWith(
                          color: selected ? c.brand : c.textPrimary,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w400),
                  child: Text(widget.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingsSection extends StatelessWidget {
  const _SettingsSection({
    required this.icon,
    required this.title,
    required this.child,
  });

  final IconData icon;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(icon, size: 18, color: c.brand),
              const SizedBox(width: DsSpacing.sm),
              Text(title, style: Theme.of(context).textTheme.titleMedium),
            ],
          ),
          const SizedBox(height: DsSpacing.lg),
          child,
        ],
      ),
    );
  }
}

class _Segment<T> {
  const _Segment(this.value, this.label, this.icon);
  final T value;
  final String label;
  final IconData? icon;
}

/// A lightweight pill segmented control (wraps on narrow widths).
class _SegmentedRow<T> extends StatelessWidget {
  const _SegmentedRow({
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final T value;
  final List<_Segment<T>> options;

  /// With the tapped chip's context, for effects that start from it.
  final void Function(T value, BuildContext from) onChanged;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    return Wrap(
      spacing: DsSpacing.sm,
      runSpacing: DsSpacing.sm,
      children: <Widget>[
        for (final _Segment<T> opt in options)
          _SegmentChip(
            label: opt.label,
            icon: opt.icon,
            selected: opt.value == value,
            onTap: (BuildContext from) => onChanged(opt.value, from),
            colors: c,
          ),
      ],
    );
  }
}

class _SegmentChip extends StatelessWidget {
  const _SegmentChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    required this.colors,
  });

  final String label;
  final IconData? icon;
  final bool selected;
  final ValueChanged<BuildContext> onTap;
  final DsColors colors;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? colors.brand : colors.surfaceMuted,
      borderRadius: DsRadius.brPill,
      child: InkWell(
        onTap: () => onTap(context),
        borderRadius: DsRadius.brPill,
        child: Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: DsSpacing.lg, vertical: DsSpacing.sm),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (icon != null) ...<Widget>[
                Icon(icon,
                    size: 16,
                    color: selected ? colors.onBrand : colors.textMuted),
                const SizedBox(width: DsSpacing.xs),
              ],
              Text(
                label,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: selected ? colors.onBrand : colors.textPrimary,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AboutRow extends StatelessWidget {
  const _AboutRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: DsSpacing.sm),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(label,
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: c.textMuted)),
          ),
          Text(value, style: Theme.of(context).textTheme.titleSmall),
        ],
      ),
    );
  }
}

/// Developer tools: load deterministic 2026 sample data to test the template.
class _DeveloperSection extends ConsumerStatefulWidget {
  const _DeveloperSection();

  @override
  ConsumerState<_DeveloperSection> createState() => _DeveloperSectionState();
}

class _DeveloperSectionState extends ConsumerState<_DeveloperSection> {
  bool _busy = false;

  Future<void> _loadSample() async {
    final AppLocalizations l = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      final SampleImportResult res =
          await ref.read(sampleDataLoaderProvider).load(year: 2026);
      res.isEmpty
          ? AppNotify.info(l.importEmpty)
          : AppNotify.success(
              l.importDone(res.transactionsAdded, res.budgetsAdded));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _clearSample() async {
    final AppLocalizations l = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      final SampleImportResult res =
          await ref.read(sampleDataLoaderProvider).clear(year: 2026);
      res.isEmpty
          ? AppNotify.info(l.sampleDataNone)
          : AppNotify.success(
              l.sampleDataCleared(res.transactionsAdded, res.budgetsAdded));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(l.sampleDataHint, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: DsSpacing.md),
        Wrap(
          spacing: DsSpacing.sm,
          runSpacing: DsSpacing.sm,
          children: <Widget>[
            DsButton(
              label: l.loadSampleData,
              icon: Icons.auto_awesome_outlined,
              variant: DsButtonVariant.secondary,
              onPressed: _busy ? null : _loadSample,
            ),
            DsButton(
              label: l.clearSampleData,
              icon: Icons.delete_sweep_outlined,
              variant: DsButtonVariant.ghost,
              onPressed: _busy ? null : _clearSample,
            ),
          ],
        ),
        // Plan preview — only in the local demo (no backend, no billing), so
        // paid features can be tried before payments are live. With a backend
        // the server entitlement always wins, so this is never shown there.
        // Hidden during the beta, when every feature is already unlocked.
        if (!AppEnv.hasSupabase && !AppEnv.betaAllAccess) ...<Widget>[
          const SizedBox(height: DsSpacing.lg),
          Text(l.devPlanPreview, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: DsSpacing.xs),
          Text(l.devPlanPreviewHint,
              style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: DsSpacing.sm),
          _SegmentedRow<Plan>(
            value: ref.watch(effectivePlanProvider),
            options: <_Segment<Plan>>[
              for (final Plan p in Plan.values)
                _Segment<Plan>(p, planName(l, p), null),
            ],
            onChanged: (Plan p, _) => ref
                .read(entitlementProvider.notifier)
                .hydrate(Entitlement(
                    plan: p, period: ref.read(entitlementProvider).period)),
          ),
          const SizedBox(height: DsSpacing.sm),
          _SegmentedRow<BillingPeriod>(
            value:
                ref.watch(entitlementProvider).period ?? BillingPeriod.monthly,
            options: <_Segment<BillingPeriod>>[
              _Segment<BillingPeriod>(
                  BillingPeriod.monthly, l.periodMonthly, null),
              _Segment<BillingPeriod>(
                  BillingPeriod.yearly, l.periodYearly, null),
            ],
            onChanged: (BillingPeriod b, _) => ref
                .read(entitlementProvider.notifier)
                .hydrate(ref.read(entitlementProvider).copyWith(period: b)),
          ),
        ],
      ],
    );
  }
}

/// Export a full backup (JSON) or transactions (CSV), and restore from a
/// backup file — all on-device, no server required.
class _BackupSection extends ConsumerStatefulWidget {
  const _BackupSection();

  @override
  ConsumerState<_BackupSection> createState() => _BackupSectionState();
}

class _BackupSectionState extends ConsumerState<_BackupSection> {
  bool _busy = false;

  String _stamp() {
    final DateTime n = AppClock.now();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${n.year}${two(n.month)}${two(n.day)}-${two(n.hour)}${two(n.minute)}';
  }

  Future<void> _exportJson() => exportFullBackup(ref);

  Future<void> _exportCsv() async {
    final BackupService svc = ref.read(backupServiceProvider);
    // BOM so Excel reads UTF-8 (Arabic) correctly.
    await downloadText(
      filename: 'smartbudget-transactions-${_stamp()}.csv',
      text: '﻿${await svc.exportTransactionsCsv()}',
      mime: 'text/csv;charset=utf-8',
    );
  }

  Future<void> _import() async {
    final AppLocalizations l = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      await importBackupFile(ref, l);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    // Watch so the underlying stores stay loaded while this screen is open.
    final int txCount =
        ref.watch(transactionsProvider).valueOrNull?.length ?? 0;
    final int budCount = ref.watch(budgetsProvider).valueOrNull?.length ?? 0;
    final int planCount = (ref.watch(goalsProvider).valueOrNull?.length ?? 0) +
        (ref.watch(debtsProvider).valueOrNull?.length ?? 0) +
        (ref.watch(projectsProvider).valueOrNull?.length ?? 0);
    final bool hasData = txCount > 0 || budCount > 0 || planCount > 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const _DataWhereLine(),
        const SizedBox(height: DsSpacing.sm),
        _LastBackupLine(status: ref.watch(backupStatusProvider)),
        const SizedBox(height: DsSpacing.lg),
        Wrap(
          spacing: DsSpacing.sm,
          runSpacing: DsSpacing.sm,
          children: <Widget>[
            _ActionButton(
              icon: Icons.download_outlined,
              label: l.exportJson,
              onTap: _busy || !hasData ? null : _exportJson,
            ),
            _ActionButton(
              icon: Icons.table_chart_outlined,
              label: l.exportCsv,
              onTap: _busy || txCount == 0 ? null : _exportCsv,
            ),
            _ActionButton(
              icon: Icons.upload_file_outlined,
              label: l.importJson,
              onTap: _busy ? null : _import,
            ),
            _ActionButton(
              icon: Icons.grid_on_outlined,
              label: l.importStatement,
              onTap: _busy ? null : () => context.go('/import'),
            ),
          ],
        ),
        if (!hasData) ...<Widget>[
          const SizedBox(height: DsSpacing.sm),
          Text(l.exportEmpty,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: c.textFaint)),
        ],
      ],
    );
  }
}

/// Where the user's data is kept: on this device and in the account (while
/// sync runs), or on this device only, and what would erase it then.
class _DataWhereLine extends ConsumerWidget {
  const _DataWhereLine();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final bool cloud = ref.watch(syncControllerProvider).phase != SyncPhase.off;
    final Color tint = cloud ? c.income : c.saving;
    return Container(
      padding: const EdgeInsets.all(DsSpacing.md),
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.08),
        borderRadius: DsRadius.brMd,
        border: Border.all(color: tint.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
              cloud
                  ? Icons.cloud_done_outlined
                  : kIsWeb
                      ? Icons.language_rounded
                      : Icons.smartphone_rounded,
              size: 18,
              color: tint),
          const SizedBox(width: DsSpacing.sm),
          Expanded(
            child: Text(
              cloud
                  ? l.dataWhereCloud
                  : kIsWeb
                      ? l.dataWhereBrowser
                      : l.dataWherePhone,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: c.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}

/// "Last backup: 3 days ago" / "Never backed up" under the backup hint.
class _LastBackupLine extends StatelessWidget {
  const _LastBackupLine({required this.status});
  final BackupStatus? status;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final int? days =
        BackupReminder.daysSince(status?.lastBackup, AppClock.now());
    final bool stale = days == null || days >= BackupReminder.everyDays;
    return Row(
      children: <Widget>[
        Icon(stale ? Icons.history_rounded : Icons.verified_outlined,
            size: 15, color: stale ? c.saving : c.income),
        const SizedBox(width: DsSpacing.xs),
        Expanded(
          child: Text(
            days == null
                ? l.backupNever
                : days == 0
                    ? l.backupToday
                    : l.backupDaysAgo(days),
            style: Theme.of(context)
                .textTheme
                .labelMedium
                ?.copyWith(color: stale ? c.saving : c.textMuted),
          ),
        ),
      ],
    );
  }
}

/// Sync a full backup to the signed-in user's account and restore it on any
/// device. Storage is guarded by Supabase RLS (each user sees only their row).
/// Automatic sync with the account (see SyncController): an on/off switch,
/// where it stands, and "Sync now".
class _SyncSection extends ConsumerWidget {
  const _SyncSection();

  static String _fmt(DateTime d) {
    final DateTime x = d.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${x.year}-${two(x.month)}-${two(x.day)} ${two(x.hour)}:${two(x.minute)}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    if (!ref.watch(authControllerProvider).isAuthenticated) {
      return Text(l.cloudBackupSignIn, style: t.bodySmall);
    }
    final bool fullSync =
        ref.watch(featureGateProvider(Feature.cloudSyncFull)).allowed;
    final bool enabled = ref.watch(syncEnabledProvider);
    final SyncStatus status = ref.watch(syncControllerProvider);
    final DateTime? last = status.lastSyncedAt;
    final (IconData icon, Color color, String text) = switch (status.phase) {
      SyncPhase.off => (Icons.cloud_off_outlined, c.textMuted, l.syncOffNote),
      SyncPhase.syncing => (Icons.sync_rounded, c.brand, l.cloudSyncing),
      SyncPhase.offline => (
          Icons.cloud_off_outlined,
          c.textMuted,
          l.syncOfflineNote
        ),
      SyncPhase.error => (
          Icons.sync_problem_outlined,
          c.expense,
          l.syncErrorNote
        ),
      SyncPhase.idle => (
          Icons.cloud_done_outlined,
          last == null ? c.textMuted : c.income,
          last == null ? l.cloudNeverSynced : l.cloudLastSynced(_fmt(last)),
        ),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (!fullSync) ...<Widget>[
          // FREE syncs the basics for the last few months: say so, and what
          // PRO adds, instead of leaving it to be discovered.
          Text(l.syncFreeNote(SyncScope.freeMonths),
              style: t.bodySmall?.copyWith(color: c.textMuted)),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: () => UpgradePopup.show(context),
              child: Text(upgradeLabel(l)),
            ),
          ),
        ],
        const SizedBox(height: DsSpacing.sm),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: Text(l.syncAuto, style: t.titleSmall),
          value: enabled,
          onChanged: (bool v) => ref.read(syncEnabledProvider.notifier).set(v),
        ),
        Row(
          children: <Widget>[
            Icon(icon, size: 16, color: color),
            const SizedBox(width: DsSpacing.sm),
            Expanded(child: Text(text, style: t.labelMedium)),
          ],
        ),
        if (enabled) ...<Widget>[
          const SizedBox(height: DsSpacing.lg),
          Wrap(
            children: <Widget>[
              _ActionButton(
                icon: Icons.sync_rounded,
                label: l.syncNow,
                onTap: status.phase == SyncPhase.syncing
                    ? null
                    : () => ref.read(syncControllerProvider.notifier).syncNow(),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    final bool enabled = onTap != null;
    return Material(
      color: enabled ? c.surfaceMuted : c.surfaceMuted.withValues(alpha: 0.5),
      borderRadius: DsRadius.brMd,
      child: InkWell(
        onTap: onTap,
        borderRadius: DsRadius.brMd,
        child: Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: DsSpacing.lg, vertical: DsSpacing.md),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(icon, size: 18, color: enabled ? c.brand : c.textFaint),
              const SizedBox(width: DsSpacing.sm),
              Text(
                label,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: enabled ? c.textPrimary : c.textFaint,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Add/remove user-defined categories for one [TransactionType].
class _CategoryManager extends ConsumerStatefulWidget {
  const _CategoryManager({required this.title, required this.type});
  final String title;
  final TransactionType type;

  @override
  ConsumerState<_CategoryManager> createState() => _CategoryManagerState();
}

class _CategoryManagerState extends ConsumerState<_CategoryManager> {
  final TextEditingController _ctrl = TextEditingController();

  /// The look the new category gets: picked from its name while typing,
  /// until the user picks one by hand.
  CustomCategoryLook? _look;
  bool _picked = false;

  @override
  void initState() {
    super.initState();
    _ctrl.addListener(_onName);
  }

  void _onName() {
    setState(() {
      if (!_picked) _look = autoCategoryLook(_ctrl.text, widget.type);
    });
  }

  @override
  void dispose() {
    _ctrl.removeListener(_onName);
    _ctrl.dispose();
    super.dispose();
  }

  void _add() {
    final String name = _ctrl.text.trim();
    if (name.isEmpty) return;
    ref.read(customCategoriesProvider.notifier).add(widget.type, name);
    // The look is a PRO extra; a free category keeps the neutral tag.
    saveCategoryLook(ref, widget.type, name, _look);
    _picked = false;
    _ctrl.clear();
  }

  /// A tap on one's own category changes its icon (and, PRO, its colour).
  Future<void> _edit(String name) async {
    final CustomCategoryLook? look = await CategoryLookSheet.show(context,
        type: widget.type,
        look: ref.read(categoryStylesProvider)[
                categoryLookKey(widget.type, name)] ??
            autoCategoryLook(name, widget.type));
    if (look == null || !mounted) return;
    saveCategoryLook(ref, widget.type, name, look);
  }

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    final AppLocalizations l = AppLocalizations.of(context);
    final List<String> items =
        ref.watch(customCategoriesProvider).forType(widget.type);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(widget.title, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: DsSpacing.sm),
        Row(
          children: <Widget>[
            Expanded(
              child: TextField(
                inputFormatters: LatinDigitsFormatter.only,
                controller: _ctrl,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _add(),
                decoration: InputDecoration(
                  isDense: true,
                  hintText: l.addCategoryHint,
                  filled: true,
                  fillColor: c.surfaceMuted,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: DsSpacing.md, vertical: DsSpacing.sm),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: DsRadius.brMd,
                    borderSide: BorderSide(color: c.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: DsRadius.brMd,
                    borderSide: BorderSide(color: c.brand),
                  ),
                ),
              ),
            ),
            const SizedBox(width: DsSpacing.sm),
            Material(
              color: c.brand,
              borderRadius: DsRadius.brMd,
              child: InkWell(
                onTap: _add,
                borderRadius: DsRadius.brMd,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: DsSpacing.lg, vertical: DsSpacing.md),
                  child: Text(l.addCategory,
                      style: Theme.of(context)
                          .textTheme
                          .labelLarge
                          ?.copyWith(color: c.onBrand)),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: DsSpacing.md),
        // Shown once a name is typed: the icon follows the name.
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          alignment: AlignmentDirectional.topStart,
          child: AppEnv.categoryIconPicker && _ctrl.text.trim().isNotEmpty
              ? Padding(
                  padding: const EdgeInsets.only(bottom: DsSpacing.md),
                  child: CategoryLookRow(
                    type: widget.type,
                    name: _ctrl.text,
                    look: _look,
                    onPicked: (CustomCategoryLook l) => setState(() {
                      _look = l;
                      _picked = true;
                    }),
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
        if (items.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: DsSpacing.xs),
            child: Text(l.noCustomCategories,
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: c.textFaint)),
          )
        else
          Wrap(
            spacing: DsSpacing.sm,
            runSpacing: DsSpacing.sm,
            children: <Widget>[
              for (final String name in items)
                InputChip(
                  onPressed: AppEnv.categoryIconPicker
                      ? () => _edit(name)
                      : null,
                  avatar: CategoryBadge(
                      category: name, type: widget.type, size: 24),
                  label: Text(name),
                  backgroundColor: c.surfaceMuted,
                  side: BorderSide(color: c.border),
                  deleteIcon: const Icon(Icons.close_rounded, size: 16),
                  deleteButtonTooltipMessage: l.removeCategory,
                  onDeleted: () {
                    ref
                        .read(customCategoriesProvider.notifier)
                        .remove(widget.type, name);
                    ref
                        .read(categoryStylesProvider.notifier)
                        .remove(widget.type, name);
                  },
                ),
            ],
          ),
      ],
    );
  }
}

/// The three ways of writing amounts, each shown as it looks.
class _NumberStyleField extends ConsumerWidget {
  const _NumberStyleField();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = AppLocalizations.of(context);
    final NumberStyle current = ref.watch(numberStyleProvider);
    final TextTheme t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(l.numberStyleTitle, style: t.titleSmall),
        const SizedBox(height: DsSpacing.sm),
        Wrap(
          spacing: DsSpacing.sm,
          runSpacing: DsSpacing.sm,
          children: <Widget>[
            for (final NumberStyle s in NumberStyle.values)
              ChoiceChip(
                label: Text(s.sample, textDirection: TextDirection.ltr),
                selected: s == current,
                onSelected: (_) =>
                    ref.read(numberStyleProvider.notifier).set(s),
              ),
          ],
        ),
      ],
    );
  }
}

class _CurrencyDropdown extends ConsumerWidget {
  const _CurrencyDropdown({required this.value, required this.onChanged});
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final DsColors c = context.dsColors;
    final List<Currency> currencies = ref.watch(currenciesByStrengthProvider);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: DsSpacing.md),
      decoration: BoxDecoration(
        color: c.surfaceMuted,
        borderRadius: DsRadius.brMd,
        border: Border.all(color: c.border),
      ),
      child: DropdownButton<String>(
        value: value,
        underline: const SizedBox.shrink(),
        dropdownColor: c.bgElevated,
        items: <DropdownMenuItem<String>>[
          for (final Currency cur in currencies)
            DropdownMenuItem<String>(
              value: cur.code,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  CurrencyFlag(cur, width: 22),
                  const SizedBox(width: DsSpacing.sm),
                  Text('${cur.code} · ${cur.symbol}'),
                ],
              ),
            ),
        ],
        onChanged: (String? v) => v == null ? null : onChanged(v),
      ),
    );
  }
}
