import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:yolgoz/app/l10n/generated/app_localizations.dart';
import 'package:yolgoz/app/locale_provider.dart';

/// Temporary placeholder home screen for Milestone M0 project setup.
class HomePlaceholderScreen extends ConsumerWidget {
  /// Creates the [HomePlaceholderScreen].
  const HomePlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.appTitle),
        actions: <Widget>[
          TextButton.icon(
            onPressed: () => ref.read(localeProvider.notifier).toggleLocale(),
            icon: const Icon(Icons.language),
            label: Text(l10n.currentLanguageLabel),
            style: TextButton.styleFrom(
              foregroundColor: colors.onSurface,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: <Widget>[
            _HeroHeader(
              badgeText: l10n.setupReadyBadge,
              headline: l10n.homeHeadline,
              subtitle: l10n.homeSubtitle,
            ),
            const SizedBox(height: 20),
            _ModulePreviewCard(
              icon: Icons.map_outlined,
              title: l10n.plannedMapTitle,
              subtitle: l10n.plannedMapSubtitle,
            ),
            const SizedBox(height: 12),
            _ModulePreviewCard(
              icon: Icons.warning_amber_rounded,
              title: l10n.plannedReportTitle,
              subtitle: l10n.plannedReportSubtitle,
            ),
            const SizedBox(height: 12),
            _ModulePreviewCard(
              icon: Icons.sensors,
              title: l10n.plannedDetectionTitle,
              subtitle: l10n.plannedDetectionSubtitle,
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroHeader extends StatelessWidget {
  const _HeroHeader({
    required this.badgeText,
    required this.headline,
    required this.subtitle,
  });

  final String badgeText;
  final String headline;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Chip(
            label: Text(badgeText),
            visualDensity: VisualDensity.compact,
          ),
          const SizedBox(height: 12),
          Text(
            headline,
            style: theme.textTheme.headlineSmall?.copyWith(
              color: colors.onPrimaryContainer,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colors.onPrimaryContainer,
            ),
          ),
        ],
      ),
    );
  }
}

class _ModulePreviewCard extends StatelessWidget {
  const _ModulePreviewCard({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(icon),
        title: Text(title),
        subtitle: Text(subtitle),
      ),
    );
  }
}
