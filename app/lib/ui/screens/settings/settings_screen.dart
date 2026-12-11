import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../components/components.dart';
import '../../format.dart';
import '../../providers.dart';
import '../../theme/clutch_theme.dart';
import 'gmail_consent_sheet.dart';
import 'statement_import_sheet.dart';

/// Profile & settings screen: data freshness, pilot stats summary, app lock,
/// encrypted backup export/import, privacy statement, and "Delete all data".
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _appLock = false;
  bool _hasPin = false;
  bool _screenshotsAllowed = false;
  bool _loadingLock = true;
  bool _togglingLock = false;
  bool _togglingScreenshots = false;
  bool _importingSms = false;
  bool _disconnectingGmail = false;
  String? _lastStatementParam;
  bool _showHelperRestrictedHelp = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(_loadAppLock);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _checkSharedStatement();
  }

  @override
  void didUpdateWidget(covariant SettingsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    _checkSharedStatement();
  }

  void _checkSharedStatement() {
    final statementParam = GoRouter.maybeOf(context) == null
        ? null
        : GoRouterState.of(context).uri.queryParameters['statement'];
    final isNewShare =
        statementParam == 'shared' && _lastStatementParam != 'shared';
    _lastStatementParam = statementParam;
    if (isNewShare) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _showImportStatement(autoStart: true);
      });
    }
  }

  Future<void> _loadAppLock() async {
    try {
      final repo = ref.read(clutchRepositoryProvider);
      final enabled = await repo.appLockEnabled();
      final hasPin = await repo.hasPin();
      final screenshots = await repo.screenshotsAllowed();
      if (!mounted) return;
      setState(() {
        _appLock = enabled;
        _hasPin = hasPin;
        _screenshotsAllowed = screenshots;
        _loadingLock = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingLock = false);
    }
  }

  Future<void> _showPinSettings() async {
    final repo = ref.read(clutchRepositoryProvider);
    final changed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => _PinManageSheet(
        hasPin: _hasPin,
        onVerify: repo.unlockWithPin,
        onSavePin: repo.setPin,
      ),
    );
    if (changed == true && mounted) {
      await _loadAppLock();
    }
  }

  Future<void> _importBankSms() async {
    if (_importingSms) return;
    setState(() => _importingSms = true);
    try {
      final repo = ref.read(clutchRepositoryProvider);
      final access = await repo.requestSmsAccess();
      if (access == SmsAccess.restricted) {
        await repo.openRestrictedSettings();
      } else if (access == SmsAccess.granted) {
        ImportProgress? last;
        await for (final p in repo.importSmsHistory()) {
          last = p;
        }
        if (mounted && last != null) {
          final total = last.totalPayments > 0
              ? last.totalPayments
              : last.transactions;
          final msg = last.transactions > 0
              ? '${last.transactions} new · $total ${total == 1 ? 'payment' : 'payments'} from SMS in total'
              : 'Up to date · $total ${total == 1 ? 'payment' : 'payments'} from SMS';
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(msg)));
        }
      }
    } finally {
      if (mounted) setState(() => _importingSms = false);
    }
  }

  Future<void> _toggleScreenshots(bool next) async {
    if (_togglingScreenshots) return;
    setState(() => _togglingScreenshots = true);
    try {
      await ref.read(clutchRepositoryProvider).setScreenshotsAllowed(next);
      if (!mounted) return;
      setState(() => _screenshotsAllowed = next);
    } finally {
      if (mounted) setState(() => _togglingScreenshots = false);
    }
  }

  Future<void> _toggleAppLock(bool next) async {
    if (_togglingLock) return;
    setState(() => _togglingLock = true);
    try {
      final result = await ref.read(clutchRepositoryProvider).setAppLock(next);
      if (!mounted) return;
      setState(() {
        _appLock = result;
        _togglingLock = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _togglingLock = false);
    }
  }

  Future<void> _showExportBackup() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => _ExportBackupSheet(
        onExport: (pass) =>
            ref.read(clutchRepositoryProvider).exportBackup(pass),
      ),
    );
  }

  Future<void> _showImportBackup() async {
    final imported = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => _ImportBackupSheet(
        onImport: (text, pass) =>
            ref.read(clutchRepositoryProvider).importBackup(text, pass),
      ),
    );
    if (imported == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Backup restored on this device.')),
      );
    }
  }

  Future<void> _showDebugReport() async {
    final report = await ref.read(clutchRepositoryProvider).debugReport();
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (context) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            Space.screen,
            Space.xs,
            Space.screen,
            Space.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text('Debug report', style: context.type.title),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    tooltip: 'Close',
                    icon: const Icon(ClutchIcons.close),
                  ),
                ],
              ),
              Text(
                'Send this to the Clutch team. It has no amounts or card numbers.',
                style: context.type.caption,
              ),
              const SizedBox(height: Space.md),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 200),
                child: SingleChildScrollView(
                  child: SelectableText(report, style: context.type.caption),
                ),
              ),
              const SizedBox(height: Space.lg),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: report));
                    Navigator.of(context).maybePop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Copied debug report.')),
                    );
                  },
                  child: const Text('Copy'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showUnparsedReport() async {
    final report = await ref.read(clutchRepositoryProvider).unparsedSmsReport();
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (context) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            Space.screen,
            Space.xs,
            Space.screen,
            Space.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Unparsed SMS report',
                      style: context.type.title,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    tooltip: 'Close',
                    icon: const Icon(ClutchIcons.close),
                  ),
                ],
              ),
              Text(
                'Digits are masked before sharing so we can add bank templates safely.',
                style: context.type.caption,
              ),
              const SizedBox(height: Space.md),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 200),
                child: SingleChildScrollView(
                  child: SelectableText(
                    report.isEmpty ? 'No unparsed bank SMS found.' : report,
                    style: context.type.caption,
                  ),
                ),
              ),
              const SizedBox(height: Space.lg),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: report.isEmpty
                      ? null
                      : () {
                          Clipboard.setData(ClipboardData(text: report));
                          Navigator.of(context).maybePop();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Copied unparsed SMS report.'),
                            ),
                          );
                        },
                  child: const Text('Copy report'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _connectGmail() async {
    final ok = await showGmailConsentSheet(context, ref);
    if (ok && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Connected Gmail.')));
    }
  }

  Future<void> _disconnectGmail() async {
    if (_disconnectingGmail) return;
    setState(() => _disconnectingGmail = true);
    try {
      await ref.read(clutchRepositoryProvider).disconnectGmail();
      ref.invalidate(dataSourcesProvider);
      ref.invalidate(smallPaymentsNoticeProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Disconnected Gmail. Payments already read stay in Clutch.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _disconnectingGmail = false);
    }
  }

  String _gmailSubtitle(DataSourceStatus sources, DateTime now) {
    if (!sources.gmailConnected) return 'Connect Gmail';
    final syncAt = sources.lastGmailSyncAt;
    if (syncAt == null) return 'Connected';
    final ago = checkedAgo(syncAt, now).replaceFirst('Checked ', '');
    return 'Connected · last read $ago';
  }

  Future<void> _showImportStatement({bool autoStart = false}) async {
    await showBatchStatementImportSheet(context, ref, autoStart: autoStart);
    if (!mounted) return;
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      final uri = GoRouterState.of(context).uri;
      if (uri.queryParameters['statement'] == 'shared') {
        router.replace(uri.path);
      }
    }
  }

  Future<void> _showPilotStats() async {
    final stats = await ref.read(clutchRepositoryProvider).pilotStats();
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (context) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            Space.screen,
            Space.xs,
            Space.screen,
            Space.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text('Pilot stats', style: context.type.title),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    tooltip: 'Close',
                    icon: const Icon(ClutchIcons.close),
                  ),
                ],
              ),
              Text(
                'Counts only. No store names, card numbers, or rupee amounts.',
                style: context.type.caption,
              ),
              const SizedBox(height: Space.md),
              Text(stats.shareText, style: context.type.body),
              const SizedBox(height: Space.lg),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: stats.shareText));
                    Navigator.of(context).maybePop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Copied pilot stats.')),
                    );
                  },
                  child: const Text('Copy stats to share'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDeleteAll() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete all data?'),
        content: const Text(
          'This removes your cards, bank accounts, recorded payments, and preferences from this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete everything'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await ref.read(clutchRepositoryProvider).deleteAllData();
    ref.invalidate(themeModeProvider);
    await _loadAppLock();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('All local data deleted.')));
  }

  @override
  Widget build(BuildContext context) {
    final infoAsync = ref.watch(catalogueInfoProvider);
    final appVersion = ref.watch(appVersionProvider).value;
    final isLite = ref.watch(isLiteBuildProvider).value ?? false;
    final sources =
        ref.watch(dataSourcesProvider).value ?? const DataSourceStatus();
    final helper =
        ref.watch(checkoutHelperProvider).value ?? const CheckoutHelperStatus();
    final themeMode = ref.watch(themeModeProvider);
    final now = ref.watch(clockProvider)();
    final colors = context.colors;
    final type = context.type;
    final smsLabel = switch (sources.sms) {
      SmsAccess.granted =>
        'Connected · ${sources.importedCount} imported'
            '${sources.lastSmsImportAt != null ? ' · ${checkedAgo(sources.lastSmsImportAt!, now)}' : ''}',
      SmsAccess.restricted => 'Restricted · allow in App info first',
      SmsAccess.denied => 'Denied · manual mode active',
      SmsAccess.notAsked => 'Not connected yet · tap to enable',
    };

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.only(top: Space.tight, bottom: Space.xl),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.screen),
            child: Text('Appearance', style: type.section),
          ),
          const SizedBox(height: Space.tight),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.screen),
            child: SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(value: ThemeMode.light, label: Text('Light')),
                ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
                ButtonSegment(value: ThemeMode.system, label: Text('System')),
              ],
              selected: {themeMode},
              onSelectionChanged: (s) =>
                  ref.read(themeModeProvider.notifier).set(s.first),
            ),
          ),
          const SizedBox(height: Space.section),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.screen),
            child: Text('Privacy & security', style: type.section),
          ),
          const SizedBox(height: Space.tight),
          const Divider(),
          SwitchListTile(
            title: const Text('App lock'),
            subtitle: const Text(
              'Require fingerprint, face, or screen lock when opening Clutch',
            ),
            value: _appLock,
            onChanged: _loadingLock || _togglingLock ? null : _toggleAppLock,
          ),
          const Divider(),
          ListTile(
            title: const Text('App PIN'),
            subtitle: Text(
              _hasPin
                  ? 'PIN active · tap to change or remove'
                  : 'Set a 4–6 digit PIN to lock Clutch',
            ),
            trailing: Icon(
              ClutchIcons.chevronRight,
              size: Space.screen,
              color: colors.inkSecondary,
            ),
            onTap: _loadingLock ? null : _showPinSettings,
          ),
          const Divider(),
          SwitchListTile(
            title: const Text('Allow screenshots'),
            subtitle: const Text(
              'Off hides Clutch from screenshots and the recent-apps screen, because every screen shows your money. Turn on to send us screenshots, then off again.',
            ),
            value: _screenshotsAllowed,
            onChanged: _loadingLock || _togglingScreenshots
                ? null
                : _toggleScreenshots,
          ),
          const Divider(),
          ListTile(
            title: const Text('Export encrypted backup'),
            subtitle: const Text(
              'Copy an encrypted text backup protected by your passphrase',
            ),
            trailing: Icon(
              ClutchIcons.chevronRight,
              size: Space.screen,
              color: colors.inkSecondary,
            ),
            onTap: _showExportBackup,
          ),
          const Divider(),
          ListTile(
            title: const Text('Import encrypted backup'),
            subtitle: const Text(
              'Restore cards, accounts, and history from a saved backup',
            ),
            trailing: Icon(
              ClutchIcons.chevronRight,
              size: Space.screen,
              color: colors.inkSecondary,
            ),
            onTap: _showImportBackup,
          ),
          const Divider(),
          const SizedBox(height: Space.section),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.screen),
            child: Text('Data sources', style: type.section),
          ),
          const SizedBox(height: Space.tight),
          const Divider(),
          ListTile(
            title: const Text('Bank SMS import'),
            subtitle: Text(
              isLite
                  ? 'Not in this version (Lite). Install the full APK for automatic tracking'
                  : (_importingSms ? 'Scanning bank SMS…' : smsLabel),
            ),
            trailing: isLite
                ? null
                : _importingSms
                ? const SizedBox(
                    width: Space.screen,
                    height: Space.screen,
                    child: CircularProgressIndicator(strokeWidth: Space.xxs),
                  )
                : Icon(
                    ClutchIcons.chevronRight,
                    size: Space.screen,
                    color: colors.inkSecondary,
                  ),
            onTap: isLite || _importingSms ? null : _importBankSms,
          ),
          const Divider(),
          ListTile(
            title: const Text('Gmail'),
            subtitle: Text(_gmailSubtitle(sources, now)),
            trailing: sources.gmailConnected
                ? TextButton(
                    onPressed: _disconnectingGmail ? null : _disconnectGmail,
                    child: const Text('Disconnect'),
                  )
                : Icon(
                    ClutchIcons.chevronRight,
                    size: Space.screen,
                    color: colors.inkSecondary,
                  ),
            onTap: sources.gmailConnected ? null : _connectGmail,
          ),
          const Divider(),
          if (sources.gmailConnected) ...[
            ListTile(
              title: const Text('Find statements in Gmail'),
              subtitle: const Text(
                'Look for bank statement PDFs in the last 12 months',
              ),
              trailing: Icon(
                ClutchIcons.chevronRight,
                size: Space.screen,
                color: colors.inkSecondary,
              ),
              onTap: () =>
                  showBatchStatementImportSheet(context, ref, fromGmail: true),
            ),
            const Divider(),
          ],
          ListTile(
            title: const Text('Statement PDF import'),
            subtitle: Text(
              sources.statementImports == 0
                  ? 'Import a bank statement PDF to reconcile totals and points'
                  : '${sources.statementImports} statements imported · tap to import another',
            ),
            trailing: Icon(
              ClutchIcons.chevronRight,
              size: Space.screen,
              color: colors.inkSecondary,
            ),
            onTap: _showImportStatement,
          ),
          const Divider(),
          if (!isLite) ...[
            ListTile(
              title: const Text('Unparsed SMS report'),
              subtitle: Text(
                '${sources.unparsedCount} unparsed bank SMS · tap to review and copy',
              ),
              trailing: Icon(
                ClutchIcons.chevronRight,
                size: Space.screen,
                color: colors.inkSecondary,
              ),
              onTap: _showUnparsedReport,
            ),
            const Divider(),
          ],
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Space.screen,
              Space.tight,
              Space.screen,
              0,
            ),
            child: Text(
              'Includes your cards (bank and name), settings and redacted errors. Nothing is sent unless you share it.',
              style: type.caption,
            ),
          ),
          ListTile(
            title: const Text('Share debug report'),
            subtitle: const Text(
              'Send to the Clutch team · no amounts or card numbers. Screenshots help: turn on Allow screenshots first.',
            ),
            trailing: Icon(
              ClutchIcons.chevronRight,
              size: Space.screen,
              color: colors.inkSecondary,
            ),
            onTap: _showDebugReport,
          ),
          const Divider(),
          if (!isLite && helper.available) ...[
            const SizedBox(height: Space.section),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.screen),
              child: Text('Checkout helper', style: type.section),
            ),
            const SizedBox(height: Space.xs),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.screen),
              child: Text(
                'Shows your best card on the payment page of these apps. '
                'Reads only the amount and store on that page; nothing is stored.',
                style: type.caption,
              ),
            ),
            if (!helper.serviceOn) ...[
              const SizedBox(height: Space.tight),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Space.screen),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '1. Tap "Turn on in Android settings"\n'
                      '2. Open Installed apps → Clutch → On',
                      style: type.caption.copyWith(color: colors.ink),
                    ),
                    const SizedBox(height: Space.tight),
                    Wrap(
                      spacing: Space.tight,
                      runSpacing: Space.tight,
                      children: [
                        OutlinedButton(
                          onPressed: () => ref
                              .read(clutchRepositoryProvider)
                              .openAccessibilitySettings(),
                          child: const Text('Turn on in Android settings'),
                        ),
                        TextButton(
                          onPressed: () => setState(
                            () => _showHelperRestrictedHelp =
                                !_showHelperRestrictedHelp,
                          ),
                          child: const Text('Blocked on Android 13+?'),
                        ),
                      ],
                    ),
                    if (_showHelperRestrictedHelp) ...[
                      const SizedBox(height: Space.tight),
                      Text(
                        'On Android 13+ sideloaded APKs: open App info → ⋮ → Allow restricted settings, then return to Accessibility.',
                        style: type.caption,
                      ),
                      const SizedBox(height: Space.xs),
                      TextButton(
                        onPressed: () => ref
                            .read(clutchRepositoryProvider)
                            .openRestrictedSettings(),
                        child: const Text('Open App info'),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            const SizedBox(height: Space.tight),
            const Divider(),
            for (final app in helper.apps) ...[
              SwitchListTile(
                title: Text(app.label),
                value: app.enabled,
                onChanged: (v) => ref
                    .read(clutchRepositoryProvider)
                    .setCheckoutApp(app.packageName, v),
              ),
              const Divider(),
            ],
          ],
          const SizedBox(height: Space.section),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.screen),
            child: Text('Card rules & offers', style: type.section),
          ),
          const SizedBox(height: Space.tight),
          const Divider(),
          ListTile(
            title: const Text('Catalogue version'),
            subtitle: infoAsync.when(
              loading: () => const Text('Checking…'),
              error: (_, _) => const Text('Unavailable'),
              data: (info) =>
                  Text('${info.version} · ${checkedAgo(info.fetchedAt, now)}'),
            ),
          ),
          const Divider(),
          ListTile(
            title: const Text('Share my pilot stats'),
            subtitle: const Text('Copy anonymous usage counts for feedback'),
            trailing: Icon(
              ClutchIcons.chevronRight,
              size: Space.screen,
              color: colors.inkSecondary,
            ),
            onTap: _showPilotStats,
          ),
          const Divider(),
          ListTile(
            title: const Text('Privacy policy'),
            subtitle: const Text(
              'How Clutch keeps your spending on your phone',
            ),
            trailing: Icon(
              ClutchIcons.chevronRight,
              size: Space.screen,
              color: colors.inkSecondary,
            ),
            onTap: () => openBankLink(
              context,
              ref.read(clutchRepositoryProvider),
              // TODO(issue #37): replace with final hosted privacy URL when published.
              Uri.parse(
                'https://github.com/Asha0509/clutch/blob/main/docs/privacy.md',
              ),
            ),
          ),
          const Divider(),
          const SizedBox(height: Space.section),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.screen),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('About', style: type.section),
                const SizedBox(height: Space.item),
                const ClutchBrandTagline(height: 52),
                const SizedBox(height: Space.tight),
                Text(
                  '${appVersion != null && appVersion.isNotEmpty ? 'Version $appVersion' : 'Version 0.1.5'}${isLite ? ' (Lite)' : ''}',
                  style: type.caption,
                ),
                if (isLite) ...[
                  const SizedBox(height: Space.xxs),
                  Text(
                    'Lite build — manual tracking & statement PDF import without SMS or Accessibility permissions.',
                    style: type.caption,
                  ),
                ],
                const SizedBox(height: Space.tight),
                Text(
                  'Clutch never moves money, and never asks for full card numbers, CVV, PIN, or bank logins. Your data stays on this device.',
                  style: type.caption,
                ),
                const SizedBox(height: Space.tight),
                Text(
                  "Clutch is independent and not affiliated with, or endorsed by, any bank, card network or NPCI. Card names belong to their owners. Rules come from banks' public pages; check with your bank before relying on them.",
                  style: type.caption,
                ),
              ],
            ),
          ),
          const SizedBox(height: Space.lg),
          const Divider(),
          ListTile(
            title: Text(
              'Delete all data',
              style: type.bodyStrong.copyWith(color: colors.negative),
            ),
            subtitle: const Text(
              'Remove cards, bank accounts, and payment history',
            ),
            onTap: _confirmDeleteAll,
          ),
          const Divider(),
        ],
      ),
    );
  }
}

