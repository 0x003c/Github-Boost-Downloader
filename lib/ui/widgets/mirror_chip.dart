import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/formatters.dart';
import '../../data/models/mirror.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/providers.dart';

/// 主页顶部的镜像状态胶囊：显示当前最优镜像与延迟，可点击重新探测。
///
/// [dense] 用于上划后的紧凑标题栏：隐藏延迟徽标、压缩内边距与字号。
class MirrorChip extends ConsumerWidget {
  const MirrorChip({super.key, this.dense = false});

  final bool dense;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final MirrorsState state = ref.watch(mirrorsProvider);
    final ThemeData theme = Theme.of(context);
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Mirror? best = state.best;
    final double iconSize = dense ? 14 : 18;

    return Material(
      color: theme.colorScheme.surfaceContainerLow,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: state.probing ? null : () => ref.read(mirrorsProvider.notifier).refresh(),
        child: Padding(
          padding: dense
              ? const EdgeInsets.fromLTRB(10, 5, 6, 5)
              : const EdgeInsets.fromLTRB(14, 9, 10, 9),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              state.probing
                  ? SizedBox(
                      width: iconSize,
                      height: iconSize,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: theme.colorScheme.primary,
                      ),
                    )
                  : Icon(
                      Icons.bolt_rounded,
                      size: iconSize,
                      color: theme.colorScheme.primary,
                    ),
              SizedBox(width: dense ? 5 : 8),
              Flexible(
                child: Text(
                  state.probing
                      ? l10n.mirrorProbing
                      : (best?.name ?? l10n.mirrorNone),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: dense
                      ? theme.textTheme.labelMedium
                      : theme.textTheme.labelLarge,
                ),
              ),
              if (!dense && !state.probing && best?.latencyMs != null) ...<Widget>[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    Formatters.probeLatency(
                      best!.latencyMs,
                      unavailable: l10n.mirrorUnavailable,
                    ),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
              SizedBox(width: dense ? 3 : 6),
              Icon(
                Icons.refresh_rounded,
                size: dense ? 14 : 18,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
