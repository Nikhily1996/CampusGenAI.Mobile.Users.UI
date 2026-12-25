import 'package:material_ui/material_ui.dart';

import '../models/auth_models.dart';
import '../models/portal_models.dart';
import '../state/auth_session_controller.dart';

class AuthenticatedHomeScreen extends StatefulWidget {
  const AuthenticatedHomeScreen({super.key, required this.controller});

  final AuthSessionController controller;

  @override
  State<AuthenticatedHomeScreen> createState() =>
      _AuthenticatedHomeScreenState();
}

class _AuthenticatedHomeScreenState extends State<AuthenticatedHomeScreen> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final ctrl = widget.controller;
        final user = ctrl.currentUser!;
        final verification = ctrl.verification!;

        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.schoolCode,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '${user.fullName} (${user.userType})',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: 'Refresh Data',
                onPressed: ctrl.isBusy || ctrl.isLoadingPortal
                    ? null
                    : () async {
                        await ctrl.verifyCurrentSession();
                        await ctrl.loadPortalData();
                      },
                icon: const Icon(Icons.refresh),
              ),
              IconButton(
                key: const Key('signOutButton'),
                tooltip: 'Sign Out',
                onPressed: ctrl.isBusy ? null : ctrl.signOut,
                icon: const Icon(Icons.logout),
              ),
            ],
          ),
          body: IndexedStack(
            index: _tabIndex,
            children: [
              _AuthStatusTab(
                controller: ctrl,
                user: user,
                verification: verification,
              ),
              _TimetableTab(controller: ctrl, user: user),
              _ResultsTab(controller: ctrl, user: user),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tabIndex,
            onDestinationSelected: (index) {
              setState(() {
                _tabIndex = index;
              });
            },
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.verified_outlined),
                selectedIcon: Icon(Icons.verified),
                label: 'Auth OK',
              ),
              NavigationDestination(
                icon: Icon(Icons.calendar_today_outlined),
                selectedIcon: Icon(Icons.calendar_today),
                label: 'Timetable',
              ),
              NavigationDestination(
                icon: Icon(Icons.assignment_outlined),
                selectedIcon: Icon(Icons.assignment),
                label: 'Results',
              ),
            ],
          ),
        );
      },
    );
  }
}

class _AuthStatusTab extends StatelessWidget {
  const _AuthStatusTab({
    required this.controller,
    required this.user,
    required this.verification,
  });

