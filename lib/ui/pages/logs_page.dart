import 'package:flutter/material.dart';

import '../../core/utils/logger.dart';
import '../../l10n/generated/app_localizations.dart';

class LogsPage extends StatelessWidget {
  const LogsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.settingsLogs),
        actions: <Widget>[
          IconButton(
            tooltip: l10n.settingsClearLogs,
            icon: const Icon(Icons.delete_sweep_rounded),
            onPressed: log.clear,
          ),
        ],
      ),
      body: ValueListenableBuilder<int>(
        valueListenable: log.revision,
        builder: (BuildContext context, int revision, _) {
          final List<LogEntry> entries = log.entries.reversed.toList();
          if (entries.isEmpty) {
            return Center(
              child: Text(l10n.logsEmpty, style: theme.textTheme.bodyMedium),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: entries.length,
            separatorBuilder: (_, __) => const SizedBox(height: 6),
            itemBuilder: (BuildContext context, int index) {
              final LogEntry entry = entries[index];
              final Color color = switch (entry.level) {
                LogLevel.error => theme.colorScheme.error,
                LogLevel.warn => const Color(0xFFF59E0B),
                LogLevel.info => theme.colorScheme.primary,
                LogLevel.debug => theme.colorScheme.onSurfaceVariant,
              };
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Container(
                      width: 20,
                      height: 20,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        entry.label,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: color,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            entry.message,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${entry.time.hour.toString().padLeft(2, '0')}:'
                            '${entry.time.minute.toString().padLeft(2, '0')}:'
                            '${entry.time.second.toString().padLeft(2, '0')}',
                            style: theme.textTheme.labelSmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
