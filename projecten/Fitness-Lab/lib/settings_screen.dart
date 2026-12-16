import 'package:flutter/material.dart';

import 'app_localizations.dart';
import 'theme/app_theme.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    required this.locale,
    required this.accent,
    required this.onLocaleChanged,
    required this.onAccentChanged,
    required this.biometricLockEnabled,
    required this.onBiometricLockChanged,
    super.key,
  });

  final Locale locale;
  final AppAccent accent;
  final ValueChanged<Locale> onLocaleChanged;
  final ValueChanged<AppAccent> onAccentChanged;
  final bool biometricLockEnabled;
  final ValueChanged<bool> onBiometricLockChanged;

  static const _languages = <(String, Locale)>[
    ('languageArabic', Locale('ar')),
    ('languageEnglish', Locale('en')),
    ('languageDutch', Locale('nl')),
    ('languageGerman', Locale('de')),
    ('languageFrench', Locale('fr')),
    ('languageSpanish', Locale('es')),
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final horizontalPadding =
        MediaQuery.sizeOf(context).width >= 900 ? 38.0 : 20.0;
    return ListView(
      padding:
          EdgeInsets.fromLTRB(horizontalPadding, 26, horizontalPadding, 32),
      children: [
        Text(
          l10n.text('settingsTitle'),
          style: Theme.of(context)
              .textTheme
              .headlineMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 7),
        Text(l10n.text('settingsDescription'),
            style: const TextStyle(color: AppColors.muted, height: 1.5)),
        const SizedBox(height: 24),
        _SectionCard(
          title: l10n.text('languageLabel'),
          description: l10n.text('languageDescription'),
          child: RadioGroup<Locale>(
            groupValue: locale,
            onChanged: (selected) {
              if (selected != null) onLocaleChanged(selected);
            },
            child: Column(
              children: [
                for (final (key, language) in _languages)
                  RadioListTile<Locale>(
                    value: language,
                    title: Text(l10n.text(key)),
                    activeColor: Theme.of(context).colorScheme.primary,
                    contentPadding: EdgeInsets.zero,
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        _SectionCard(
          title: l10n.text('accentLabel'),
          description: l10n.text('accentDescription'),
          child: Row(
            children: [
              Expanded(
                child: _AccentOption(
                  title: l10n.text('accentGold'),
                  color: AppColors.gold,
                  selected: accent == AppAccent.gold,
                  onTap: () => onAccentChanged(AppAccent.gold),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _AccentOption(
                  title: l10n.text('accentTeal'),
                  color: AppColors.softTeal,
                  selected: accent == AppAccent.teal,
                  onTap: () => onAccentChanged(AppAccent.teal),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _SectionCard(
          title: l10n.text('biometricLock'),
          description: l10n.text('biometricLockDescription'),
          child: SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            value: biometricLockEnabled,
            onChanged: onBiometricLockChanged,
            secondary: const Icon(Icons.fingerprint_rounded),
            title: Text(l10n.text('biometricLock')),
          ),
        ),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.description,
    required this.child,
  });

  final String title;
  final String description;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style:
                  const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
          const SizedBox(height: 5),
          Text(description,
              style: const TextStyle(color: AppColors.muted, fontSize: 12)),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _AccentOption extends StatelessWidget {
  const _AccentOption({
    required this.title,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: title,
      child: Material(
        color: AppColors.surfaceRaised,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 15),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected ? color : AppColors.line,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 17,
                  height: 17,
                  decoration:
                      BoxDecoration(color: color, shape: BoxShape.circle),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                ),
                if (selected)
                  Icon(Icons.check_circle_rounded, color: color, size: 18),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
