import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/app_settings.dart';
import '../data/models/browser_session.dart';
import '../data/models/mirror.dart';
import '../data/repositories/browser_session_repository.dart';
import '../data/repositories/mirror_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../data/repositories/task_repository.dart';
import '../download/download_notifier.dart';
import '../services/github_api_service.dart';
import '../services/mirror_service.dart';
import '../services/update_checker.dart';

/// 由 main() 在启动时覆盖为真实实例。
final Provider<AppSettings> initialSettingsProvider = Provider<AppSettings>(
  (Ref ref) => const AppSettings(),
);

final Provider<SettingsRepository> settingsRepositoryProvider =
    Provider<SettingsRepository>(
      (Ref ref) => throw UnimplementedError('settingsRepository not injected'),
    );

final Provider<TaskRepository> taskRepositoryProvider =
    Provider<TaskRepository>(
      (Ref ref) => throw UnimplementedError('taskRepository not injected'),
    );

final Provider<MirrorRepository> mirrorRepositoryProvider =
    Provider<MirrorRepository>(
      (Ref ref) => throw UnimplementedError('mirrorRepository not injected'),
    );

/// 浏览器会话存储；默认落在内存里，main() 启动时覆盖为 SharedPreferences。
final Provider<BrowserSessionRepository> browserSessionRepositoryProvider =
    Provider<BrowserSessionRepository>(
      (Ref ref) => BrowserSessionRepository.memory(),
    );

/// 启动时读取的浏览器会话，供 BrowserPage 首次构建时同步恢复标签页。
final Provider<BrowserSession> initialBrowserSessionProvider =
    Provider<BrowserSession>((Ref ref) => BrowserSession.empty);

final Provider<MirrorService> mirrorServiceProvider = Provider<MirrorService>(
  (Ref ref) => MirrorService(ref.watch(mirrorRepositoryProvider)),
);

final Provider<GithubApiService> githubApiServiceProvider =
    Provider<GithubApiService>((Ref ref) {
      return GithubApiService(
        readProxy: () => ref.read(settingsProvider).proxy,
        readToken: () => ref.read(settingsProvider).githubToken,
        readTimeout: () => ref.read(settingsProvider).timeout,
      );
    });

final Provider<UpdateChecker> updateCheckerProvider = Provider<UpdateChecker>(
  (Ref ref) => UpdateChecker(ref.watch(githubApiServiceProvider)),
);

final NotifierProvider<SettingsNotifier, AppSettings> settingsProvider =
    NotifierProvider<SettingsNotifier, AppSettings>(SettingsNotifier.new);

final NotifierProvider<MirrorsNotifier, MirrorsState> mirrorsProvider =
    NotifierProvider<MirrorsNotifier, MirrorsState>(MirrorsNotifier.new);

final NotifierProvider<DownloadNotifier, DownloadState> downloadProvider =
    NotifierProvider<DownloadNotifier, DownloadState>(DownloadNotifier.new);

class SettingsNotifier extends Notifier<AppSettings> {
  @override
  AppSettings build() => ref.read(initialSettingsProvider);

  Future<void> update(AppSettings next) async {
    final AppSettings previous = state;
    state = next;
    await ref.read(settingsRepositoryProvider).save(next);
    final bool probeAffected =
        previous.proxy.host != next.proxy.host ||
        previous.proxy.port != next.proxy.port ||
        previous.proxy.type != next.proxy.type ||
        previous.proxy.username != next.proxy.username ||
        previous.proxy.password != next.proxy.password ||
        previous.timeoutSeconds != next.timeoutSeconds ||
        previous.probeConcurrency != next.probeConcurrency;
    if (probeAffected) {
      ref.read(mirrorServiceProvider).invalidateCache();
    }
    // 关闭「退出后保留浏览页面」时立即丢弃已保存的会话，避免残留旧地址。
    if (previous.keepBrowserSession && !next.keepBrowserSession) {
      await ref.read(browserSessionRepositoryProvider).clear();
    }
  }

  Future<void> patch(AppSettings Function(AppSettings current) builder) {
    return update(builder(state));
  }
}

