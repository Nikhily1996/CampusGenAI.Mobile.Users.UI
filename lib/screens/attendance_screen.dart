import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/attendance_models.dart';
import '../services/attendance_repository.dart';
import '../state/attendance_controller.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import '../widgets/initials_avatar.dart';

/// Teacher attendance marking screen backed by GateKeeper APIs with
/// academic year, class, section, and date filters (Present / Absent only).
class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({
    super.key,
    required this.schoolCode,
    required this.repository,
  });

  final String schoolCode;
  final AttendanceRepository repository;

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  late final AttendanceController _controller;
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _controller = AttendanceController(
      repository: widget.repository,
      schoolCode: widget.schoolCode,
    )..initialize();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _controller.dispose();
    super.dispose();
  }

  String _formatDateLabel(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final selected = DateTime(date.year, date.month, date.day);
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final formatted = '${date.day} ${months[date.month - 1]} ${date.year}';
    if (selected == today) return 'Today • ${date.day} ${months[date.month - 1]}';
    return formatted;
  }

  Future<void> _pickDate() async {
    HapticFeedback.selectionClick();
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _controller.selectedDate,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 2),
    );
    if (picked != null) {
      await _controller.selectDate(picked);
    }
  }

  Future<bool> _confirmDiscardUnsaved() async {
    if (!_controller.hasUnsavedChanges) return true;
    final discard = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog.adaptive(
        title: const Text('Discard unsaved marks?'),
        content: const Text(
          'You have attendance changes that have not been submitted yet.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Keep Editing'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    return discard ?? false;
  }

  Future<void> _submitAttendance() async {
    HapticFeedback.lightImpact();
    final classObj = _controller.selectedClassObj;
    if (classObj == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog.adaptive(
        title: const Text('Submit attendance?'),
        content: Text(
          '${classObj.className} • Section ${classObj.section}\n'
          '${_controller.selectedAcademicYear} • ${_formatDateLabel(_controller.selectedDate)}\n\n'
          '${_controller.presentCount} Present  •  '
          '${_controller.absentCount} Absent',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('confirmSubmitButton'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Submit'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    final result = await _controller.submitAttendance();
    if (!mounted) return;

    if (result == null) {
      final error = _controller.errorMessage ?? 'Unable to submit attendance.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              Icons.check_circle_rounded,
              color: context.statusColors.successContainer,
              size: 20,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                'Saved ${result.processedCount} students for '
                '${classObj.className} - ${classObj.section}.',
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final ctrl = _controller;
        final theme = Theme.of(context);
        final colorScheme = theme.colorScheme;
        final classObj = ctrl.selectedClassObj;
        final subtitle = classObj != null
            ? '${classObj.className} • Section ${classObj.section}'
            : '${widget.schoolCode} • ${ctrl.selectedAcademicYear}';

        return PopScope(
          canPop: !ctrl.hasUnsavedChanges,
          onPopInvokedWithResult: (didPop, _) async {
            if (didPop) return;
            final shouldLeave = await _confirmDiscardUnsaved();
            if (shouldLeave && mounted) {
              Navigator.of(this.context).pop();
            }
          },
          child: Scaffold(
            appBar: AppBar(
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Attendance',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
              actions: [
                if (ctrl.students.isNotEmpty)
                  TextButton.icon(
                    onPressed: ctrl.allMarkedPresent || ctrl.isSubmitting
                        ? null
                        : () {
                            HapticFeedback.selectionClick();
                            ctrl.markAllPresent();
                          },
                    icon: const Icon(Icons.done_all_rounded, size: 18),
                    label: const Text('All P'),
                  ),
                const SizedBox(width: AppSpacing.xs),
              ],
            ),
            body: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: Column(
                  children: [
                    Expanded(
                      child: _buildBody(ctrl, theme, colorScheme),
                    ),
                    _buildBottomSubmitBar(ctrl, theme, colorScheme),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildBody(
    AttendanceController ctrl,
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    final isDark = theme.brightness == Brightness.dark;
    final filtered = ctrl.filteredStudents;

    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.md,
          ),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildFilterCard(ctrl, theme, colorScheme, isDark),
                if (ctrl.students.isNotEmpty && !ctrl.isLoadingStudents) ...[
                  const SizedBox(height: AppSpacing.md),
                  _buildSummaryCard(ctrl, theme, colorScheme, isDark),
                  const SizedBox(height: AppSpacing.md),
                  _buildSearchAndStatusFilters(ctrl, theme, colorScheme),
                ],
              ],
            ),
          ),
        ),
        if (ctrl.isLoadingClasses || ctrl.isLoadingStudents)
          const SliverFillRemaining(
            hasScrollBody: false,
            child: Center(child: CircularProgressIndicator()),
          )
        else if (ctrl.errorMessage != null)
          SliverFillRemaining(
            hasScrollBody: false,
            child: _buildErrorState(ctrl, theme, colorScheme),
          )
        else if (ctrl.classes.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: _buildEmptyState(
              theme: theme,
              colorScheme: colorScheme,
              icon: Icons.class_outlined,
              title: 'No classes found',
              subtitle:
                  'No classes are available for ${widget.schoolCode} '
                  'in ${ctrl.selectedAcademicYear}.',
            ),
          )
        else if (ctrl.students.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: _buildEmptyState(
              theme: theme,
              colorScheme: colorScheme,
              icon: Icons.groups_outlined,
              title: 'No students found',
              subtitle:
                  'Try choosing another academic year, class, or section.',
            ),
          )
        else if (filtered.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: _buildEmptyState(
              theme: theme,
              colorScheme: colorScheme,
              icon: Icons.search_off_rounded,
              title: 'No matching students',
              subtitle:
                  'Clear your search or status filter to view all students.',
              actionLabel: 'Clear Filters',
              onAction: () {
                _searchController.clear();
                ctrl.setSearchQuery('');
                ctrl.setStatusFilter(null);
              },
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            sliver: SliverList.separated(
              itemCount: filtered.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
              itemBuilder: (context, index) {
                final student = filtered[index];
                final status = ctrl.statusFor(student.studentId);
                return _StudentAttendanceRow(
                  student: student,
                  status: status,
                  enabled: !ctrl.isSubmitting,
                  onChanged: (next) {
                    HapticFeedback.selectionClick();
                    ctrl.setStudentStatus(student.studentId, next);
                  },
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _buildFilterCard(
    AttendanceController ctrl,
    ThemeData theme,
    ColorScheme colorScheme,
    bool isDark,
  ) {
    final classNames = ctrl.availableClassNames;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: isDark ? colorScheme.surfaceContainerLow : colorScheme.surface,
        borderRadius: AppRadii.cardBorder,
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.75),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                flex: 6,
                child: DropdownButtonFormField<String>(
                  key: const Key('academicYearFilter'),
                  initialValue: ctrl.selectedAcademicYear,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Academic Year',
                    prefixIcon: Icon(Icons.date_range_outlined, size: 19),
                    isDense: true,
                  ),
                  items: ctrl.academicYearOptions
                      .map(
                        (year) => DropdownMenuItem<String>(
                          value: year,
                          child: Text(year),
                        ),
                      )
                      .toList(growable: false),
                  onChanged: ctrl.isSubmitting
                      ? null
                      : (value) {
                          if (value != null) {
                            HapticFeedback.selectionClick();
                            ctrl.selectAcademicYear(value);
                          }
                        },
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                flex: 5,
                child: InkWell(
                  key: const Key('dateFilterButton'),
                  onTap: ctrl.isSubmitting ? null : _pickDate,
                  borderRadius: AppRadii.controlBorder,
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Date',
                      prefixIcon: Icon(Icons.calendar_today_outlined, size: 18),
                      isDense: true,
                    ),
                    child: Text(
                      _formatDateLabel(ctrl.selectedDate),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          DropdownButtonFormField<String>(
            key: const Key('classFilter'),
            initialValue: ctrl.selectedClassName,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Class',
              prefixIcon: Icon(Icons.class_outlined, size: 20),
              isDense: true,
            ),
            items: classNames
                .map(
                  (name) => DropdownMenuItem<String>(
                    value: name,
                    child: Text(name),
                  ),
                )
                .toList(growable: false),
            onChanged: classNames.isEmpty || ctrl.isSubmitting
                ? null
                : (value) {
                    if (value != null) {
                      HapticFeedback.selectionClick();
                      ctrl.selectClass(value);
                    }
                  },
          ),
          if (ctrl.availableSections.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Text(
                  'Section',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: ctrl.availableSections
                        .map(
                          (section) => ChoiceChip(
                            key: Key('sectionChip-$section'),
                            label: Text('Sec $section'),
                            selected: ctrl.selectedSection == section,
                            onSelected: ctrl.isSubmitting
                                ? null
                                : (_) {
                                    HapticFeedback.selectionClick();
                                    ctrl.selectSection(section);
                                  },
                          ),
                        )
                        .toList(growable: false),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSummaryCard(
    AttendanceController ctrl,
    ThemeData theme,
    ColorScheme colorScheme,
    bool isDark,
  ) {
    final total = ctrl.totalCount;
    final present = ctrl.presentCount;
    final absent = ctrl.absentCount;
    final statusColors = context.statusColors;
    final takenBy = ctrl.attendanceDetails?.takenByName;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: isDark
            ? colorScheme.surfaceContainerLow
            : colorScheme.primaryContainer.withValues(alpha: 0.24),
        borderRadius: AppRadii.cardBorder,
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.65),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _StatPill(
                label: 'Total',
                value: total,
                color: colorScheme.onSurface,
              ),
              _StatPill(
                label: 'Present',
                value: present,
                color: statusColors.success,
              ),
              _StatPill(
                label: 'Absent',
                value: absent,
                color: colorScheme.error,
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${ctrl.attendancePercent.toStringAsFixed(0)}%',
                    style: AppTypography.tabular(
                      theme.textTheme.titleLarge?.copyWith(
                        color: colorScheme.primary,
                      ),
                    ),
                  ),
                  Text(
                    'Rate',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          ClipRRect(
            borderRadius: AppRadii.pillBorder,
            child: SizedBox(
              height: 8,
              child: total == 0
                  ? ColoredBox(color: colorScheme.surfaceContainerHighest)
                  : Row(
                      children: [
                        if (present > 0)
                          Expanded(
                            flex: present,
                            child: ColoredBox(color: statusColors.success),
                          ),
                        if (absent > 0)
                          Expanded(
                            flex: absent,
                            child: ColoredBox(color: colorScheme.error),
                          ),
                      ],
                    ),
            ),
          ),
          if (takenBy != null && takenBy.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Icon(
                  Icons.verified_outlined,
                  size: 14,
                  color: colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 4),
                Text(
                  'Last marked by $takenBy',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSearchAndStatusFilters(
    AttendanceController ctrl,
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    return Column(
      children: [
        TextField(
          key: const Key('studentSearchField'),
          controller: _searchController,
          onChanged: ctrl.setSearchQuery,
          decoration: InputDecoration(
            hintText: 'Search student name or roll no.',
            prefixIcon: const Icon(Icons.search_rounded, size: 20),
            isDense: true,
            suffixIcon: ctrl.searchQuery.isNotEmpty
                ? IconButton(
                    tooltip: 'Clear search',
                    onPressed: () {
                      _searchController.clear();
                      ctrl.setSearchQuery('');
                    },
                    icon: const Icon(Icons.close_rounded, size: 18),
                  )
                : null,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              FilterChip(
                label: Text('All (${ctrl.totalCount})'),
                selected: ctrl.statusFilter == null,
                onSelected: (_) => ctrl.setStatusFilter(null),
              ),
              const SizedBox(width: AppSpacing.sm),
              FilterChip(
                label: Text('Present (${ctrl.presentCount})'),
                selected: ctrl.statusFilter == AttendanceStatus.present,
                onSelected: (_) => ctrl.setStatusFilter(AttendanceStatus.present),
              ),
              const SizedBox(width: AppSpacing.sm),
              FilterChip(
                label: Text('Absent (${ctrl.absentCount})'),
                selected: ctrl.statusFilter == AttendanceStatus.absent,
                onSelected: (_) => ctrl.setStatusFilter(AttendanceStatus.absent),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBottomSubmitBar(
    AttendanceController ctrl,
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    final canSubmit =
        ctrl.students.isNotEmpty && !ctrl.isLoadingStudents && !ctrl.isSubmitting;
    final statusColors = context.statusColors;

    return Container(
      decoration: BoxDecoration(
        color: theme.brightness == Brightness.dark
            ? colorScheme.surfaceContainerLow
            : colorScheme.surface,
        border: Border(
          top: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.8),
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.md,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (ctrl.hasSavedForCurrentFilter &&
                            !ctrl.hasUnsavedChanges) ...[
                          Icon(
                            Icons.cloud_done_outlined,
                            size: 15,
                            color: statusColors.success,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Saved',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: statusColors.success,
                            ),
                          ),
                        ] else
                          Text(
                            '${ctrl.totalCount} students',
                            style: AppTypography.tabular(
                              theme.textTheme.labelLarge,
                            ),
                          ),
                      ],
                    ),
                    Text(
                      '${ctrl.presentCount} P • ${ctrl.absentCount} A',
                      style: AppTypography.tabular(theme.textTheme.bodySmall),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              FilledButton.icon(
                key: const Key('submitAttendanceButton'),
                onPressed: canSubmit ? _submitAttendance : null,
                icon: ctrl.isSubmitting
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      )
                    : const Icon(Icons.check_rounded, size: 20),
                label: Text(
                  ctrl.isSubmitting ? 'Saving...' : 'Submit Attendance',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildErrorState(
    AttendanceController ctrl,
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline_rounded, size: 48, color: colorScheme.error),
          const SizedBox(height: AppSpacing.md),
          Text(
            ctrl.errorMessage ?? 'Something went wrong.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton.tonalIcon(
            onPressed: ctrl.selectedClassObj != null
                ? ctrl.loadStudents
                : ctrl.loadClasses,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState({
    required ThemeData theme,
    required ColorScheme colorScheme,
    required IconData icon,
    required String title,
    required String subtitle,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 48, color: colorScheme.onSurfaceVariant),
          const SizedBox(height: AppSpacing.md),
          Text(title, style: theme.textTheme.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: AppSpacing.lg),
            FilledButton.tonal(
              onPressed: onAction,
              child: Text(actionLabel),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$value',
            style: AppTypography.tabular(
              theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _StudentAttendanceRow extends StatelessWidget {
  const _StudentAttendanceRow({
    required this.student,
    required this.status,
    required this.enabled,
    required this.onChanged,
  });

  final AttendanceStudent student;
  final AttendanceStatus status;
  final bool enabled;
  final ValueChanged<AttendanceStatus> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final rollLabel = (student.rollNo != null && student.rollNo!.isNotEmpty)
        ? 'Roll ${student.rollNo} • '
        : '';

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: isDark ? colorScheme.surfaceContainerLow : colorScheme.surface,
        borderRadius: AppRadii.cardBorder,
        border: Border.all(
          color: status == AttendanceStatus.present
              ? colorScheme.outlineVariant.withValues(alpha: 0.7)
              : status.solidColor(context).withValues(alpha: 0.45),
        ),
      ),
      child: Row(
        children: [
          InitialsAvatar(
            name: student.studentName,
            radius: 20,
            backgroundColor: status == AttendanceStatus.present
                ? colorScheme.primaryContainer.withValues(alpha: 0.7)
                : status.activeBackground(context),
            foregroundColor: status == AttendanceStatus.present
                ? colorScheme.onPrimaryContainer
                : status.activeForeground(context),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  student.studentName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$rollLabel${student.admissionNo}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.tabular(theme.textTheme.bodySmall),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: AttendanceStatus.values
                .map(
                  (option) => Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: _StatusToggleButton(
                      key: Key('status-${student.studentId}-${option.code}'),
                      status: option,
                      selected: status == option,
                      enabled: enabled,
                      onTap: () => onChanged(option),
                    ),
                  ),
                )
                .toList(growable: false),
          ),
        ],
      ),
    );
  }
}

class _StatusToggleButton extends StatelessWidget {
  const _StatusToggleButton({
    super.key,
    required this.status,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final AttendanceStatus status;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final bg = selected
        ? status.activeBackground(context)
        : colorScheme.surfaceContainerHighest.withValues(alpha: 0.45);
    final fg = selected
        ? status.activeForeground(context)
        : colorScheme.onSurfaceVariant;
    final borderColor = selected
        ? status.solidColor(context).withValues(alpha: 0.5)
        : colorScheme.outlineVariant.withValues(alpha: 0.55);

    return Semantics(
      button: true,
      selected: selected,
      label: status.label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(AppRadii.chip),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOutCubic,
            constraints: const BoxConstraints(
              minWidth: 46,
              minHeight: 44,
            ),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(AppRadii.chip),
              border: Border.all(color: borderColor),
            ),
            child: Text(
              status.code,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: fg,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
