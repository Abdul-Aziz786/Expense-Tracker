part of '../settings_screen.dart';

class _SettingsAppearanceCard extends StatelessWidget {
  const _SettingsAppearanceCard({
    required this.themeMode,
    required this.currencyCode,
    required this.currencyCodes,
    required this.onThemeModeChanged,
    required this.onCurrencyChanged,
  });

  final ThemeModePreference themeMode;
  final String currencyCode;
  final Iterable<String> currencyCodes;
  final ValueChanged<ThemeModePreference> onThemeModeChanged;
  final ValueChanged<String> onCurrencyChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.palette_outlined,
                    size: 18,
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(child: SectionHeader(title: 'Appearance')),
              ],
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxWidth < 420;
                return SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<ThemeModePreference>(
                    segments: [
                      for (final mode in ThemeModePreference.values)
                        ButtonSegment(
                          value: mode,
                          icon: compact ? null : Icon(mode.icon, size: 16),
                          label: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              mode.label,
                              maxLines: 1,
                              softWrap: false,
                            ),
                          ),
                        ),
                    ],
                    selected: {themeMode},
                    onSelectionChanged: (value) =>
                        onThemeModeChanged(value.first),
                  ),
                );
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: currencyCode,
              decoration: const InputDecoration(
                labelText: 'Display Currency',
                prefixIcon: Icon(Icons.currency_exchange),
              ),
              items: [
                for (final code in currencyCodes)
                  DropdownMenuItem(value: code, child: Text(code)),
              ],
              onChanged: (value) {
                if (value != null) onCurrencyChanged(value);
              },
            ),
          ],
        ),
      ),
    );
  }
}
