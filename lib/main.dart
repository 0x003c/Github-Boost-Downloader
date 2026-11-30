import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/utils/logger.dart';
import 'data/models/app_settings.dart';
import 'data/models/browser_session.dart';
import 'data/repositories/browser_session_repository.dart';
import 'data/repositories/mirror_repository.dart';
import 'data/repositories/settings_repository.dart';
import 'data/repositories/task_repository.dart';
import 'platform/app_links.dart';
import 'state/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  log.info('应用启动');

  final SharedPreferences prefs = await SharedPreferences.getInstance();
  final SettingsRepository settingsRepository = SettingsRepository(prefs);
  final AppSettings settings = await settingsRepository.load();
  final TaskRepository taskRepository = await TaskRepository.create();
  final MirrorRepository mirrorRepository = MirrorRepository(prefs);
  await mirrorRepository.init();
  final BrowserSessionRepository browserSessionRepository =
      BrowserSessionRepository(prefs);
  final BrowserSession browserSession;
  if (settings.keepBrowserSession) {
    browserSession = browserSessionRepository.load();
  } else {
    browserSession = BrowserSession.empty;
    await browserSessionRepository.clear();
  }

  final String? initialLink = await AppLinks.initialLink();

  runApp(
    ProviderScope(
      overrides: [
        initialSettingsProvider.overrideWithValue(settings),
        settingsRepositoryProvider.overrideWithValue(settingsRepository),
        taskRepositoryProvider.overrideWithValue(taskRepository),
        mirrorRepositoryProvider.overrideWithValue(mirrorRepository),
        browserSessionRepositoryProvider.overrideWithValue(
          browserSessionRepository,
        ),
        initialBrowserSessionProvider.overrideWithValue(browserSession),
      ],
      child: GitHubBoostApp(initialLink: initialLink),
    ),
  );
}