class _ExportBackupSheet extends StatefulWidget {
  const _ExportBackupSheet({required this.onExport});

  final Future<String> Function(String passphrase) onExport;

  @override
  State<_ExportBackupSheet> createState() => _ExportBackupSheetState();
}

class _ExportBackupSheetState extends State<_ExportBackupSheet> {
  final TextEditingController _pass1 = TextEditingController();
  final TextEditingController _pass2 = TextEditingController();
  bool _working = false;
  String? _error;
  String? _backupText;

  Future<void> _export() async {
    final p1 = _pass1.text;
    final p2 = _pass2.text;
    if (p1.isEmpty) {
      setState(() => _error = 'Enter a passphrase to encrypt this backup.');
      return;
    }
    if (p1.length < 8) {
      setState(
        () => _error =
            'Use at least 8 characters. A longer phrase (3–4 words) is safer.',
      );
      return;
    }
    if (p1 != p2) {
      setState(() => _error = 'Passphrases do not match.');
      return;
    }
    setState(() {
      _working = true;
      _error = null;
    });
    try {
      final text = await widget.onExport(p1);
      if (!mounted) return;
      setState(() {
        _working = false;
        _backupText = text;
      });
    } on ArgumentError {
      if (!mounted) return;
      setState(() {
        _working = false;
        _error =
            'Use at least 8 characters. A longer phrase (3–4 words) is safer.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _working = false;
        _error = 'Could not create backup. Try again.';
      });
    }
  }

