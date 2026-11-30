import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/mirror.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/providers.dart';

/// 从任意页面跳转到镜像管理。
Future<void> openMirrorsPage(BuildContext context) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (BuildContext context) => const MirrorsPage(),
    ),
  );
}

class MirrorsPage extends ConsumerWidget {
  const MirrorsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final MirrorsState state = ref.watch(mirrorsProvider);
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final MirrorsNotifier notifier = ref.read(mirrorsProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.mirrorsTitle),
        actions: <Widget>[
          IconButton(
            tooltip: l10n.mirrorRefresh,
            icon: state.probing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh_rounded),
            onPressed: state.probing ? null : notifier.refresh,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: Text(l10n.mirrorAdd),
      ),
      body: ReorderableListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
        itemCount: state.mirrors.length,
        onReorder: (int oldIndex, int newIndex) {
          final List<Mirror> ordered = List<Mirror>.from(state.mirrors);
          if (newIndex > oldIndex) newIndex -= 1;
          final Mirror item = ordered.removeAt(oldIndex);
          ordered.insert(newIndex, item);
          notifier.reorder(ordered);
        },
        itemBuilder: (BuildContext context, int index) {
          final Mirror mirror = state.mirrors[index];
          final bool isBest = state.best?.id == mirror.id;
          return Padding(
            key: ValueKey<String>(mirror.id),
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
                child: Row(
                  children: <Widget>[
                    ReorderableDragStartListener(
                      index: index,
                      child: Icon(
                        Icons.drag_indicator_rounded,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Flexible(
                                child: Text(
                                  mirror.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleSmall,
                                ),
                              ),
                              if (isBest) ...<Widget>[
                                const SizedBox(width: 6),
                                Icon(
                                  Icons.bolt_rounded,
                                  size: 16,
                                  color: theme.colorScheme.primary,
                                ),
                              ],
                              if (mirror.builtIn) ...<Widget>[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color:
                                        theme.colorScheme.surfaceContainerHigh,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    l10n.mirrorBuiltin,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      fontSize: 10,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            mirror.prefix,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall,
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: <Widget>[
                              _LatencyBadge(
                                latencyMs: mirror.latencyMs,
                                available: mirror.available,
                                unavailableText: l10n.mirrorUnavailable,
                                probing: state.probing,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit_rounded, size: 20),
                      onPressed: () => _edit(context, ref, mirror: mirror),
                    ),
                    if (!mirror.builtIn)
                      IconButton(
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          size: 20,
                        ),
                        onPressed: () => _remove(context, ref, mirror),
                      ),
                    Switch.adaptive(
                      value: mirror.enabled,
                      onChanged: (bool value) =>
                          notifier.toggle(mirror.id, value),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _remove(
    BuildContext context,
    WidgetRef ref,
    Mirror mirror,
  ) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: Text(l10n.mirrorDelete),
        content: Text(l10n.mirrorDeleteConfirm(mirror.name)),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed ?? false) {
      await ref.read(mirrorsProvider.notifier).remove(mirror.id);
    }
  }

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref, {
    Mirror? mirror,
  }) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final TextEditingController nameController = TextEditingController(
      text: mirror?.name ?? '',
    );
    final TextEditingController prefixController = TextEditingController(
      text: mirror?.prefix ?? 'https://',
    );
    final String? error = await showDialog<String>(
      context: context,
      builder: (BuildContext context) {
        String? nameError;
        String? prefixError;
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setState) {
            return AlertDialog(
              title: Text(mirror == null ? l10n.mirrorAdd : l10n.mirrorEdit),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  TextField(
                    controller: nameController,
                    decoration: InputDecoration(
                      labelText: l10n.mirrorName,
                      errorText: nameError,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: prefixController,
                    decoration: InputDecoration(
                      labelText: l10n.mirrorPrefix,
                      errorText: prefixError,
                    ),
                  ),
                ],
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(l10n.cancel),
                ),
                FilledButton(
                  onPressed: () {
                    final String name = nameController.text.trim();
                    String prefix = prefixController.text.trim();
                    if (name.isEmpty) {
                      setState(() => nameError = l10n.nameRequired);
                      return;
                    }
                    if (!prefix.startsWith('http://') &&
                        !prefix.startsWith('https://')) {
                      setState(() => prefixError = l10n.prefixInvalid);
                      return;
                    }
                    if (!prefix.endsWith('/')) prefix = '$prefix/';
                    Navigator.pop(context, '${name}\u0000$prefix');
                  },
                  child: Text(l10n.save),
                ),
              ],
            );
          },
        );
      },
    );
    nameController.dispose();
    prefixController.dispose();
    if (error == null) return;
    final List<String> parts = error.split('\u0000');
    final String name = parts[0];
    final String prefix = parts.length > 1 ? parts[1] : '';
    final MirrorsNotifier notifier = ref.read(mirrorsProvider.notifier);
    if (mirror == null) {
      final String id = ref.read(mirrorRepositoryProvider).newId();
      await notifier.add(
        Mirror(
          id: id,
          name: name,
          prefix: prefix,
          order: ref.read(mirrorsProvider).mirrors.length,
        ),
      );
    } else {
      await notifier.updateMirror(mirror.copyWith(name: name, prefix: prefix));
    }
  }
}

class _LatencyBadge extends StatelessWidget {
  const _LatencyBadge({
    required this.latencyMs,
    required this.available,
    required this.unavailableText,
    required this.probing,
  });

  final int? latencyMs;
  final bool? available;
  final String unavailableText;
  final bool probing;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool ok = available != false && latencyMs != null;
    final Color color = available == false
        ? theme.colorScheme.error
        : (ok ? const Color(0xFF16A34A) : theme.colorScheme.onSurfaceVariant);
    final String text = available == false
        ? unavailableText
        : (latencyMs == null ? (probing ? '…' : '—') : '$latencyMs ms');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            text,
            style: theme.textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