  final AuthSessionController controller;
  final UserProfile user;
  final AuthVerificationResult verification;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final session = controller.session!;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Prominent OK Response card as requested once user is authenticated.
        Card(
          key: const Key('authOkCard'),
          elevation: 0,
          color: Colors.green.shade50,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: Colors.green.shade300),
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.check_circle,
                      color: Colors.green.shade700,
                      size: 32,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Response: ${verification.statusMessage} (${verification.statusCode})',
                            style: theme.textTheme.titleLarge?.copyWith(
                              color: Colors.green.shade900,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            'User authenticated via ${verification.endpoint}',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: Colors.green.shade800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.tonalIcon(
                      key: const Key('verifyAuthButton'),
                      onPressed: controller.isBusy
                          ? null
                          : controller.verifyCurrentSession,
                      icon: const Icon(Icons.verified_user_outlined),
                      label: const Text('Verify Auth (OK)'),
                    ),
                    OutlinedButton.icon(
                      key: const Key('refreshTokenButton'),
                      onPressed: controller.isBusy
                          ? null
                          : controller.refreshSession,
                      icon: const Icon(Icons.autorenew),
                      label: const Text('Refresh Token'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (controller.errorMessage != null) ...[
          const SizedBox(height: 12),
          Card(
            color: colorScheme.errorContainer,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                controller.errorMessage!,
                style: TextStyle(color: colorScheme.onErrorContainer),
              ),
            ),
          ),
        ],
        const SizedBox(height: 16),
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: colorScheme.outlineVariant),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Authenticated Profile',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Divider(height: 20),
                _DetailRow(label: 'Full Name', value: user.fullName),
                _DetailRow(label: 'Email', value: user.email),
                _DetailRow(label: 'User Type', value: user.userType),
                _DetailRow(label: 'School Code', value: user.schoolCode),
                _DetailRow(label: 'User ID', value: user.userId),
                if (user.parentId != null)
                  _DetailRow(label: 'Parent ID', value: user.parentId!),
                if (user.studentId != null)
                  _DetailRow(label: 'Student ID', value: user.studentId!),
                _DetailRow(
                  label: 'Roles',
                  value: user.roles.isEmpty ? 'None' : user.roles.join(', '),
                ),
                _DetailRow(
                  label: 'Scopes',
                  value: user.scopes.isEmpty ? 'None' : user.scopes.join(', '),
                ),
                _DetailRow(
                  label: 'Token Expires',
                  value: session.expiresAt.toLocal().toString(),
                ),
                _DetailRow(
                  label: 'Verified At',
                  value: verification.verifiedAt.toLocal().toString(),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: colorScheme.outlineVariant),
          ),
          child: ExpansionTile(
            title: const Text('Raw /api/auth/me OK Payload'),
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                color: colorScheme.surfaceContainerLow,
                child: SelectableText(
                  verification.prettyJson,
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TimetableTab extends StatelessWidget {
  const _TimetableTab({required this.controller, required this.user});

  final AuthSessionController controller;
  final UserProfile user;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (user.isParent) _ChildSelectorBar(controller: controller),
        Expanded(
          child: _PortalBodyWrapper(
            controller: controller,
            emptyIcon: Icons.calendar_today_outlined,
            emptyMessage: user.isParent && controller.children.isEmpty
                ? 'No linked student profiles found for this parent account.'
                : 'No timetable entries published yet.',
            isEmpty: controller.timetable.isEmpty,
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: controller.timetable.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final entry = controller.timetable[index];
                return _TimetableCard(entry: entry);
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _ResultsTab extends StatelessWidget {
  const _ResultsTab({required this.controller, required this.user});

  final AuthSessionController controller;
  final UserProfile user;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (user.isParent) _ChildSelectorBar(controller: controller),
        Expanded(
          child: _PortalBodyWrapper(
            controller: controller,
            emptyIcon: Icons.assignment_outlined,
            emptyMessage: user.isParent && controller.children.isEmpty
                ? 'No linked student profiles found for this parent account.'
                : 'No exam results published yet.',
            isEmpty: controller.results.isEmpty,
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: controller.results.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final result = controller.results[index];
                return _ExamResultCard(result: result);
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _ChildSelectorBar extends StatelessWidget {
  const _ChildSelectorBar({required this.controller});

  final AuthSessionController controller;

  @override
  Widget build(BuildContext context) {
    final children = controller.children;
    if (children.isEmpty) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: children
              .map(
                (child) => Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text('${child.fullName} (${child.classLabel})'),
                    selected: controller.selectedStudentId == child.studentId,
                    onSelected: (_) => controller.selectChild(child.studentId),
                  ),
                ),
              )
              .toList(growable: false),
        ),
      ),
    );
  }
}

class _PortalBodyWrapper extends StatelessWidget {
  const _PortalBodyWrapper({
    required this.controller,
    required this.emptyIcon,
    required this.emptyMessage,
    required this.isEmpty,
    required this.child,
  });

  final AuthSessionController controller;
  final IconData emptyIcon;
  final String emptyMessage;
  final bool isEmpty;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (controller.isLoadingPortal) {
      return const Center(child: CircularProgressIndicator());
    }

    if (controller.portalError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 42),
              const SizedBox(height: 12),
              Text(controller.portalError!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton.tonal(
                onPressed: controller.loadPortalData,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(emptyIcon, size: 44),
              const SizedBox(height: 12),
              Text(emptyMessage, textAlign: TextAlign.center),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: controller.loadPortalData,
      child: child,
    );
  }
}

class _TimetableCard extends StatelessWidget {
  const _TimetableCard({required this.entry});

  final TimetableEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: ListTile(
        leading: CircleAvatar(
          child: Text('P${entry.periodNumber}'),
        ),
        title: Text('${entry.subjectName} (${entry.subjectCode})'),
        subtitle: Text(
          '${entry.dayLabel} • ${entry.startTime} - ${entry.endTime}'
          '${entry.teacherName != null ? ' • ${entry.teacherName}' : ''}'
          '${entry.roomNo != null ? ' • Room ${entry.roomNo}' : ''}',
        ),
      ),
    );
  }
}

class _ExamResultCard extends StatelessWidget {
  const _ExamResultCard({required this.result});

  final ExamResult result;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: ListTile(
        title: Text('${result.subjectName} — ${result.paperTitle}'),
        subtitle: Text(
          '${result.examType} • ${result.examDate}'
          '${result.remarks != null && result.remarks!.isNotEmpty ? '\n${result.remarks}' : ''}',
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '${result.marksObtained}/${result.maxMarks}',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            if (result.grade != null)
              Text(
                'Grade ${result.grade}',
                style: theme.textTheme.labelSmall,
              ),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: SelectableText(
              value,
              style: theme.textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}