  @override
  void dispose() {
    _pass1.dispose();
    _pass2.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.type;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          Space.screen,
          Space.xs,
          Space.screen,
          MediaQuery.of(context).viewInsets.bottom + Space.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('Export encrypted backup', style: type.title),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  tooltip: 'Close',
                  icon: const Icon(ClutchIcons.close),
                ),
              ],
            ),
            if (_backupText == null) ...[
              Text(
                'Choose a passphrase. You will need it to restore this backup.',
                style: type.caption,
              ),
              const SizedBox(height: Space.md),
              TextField(
                controller: _pass1,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Passphrase',
                  helperText: 'At least 8 characters (3–4 words is safer).',
                ),
              ),
              const SizedBox(height: Space.item),
              TextField(
                controller: _pass2,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Confirm passphrase',
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: Space.tight),
                Text(
                  _error!,
                  style: type.caption.copyWith(color: colors.negative),
                ),
              ],
              const SizedBox(height: Space.lg),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _working ? null : _export,
                  child: _working
                      ? SizedBox(
                          width: Space.screen,
                          height: Space.screen,
                          child: CircularProgressIndicator(
                            strokeWidth: Space.xxs,
                            color: colors.onPrimary,
                          ),
                        )
                      : const Text('Create backup'),
                ),
              ),
            ] else ...[
              Text(
                "Keep this and your passphrase somewhere safe. Clutch can't recover either.",
                style: type.caption.copyWith(color: colors.warning),
              ),
              const SizedBox(height: Space.md),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(Space.md),
                decoration: BoxDecoration(
                  color: colors.surfaceMuted,
                  borderRadius: BorderRadius.circular(Radii.control),
                  border: Border.all(
                    color: colors.hairline,
                    width: Space.hairline,
                  ),
                ),
                child: SelectableText(
                  _backupText!,
                  maxLines: 5,
                  style: type.caption.copyWith(color: colors.ink),
                ),
              ),
              const SizedBox(height: Space.lg),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: _backupText!));
                    Navigator.of(context).maybePop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Backup copied.')),
                    );
                  },
                  child: const Text('Copy backup'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ImportBackupSheet extends StatefulWidget {
  const _ImportBackupSheet({required this.onImport});

  final Future<void> Function(String text, String passphrase) onImport;

  @override
  State<_ImportBackupSheet> createState() => _ImportBackupSheetState();
}

class _ImportBackupSheetState extends State<_ImportBackupSheet> {
  final TextEditingController _backup = TextEditingController();
  final TextEditingController _pass = TextEditingController();
  bool _working = false;
  String? _error;

  Future<void> _confirmAndImport() async {
    final text = _backup.text.trim();
    final pass = _pass.text;
    if (text.isEmpty || pass.isEmpty) {
      setState(() => _error = 'Paste your backup and enter your passphrase.');
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Replace data on this phone?'),
        content: const Text(
          'Importing a backup replaces your cards, bank accounts, and payment history on this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Replace and import'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() {
      _working = true;
      _error = null;
    });
    try {
      await widget.onImport(text, pass);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on FormatException {
      if (!mounted) return;
      setState(() {
        _working = false;
        _error = 'Wrong passphrase or damaged backup';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _working = false;
        _error = 'Could not restore backup. Try again.';
      });
    }
  }

  @override
  void dispose() {
    _backup.dispose();
    _pass.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.type;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          Space.screen,
          Space.xs,
          Space.screen,
          MediaQuery.of(context).viewInsets.bottom + Space.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('Import encrypted backup', style: type.title),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  tooltip: 'Close',
                  icon: const Icon(ClutchIcons.close),
                ),
              ],
            ),
            Text(
              'Paste the clutch-backup-1 text you saved earlier.',
              style: type.caption,
            ),
            const SizedBox(height: Space.md),
            TextField(
              controller: _backup,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Backup text',
                hintText: 'clutch-backup-1:…',
              ),
            ),
            const SizedBox(height: Space.item),
            TextField(
              controller: _pass,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Passphrase'),
            ),
            if (_error != null) ...[
              const SizedBox(height: Space.tight),
              Text(
                _error!,
                style: type.caption.copyWith(color: colors.negative),
              ),
            ],
            const SizedBox(height: Space.lg),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _working ? null : _confirmAndImport,
                child: _working
                    ? SizedBox(
                        width: Space.screen,
                        height: Space.screen,
                        child: CircularProgressIndicator(
                          strokeWidth: Space.xxs,
                          color: colors.onPrimary,
                        ),
                      )
                    : const Text('Import backup'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PinManageSheet extends StatefulWidget {
  const _PinManageSheet({
    required this.hasPin,
    required this.onVerify,
    required this.onSavePin,
  });

  final bool hasPin;
  final Future<bool> Function(String pin) onVerify;
  final Future<void> Function(String? pin) onSavePin;

  @override
  State<_PinManageSheet> createState() => _PinManageSheetState();
}

class _PinManageSheetState extends State<_PinManageSheet> {
  final TextEditingController _current = TextEditingController();
  final TextEditingController _next = TextEditingController();
  final TextEditingController _confirm = TextEditingController();
  bool _working = false;
  String? _error;

  bool _validPin(String pin) =>
      pin.length >= 4 && pin.length <= 6 && RegExp(r'^\d+$').hasMatch(pin);

  Future<void> _save() async {
    final current = _current.text.trim();
    final next = _next.text.trim();
    final confirm = _confirm.text.trim();

    if (widget.hasPin) {
      if (!_validPin(current)) {
        setState(() => _error = 'Enter your current 4–6 digit PIN.');
        return;
      }
    }
    if (!_validPin(next)) {
      setState(() => _error = 'Choose a 4–6 digit PIN.');
      return;
    }
    if (next != confirm) {
      setState(() => _error = 'New PINs do not match.');
      return;
    }

    setState(() {
      _working = true;
      _error = null;
    });
    try {
      if (widget.hasPin) {
        final ok = await widget.onVerify(current);
        if (!mounted) return;
        if (!ok) {
          setState(() {
            _working = false;
            _error = 'Current PIN is incorrect.';
          });
          return;
        }
      }
      await widget.onSavePin(next);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _working = false;
        _error = 'Could not update PIN. Try again.';
      });
    }
  }

  Future<void> _remove() async {
    final current = _current.text.trim();
    if (!_validPin(current)) {
      setState(() => _error = 'Enter your current PIN to remove it.');
      return;
    }
    setState(() {
      _working = true;
      _error = null;
    });
    try {
      final ok = await widget.onVerify(current);
      if (!mounted) return;
      if (!ok) {
        setState(() {
          _working = false;
          _error = 'Current PIN is incorrect.';
        });
        return;
      }
      await widget.onSavePin(null);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _working = false;
        _error = 'Could not remove PIN. Try again.';
      });
    }
  }

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.type;
    final formatters = [
      FilteringTextInputFormatter.digitsOnly,
      LengthLimitingTextInputFormatter(6),
    ];

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          Space.screen,
          Space.xs,
          Space.screen,
          MediaQuery.of(context).viewInsets.bottom + Space.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.hasPin ? 'Change or remove PIN' : 'Set an app PIN',
                    style: type.title,
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  tooltip: 'Close',
                  icon: const Icon(ClutchIcons.close),
                ),
              ],
            ),
            Text(
              'Used as a fallback when biometrics are unavailable.',
              style: type.caption,
            ),
            const SizedBox(height: Space.md),
            if (widget.hasPin) ...[
              TextField(
                controller: _current,
                keyboardType: TextInputType.number,
                obscureText: true,
                inputFormatters: formatters,
                decoration: const InputDecoration(labelText: 'Current PIN'),
              ),
              const SizedBox(height: Space.item),
            ],
            TextField(
              controller: _next,
              keyboardType: TextInputType.number,
              obscureText: true,
              inputFormatters: formatters,
              decoration: const InputDecoration(
                labelText: 'New PIN (4–6 digits)',
              ),
            ),
            const SizedBox(height: Space.item),
            TextField(
              controller: _confirm,
              keyboardType: TextInputType.number,
              obscureText: true,
              inputFormatters: formatters,
              decoration: const InputDecoration(labelText: 'Confirm new PIN'),
            ),
            if (_error != null) ...[
              const SizedBox(height: Space.tight),
              Text(
                _error!,
                style: type.caption.copyWith(color: colors.negative),
              ),
            ],
            const SizedBox(height: Space.lg),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _working ? null : _save,
                child: _working
                    ? SizedBox(
                        width: Space.screen,
                        height: Space.screen,
                        child: CircularProgressIndicator(
                          strokeWidth: Space.xxs,
                          color: colors.onPrimary,
                        ),
                      )
                    : Text(widget.hasPin ? 'Update PIN' : 'Save PIN'),
              ),
            ),
            if (widget.hasPin) ...[
              const SizedBox(height: Space.tight),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: _working ? null : _remove,
                  child: const Text('Remove PIN'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
