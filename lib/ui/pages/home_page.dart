import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/url_utils.dart';
import '../../data/models/download_task.dart';
import '../../download/download_notifier.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/providers.dart';
import '../theme/app_theme.dart';
import '../widgets/delete_task_dialog.dart';
import '../widgets/download_options_sheet.dart';
import '../widgets/empty_state.dart';
import '../widgets/external_download_dialog.dart';
import '../widgets/mirror_chip.dart';
import '../widgets/task_action_helpers.dart';
import '../widgets/task_tile.dart';
import 'mirrors_page.dart';
import 'task_detail_page.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key, required this.onOpenBrowser});

  final ValueChanged<String?> onOpenBrowser;

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  /// 列表滚动多少后把大标题区收起为紧凑标题栏。
  static const double _collapseThreshold = 148;

  final TextEditingController _controller = TextEditingController();
  final ScrollController _scroll = ScrollController();
  final FocusNode _urlFocus = FocusNode();
  GithubLinkInfo? _preview;
  bool _starting = false;
  bool _collapsed = false;

  /// 多选模式：长按任务卡进入，集合非空即处于选择态。
  final Set<String> _selectedIds = <String>{};
  bool _archivedExpanded = false;

  bool get _selectionMode => _selectedIds.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    _urlFocus.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onScroll() {
    final bool collapsed = _scroll.offset > _collapseThreshold;
    if (collapsed == _collapsed) return;
    setState(() => _collapsed = collapsed);
  }

  /// 点击紧凑标题栏的下载按钮：回到顶部并把焦点交给链接输入框。
  Future<void> _focusUrlInput() async {
    if (_scroll.hasClients && _scroll.offset > 0) {
      await _scroll.animateTo(
        0,
        duration: AppTheme.normalMotion,
        curve: AppTheme.expressiveCurve,
      );
    }
    if (!mounted) return;
    _urlFocus.requestFocus();
  }

  void _toggleSelect(DownloadTask task) {
    setState(() {
      if (!_selectedIds.remove(task.id)) {
        _selectedIds.add(task.id);
      }
    });
  }

  void _enterSelection(DownloadTask task) {
    setState(() => _selectedIds.add(task.id));
  }

  void _clearSelection() {
    setState(_selectedIds.clear);
  }

  void _selectAll(List<DownloadTask> visible) {
    setState(() {
      _selectedIds
        ..clear()
        ..addAll(visible.map((DownloadTask task) => task.id));
    });
  }

  Future<void> _deleteSelected() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final List<DownloadTask> selected = _selectedTasks();
    if (selected.isEmpty) return;
    final DeleteTaskChoice choice = await showDeleteTaskDialog(
      context,
      fileName: l10n.batchTasks(selected.length),
      hasFile: selected.any(taskHasFile),
    );
    if (choice == DeleteTaskChoice.cancel) return;
    final bool deleteFile = choice == DeleteTaskChoice.recordAndFile;
    await ref
        .read(downloadProvider.notifier)
        .removeTasks(
          selected.map((DownloadTask t) => t.id),
          deleteFile: deleteFile,
        );
    if (!mounted) return;
    _clearSelection();
  }

  Future<void> _archiveSelected({required bool archived}) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final List<DownloadTask> selected = _selectedTasks();
    if (selected.isEmpty) return;
    await ref
        .read(downloadProvider.notifier)
        .setArchived(
          selected.map((DownloadTask t) => t.id),
          archived: archived,
        );
    if (!mounted) return;
    _clearSelection();
    messenger.showSnackBar(
      SnackBar(content: Text(l10n.archiveDone(selected.length))),
    );
  }

  List<DownloadTask> _selectedTasks() {
    final DownloadState state = ref.read(downloadProvider);
    return state.tasks
        .where((DownloadTask task) => _selectedIds.contains(task.id))
        .toList();
  }

  void _onChanged(String value) {
    final GithubLinkInfo? info = value.trim().isEmpty
        ? null
        : GithubUrlParser.parse(value);
    if (info?.isDownloadable != true && info?.kind != GithubLinkKind.blob) {
      setState(() => _preview = null);
      return;
    }
    setState(() => _preview = info);
  }

  Future<void> _start() async {
    final String value = _controller.text.trim();
    if (value.isEmpty) return;
    // 内置下载只支持 GitHub 相关域名，其余链接提示后交给系统浏览器。
    if (!GithubUrlParser.isDownloadSource(value)) {
      await confirmExternalDownload(context, value);
      return;
    }
    // 先让用户确认文件名、线程/分段与保存位置，与浏览器、App Links 入口保持一致。
    final DownloadRequest? request = await showDownloadOptionsSheet(
      context,
      url: value,
      suggestedName: _preview?.fileName,
      subtitle: _preview?.repositorySlug,
    );
    if (request == null || !mounted) return;
    setState(() => _starting = true);
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    try {
      final DownloadTask? task = await ref
          .read(downloadProvider.notifier)
          .startFromUrl(request.url, fileNameOverride: request.fileName);
      if (!mounted) return;
      if (task != null) {
        messenger.showSnackBar(SnackBar(content: Text(l10n.downloadStarted)));
        _controller.clear();
        setState(() => _preview = null);
      }
    } on DownloadStartException {
      messenger.showSnackBar(SnackBar(content: Text(l10n.invalidLink)));
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.errorGeneric)));
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  Future<void> _paste() async {
    final ClipboardData? data = await Clipboard.getData(Clipboard.kTextPlain);
    final String? text = data?.text;
    if (text == null || text.isEmpty) return;
    _controller.text = text;
    _onChanged(text);
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppLocalizations l10n = AppLocalizations.of(context);
    final DownloadState state = ref.watch(downloadProvider);
    final MirrorsState mirrors = ref.watch(mirrorsProvider);

    final List<DownloadTask> active = state.tasks
        .where((DownloadTask task) => task.isActive && !task.archived)
        .toList();
    final List<DownloadTask> finished = state.tasks
        .where((DownloadTask task) => !task.isActive && !task.archived)
        .toList();
    final List<DownloadTask> archived = state.tasks
        .where((DownloadTask task) => task.archived)
        .toList();
    final List<DownloadTask> visibleTasks = <DownloadTask>[
      ...active,
      ...finished,
    ];
    final bool allArchivedSelected =
        _selectionMode &&
        _selectedTasks().every((DownloadTask task) => task.archived);

    return Scaffold(
      // 点击输入框以外的区域自动收起键盘。
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusScope.of(context).unfocus(),
        child: Stack(
          children: <Widget>[
            Positioned.fill(
              child: RefreshIndicator(
                edgeOffset: 120,
                onRefresh: () => ref.read(mirrorsProvider.notifier).refresh(),
                child: ListView(
                  controller: _scroll,
                  padding: EdgeInsets.zero,
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: <Widget>[
                    _Header(
                      availableCount: mirrors.availableCount,
                      totalCount: mirrors.mirrors.length,
                    ),
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 760),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 120),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Transform.translate(
                                offset: const Offset(0, -26),
                                child: _UrlCard(
                                  controller: _controller,
                                  focusNode: _urlFocus,
                                  preview: _preview,
                                  starting: _starting,
                                  onChanged: _onChanged,
                                  onStart: _start,
                                  onPaste: _paste,
                                  onOpenBrowser: () => widget.onOpenBrowser(
                                    _controller.text.trim(),
                                  ),
                                ),
                              ),
                              if (active.isNotEmpty) ...<Widget>[
                                _SectionTitle(
                                  title: l10n.sectionActive,
                                  count: active.length,
                                ),
                                for (final DownloadTask task in active)
                                  _buildTile(task),
                                const SizedBox(height: 10),
                              ],
                              if (finished.isNotEmpty) ...<Widget>[
                                _SectionTitle(
                                  title: l10n.sectionCompleted,
                                  count: finished.length,
                                ),
                                for (final DownloadTask task in finished)
                                  _buildTile(task),
                              ],
                              if (archived.isNotEmpty) ...<Widget>[
                                const SizedBox(height: 10),
                                _ArchivedHeader(
                                  title: l10n.sectionArchived,
                                  count: archived.length,
                                  expanded: _archivedExpanded,
                                  onToggle: () => setState(
                                    () =>
                                        _archivedExpanded = !_archivedExpanded,
                                  ),
                                ),
                                if (_archivedExpanded)
                                  for (final DownloadTask task in archived)
                                    _buildTile(task),
                              ],
                              if (state.tasks.isEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: EmptyState(
                                    icon: Icons.cloud_download_rounded,
                                    title: l10n.emptyTitle,
                                    subtitle: l10n.emptySubtitle,
                                    hint: l10n.emptyHint,
                                    action: FilledButton.tonalIcon(
                                      onPressed: () =>
                                          widget.onOpenBrowser(null),
                                      icon: const Icon(
                                        Icons.travel_explore_rounded,
                                      ),
                                      label: Text(l10n.browseNow),
                                    ),
                                  ),
                                ),
                              if (state.tasks.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: Center(
                                    child: Text(
                                      l10n.taskSummary(state.tasks.length),
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // 多选时用操作条替换标题栏；否则是上划后出现的紧凑标题栏。
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: _selectionMode
                  ? _SelectionBar(
                      count: _selectedIds.length,
                      archived: allArchivedSelected,
                      label: l10n.selectedCount(_selectedIds.length),
                      closeLabel: l10n.clearSelection,
                      selectAllLabel: l10n.selectAll,
                      archiveLabel: allArchivedSelected
                          ? l10n.actionUnarchive
                          : l10n.actionArchive,
                      deleteLabel: l10n.actionDelete,
                      onClose: _clearSelection,
                      onSelectAll: () => _selectAll(visibleTasks),
                      onArchive: () =>
                          _archiveSelected(archived: !allArchivedSelected),
                      onDelete: _deleteSelected,
                    )
                  : _CollapsedHeader(
                      visible: _collapsed,
                      availableCount: mirrors.availableCount,
                      totalCount: mirrors.mirrors.length,
                      onDownload: _focusUrlInput,
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTile(DownloadTask task) {
    final bool selected = _selectedIds.contains(task.id);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TaskTile(
        task: task,
        selectionMode: _selectionMode,
        selected: selected,
        onTap: () => _openDetail(task),
        onLongPress: () => _enterSelection(task),
        onToggleSelect: () => _toggleSelect(task),
      ),
    );
  }

  void _openDetail(DownloadTask task) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => TaskDetailPage(taskId: task.id),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.availableCount, required this.totalCount});

  final int availableCount;
  final int totalCount;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Container(
      padding: EdgeInsets.only(
        top: MediaQuery.paddingOf(context).top + 26,
        left: 20,
        right: 20,
        bottom: 64,
      ),
      decoration: BoxDecoration(
        gradient: AppTheme.headerGradient(theme.colorScheme),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              // 第一行：图标 + 标题/副标题，整体左对齐。
              Row(
                children: <Widget>[
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: <Color>[
                          theme.colorScheme.primary,
                          theme.colorScheme.tertiary,
                        ],
                      ),
                    ),
                    child: const Icon(
                      Icons.rocket_launch_rounded,
                      color: Colors.white,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          l10n.appTitle,
                          style: theme.textTheme.headlineLarge,
                        ),
                        Text(l10n.appTagline, style: theme.textTheme.bodySmall),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // 第二行：可用数左对齐、探测按钮右对齐；点击可用数进入镜像管理。
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => openMirrorsPage(context),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(
                            Icons.hub_rounded,
                            size: 15,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            l10n.mirrorCount(availableCount, totalCount),
                            style: theme.textTheme.labelSmall,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const MirrorChip(),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 多选操作条：显示已选数量，提供全选、归档（取消归档）与删除。
class _SelectionBar extends StatelessWidget {
  const _SelectionBar({
    required this.count,
    required this.archived,
    required this.label,
    required this.closeLabel,
    required this.selectAllLabel,
    required this.archiveLabel,
    required this.deleteLabel,
    required this.onClose,
    required this.onSelectAll,
    required this.onArchive,
    required this.onDelete,
  });

  final int count;
  final bool archived;
  final String label;
  final String closeLabel;
  final String selectAllLabel;
  final String archiveLabel;
  final String deleteLabel;
  final VoidCallback onClose;
  final VoidCallback onSelectAll;
  final VoidCallback onArchive;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding: EdgeInsets.only(
            top: MediaQuery.paddingOf(context).top + 6,
            left: 6,
            right: 6,
            bottom: 6,
          ),
          decoration: BoxDecoration(
            color: scheme.surfaceContainer.withValues(alpha: 0.92),
            border: Border(
              bottom: BorderSide(
                color: scheme.outlineVariant.withValues(alpha: 0.5),
              ),
            ),
          ),
          child: Row(
            children: <Widget>[
              IconButton(
                tooltip: closeLabel,
                icon: const Icon(Icons.close_rounded),
                onPressed: onClose,
              ),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall,
                ),
              ),
              TextButton.icon(
                onPressed: onSelectAll,
                icon: const Icon(Icons.select_all_rounded, size: 18),
                label: Text(selectAllLabel),
              ),
              IconButton(
                tooltip: archiveLabel,
                icon: Icon(
                  archived ? Icons.unarchive_rounded : Icons.archive_outlined,
                ),
                onPressed: onArchive,
              ),
              IconButton(
                tooltip: deleteLabel,
                icon: const Icon(Icons.delete_outline_rounded),
                color: scheme.error,
                onPressed: onDelete,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 已归档分组标题（可折叠）。
class _ArchivedHeader extends StatelessWidget {
  const _ArchivedHeader({
    required this.title,
    required this.count,
    required this.expanded,
    required this.onToggle,
  });

  final String title;
  final int count;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onToggle,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Row(
          children: <Widget>[
            Icon(
              Icons.archive_rounded,
              size: 16,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 8),
            Text(title, style: theme.textTheme.titleSmall),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text('$count', style: theme.textTheme.labelSmall),
            ),
            const Spacer(),
            Icon(
              expanded ? Icons.expand_less_rounded : Icons.expand_more_rounded,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}

/// 列表上划后出现的紧凑标题栏：一行大标题 + 一行「可用数 / 探测 / 下载」。
class _CollapsedHeader extends StatelessWidget {
  const _CollapsedHeader({
    required this.visible,
    required this.availableCount,
    required this.totalCount,
    required this.onDownload,
  });

  final bool visible;
  final int availableCount;
  final int totalCount;
  final VoidCallback onDownload;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return IgnorePointer(
      ignoring: !visible,
      child: AnimatedSlide(
        offset: visible ? Offset.zero : const Offset(0, -0.6),
        duration: AppTheme.normalMotion,
        curve: AppTheme.expressiveCurve,
        child: AnimatedOpacity(
          opacity: visible ? 1 : 0,
          duration: AppTheme.fastMotion,
          child: ClipRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: Container(
                padding: EdgeInsets.only(
                  top: MediaQuery.paddingOf(context).top + 8,
                  left: 20,
                  right: 16,
                  bottom: 10,
                ),
                decoration: BoxDecoration(
                  color: scheme.surface.withValues(alpha: 0.86),
                  border: Border(
                    bottom: BorderSide(
                      color: scheme.outlineVariant.withValues(alpha: 0.5),
                    ),
                  ),
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          l10n.appTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: <Widget>[
                            // 点击可用数进入镜像管理，与大标题区的入口保持一致。
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => openMirrorsPage(context),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 2,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    Icon(
                                      Icons.hub_rounded,
                                      size: 13,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      '$availableCount/$totalCount',
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                            color: scheme.onSurfaceVariant,
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Flexible(child: MirrorChip(dense: true)),
                            const Spacer(),
                            const SizedBox(width: 8),
                            FilledButton.tonalIcon(
                              onPressed: onDownload,
                              style: FilledButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                minimumSize: const Size(0, 36),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              icon: const Icon(
                                Icons.download_rounded,
                                size: 18,
                              ),
                              label: Text(l10n.downloadShort),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _UrlCard extends StatelessWidget {
  const _UrlCard({
    required this.controller,
    required this.focusNode,
    required this.preview,
    required this.starting,
    required this.onChanged,
    required this.onStart,
    required this.onPaste,
    required this.onOpenBrowser,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final GithubLinkInfo? preview;
  final bool starting;
  final ValueChanged<String> onChanged;
  final VoidCallback onStart;
  final VoidCallback onPaste;
  final VoidCallback onOpenBrowser;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool hasText = controller.text.trim().isNotEmpty;
    final GithubLinkInfo? info = preview;

    return Card(
      elevation: 6,
      shadowColor: theme.colorScheme.primary.withValues(alpha: 0.16),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            TextField(
              controller: controller,
              focusNode: focusNode,
              minLines: 2,
              maxLines: 2,
              onTap: () => controller.selection = TextSelection(
                baseOffset: 0,
                extentOffset: controller.text.length,
              ),
              onChanged: onChanged,
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => onStart(),
              decoration: InputDecoration(
                hintText: l10n.urlInputHint,
                prefixIcon: const Icon(Icons.link_rounded),
                suffixIcon: IconButton(
                  onPressed: onPaste,
                  icon: const Icon(Icons.content_paste_rounded),
                  tooltip: 'Paste',
                ),
              ),
            ),
            if (info != null) ...<Widget>[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: <Widget>[
                    Icon(
                      Icons.check_circle_rounded,
                      size: 18,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            info.fileName ?? l10n.startDownload,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelLarge,
                          ),
                          if (info.repositorySlug != null)
                            Text(
                              info.repositorySlug!,
                              style: theme.textTheme.bodySmall,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 14),
            Row(
              children: <Widget>[
                Expanded(
                  child: FilledButton.icon(
                    onPressed: hasText && !starting ? onStart : null,
                    icon: starting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.download_rounded),
                    label: Text(l10n.startDownload),
                  ),
                ),
                const SizedBox(width: 10),
                IconButton.filledTonal(
                  onPressed: onOpenBrowser,
                  icon: const Icon(Icons.travel_explore_rounded),
                  tooltip: l10n.browseNow,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.count});

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, top: 4),
      child: Row(
        children: <Widget>[
          Container(
            width: 4,
            height: 18,
            decoration: BoxDecoration(
              color: theme.colorScheme.primary,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 10),
          Text(title, style: theme.textTheme.titleMedium),
          const SizedBox(width: 8),
          Text('$count', style: theme.textTheme.labelSmall),
        ],
      ),
    );
  }
}