class MirrorsState {
  const MirrorsState({
    required this.mirrors,
    this.probing = false,
    this.probedAt,
    this.bestId,
  });

  final List<Mirror> mirrors;
  final bool probing;
  final DateTime? probedAt;
  final String? bestId;

  List<Mirror> get enabled =>
      mirrors.where((Mirror mirror) => mirror.enabled).toList();

  int get availableCount =>
      mirrors.where((Mirror mirror) => mirror.available == true).length;

  Mirror? get best {
    if (bestId != null) {
      for (final Mirror mirror in mirrors) {
        if (mirror.id == bestId) return mirror;
      }
    }
    final List<Mirror> candidates = enabled
        .where((Mirror mirror) => mirror.available != false)
        .toList();
    if (candidates.isEmpty) return null;
    candidates.sort((Mirror a, Mirror b) {
      final bool aRange = a.supportsRange ?? false;
      final bool bRange = b.supportsRange ?? false;
      if (aRange != bRange) return aRange ? -1 : 1;
      return (a.latencyMs ?? 1 << 30).compareTo(b.latencyMs ?? 1 << 30);
    });
    return candidates.first;
  }

  MirrorsState copyWith({
    List<Mirror>? mirrors,
    bool? probing,
    DateTime? probedAt,
    String? bestId,
    bool clearBest = false,
  }) {
    return MirrorsState(
      mirrors: mirrors ?? this.mirrors,
      probing: probing ?? this.probing,
      probedAt: probedAt ?? this.probedAt,
      bestId: clearBest ? null : (bestId ?? this.bestId),
    );
  }
}

class MirrorsNotifier extends Notifier<MirrorsState> {
  bool _autoProbed = false;

  @override
  MirrorsState build() {
    final MirrorRepository repository = ref.read(mirrorRepositoryProvider);
    final MirrorsState initial = MirrorsState(
      mirrors: repository.mirrors,
      bestId: _cachedBestId(repository.mirrors),
    );
    Future<void>.microtask(() => _probe(force: false));
    return initial;
  }

  String? _cachedBestId(List<Mirror> mirrors) {
    Mirror? best;
    for (final Mirror mirror in mirrors) {
      if (!mirror.enabled) continue;
      if (mirror.latencyMs == null) continue;
      if (best == null || mirror.latencyMs! < (best.latencyMs ?? 1 << 30)) {
        best = mirror;
      }
    }
    return best?.id;
  }

  Future<void> refresh() => _probe(force: true);

  Future<void> _probe({required bool force}) async {
    if (state.probing) return;
    if (!force && _autoProbed) return;
    _autoProbed = true;
    state = state.copyWith(probing: true);
    try {
      final AppSettings settings = ref.read(settingsProvider);
      final MirrorService service = ref.read(mirrorServiceProvider);
      final List<Mirror> mirrors = await service.probeAll(
        proxy: settings.proxy,
        concurrency: settings.probeConcurrency,
        timeout: settings.timeout,
        force: force,
      );
      state = MirrorsState(
        mirrors: mirrors,
        probing: false,
        probedAt: DateTime.now(),
        bestId: service.best()?.id,
      );
    } catch (_) {
      state = state.copyWith(probing: false);
    }
  }

  Future<void> reload() async {
    final MirrorRepository repository = ref.read(mirrorRepositoryProvider);
    state = MirrorsState(mirrors: repository.mirrors, bestId: state.bestId);
  }

  Future<void> add(Mirror mirror) async {
    await ref.read(mirrorRepositoryProvider).add(mirror);
    await reload();
  }

  Future<void> updateMirror(Mirror mirror) async {
    await ref.read(mirrorRepositoryProvider).update(mirror);
    await reload();
  }

  Future<void> remove(String id) async {
    await ref.read(mirrorRepositoryProvider).remove(id);
    await reload();
  }

  Future<void> toggle(String id, bool enabled) async {
    await ref.read(mirrorRepositoryProvider).setEnabled(id, enabled);
    await reload();
    ref.read(mirrorServiceProvider).invalidateCache();
  }

  Future<void> reorder(List<Mirror> ordered) async {
    await ref.read(mirrorRepositoryProvider).reorder(ordered);
    await reload();
  }
}
