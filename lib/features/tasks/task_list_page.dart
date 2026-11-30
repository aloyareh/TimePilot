import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/currency/currency_controller.dart';
import '../../core/currency/currency_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/time/time_service.dart';
import '../../data/local/models/client.dart';
import '../../data/local/models/task.dart';
import '../auth/auth_controller.dart';
import '../cafes/cafe_entry_card.dart';
import '../earnings/earnings_controller.dart';
import '../earnings/earnings_page.dart';
import '../profile/persona_setup_page.dart';
import '../profile/profile_controller.dart';
import '../session/task_session_page.dart';
import 'task_controller.dart';
import 'task_form_page.dart';

class TaskListPage extends StatefulWidget {
  const TaskListPage({super.key});

  @override
  State<TaskListPage> createState() => _TaskListPageState();
}

class _TaskListPageState extends State<TaskListPage> {
  final _search = TextEditingController();

  TasksController get _tasksCtrl => Get.find<TasksController>();
  ClientsController get _clientsCtrl => Get.find<ClientsController>();
  ProfileController get _profileCtrl => Get.find<ProfileController>();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Widget _brand(ThemeData theme) {
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.r8),
          child: Image.asset('assets/images/logo.png', width: 32, height: 32),
        ),
        const SizedBox(width: AppSpacing.s8),
        Text.rich(
          TextSpan(
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
            children: const [
              TextSpan(
                text: 'Time',
                style: TextStyle(color: AppColors.navy),
              ),
              TextSpan(
                text: 'Pilot',
                style: TextStyle(color: AppColors.orange),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _dropdown({
    required String label,
    required String? value,
    required List<DropdownMenuItem<String?>> items,
    required ValueChanged<String?> onChanged,
  }) {
    return Expanded(
      child: DropdownButtonFormField<String?>(
        key: ValueKey(value),
        initialValue: value,
        isExpanded: true,
        iconSize: 18,
        style: const TextStyle(
          fontSize: 12,
          color: AppColors.navy,
          fontFamily: 'Poppins',
        ),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(fontSize: 12),
          floatingLabelStyle: const TextStyle(fontSize: 12),
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.s4,
            vertical: AppSpacing.s4,
          ),
        ),
        items: items,
        onChanged: onChanged,
      ),
    );
  }

  Widget _sortButton(bool latestFirst) {
    final active = latestFirst ? AppColors.blue : AppColors.navInactive;
    return PopupMenuButton<bool>(
      tooltip: 'Urutkan berdasarkan waktu',
      position: PopupMenuPosition.under,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.r12),
      ),
      onSelected: _tasksCtrl.setSortLatestFirst,
      itemBuilder: (_) => [
        CheckedPopupMenuItem<bool>(
          value: false,
          checked: !latestFirst,
          child: const Text('Waktu terdekat'),
        ),
        CheckedPopupMenuItem<bool>(
          value: true,
          checked: latestFirst,
          child: const Text('Waktu terlama'),
        ),
      ],
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppRadius.r12),
          border: Border.all(
            color: latestFirst ? AppColors.blue : AppColors.surfaceGray,
          ),
        ),
        child: Icon(Icons.swap_vert_rounded, color: active),
      ),
    );
  }

  Widget _filters(
    TaskFilter filter,
    List<Client> clients,
    bool latestFirst,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.s16,
        AppSpacing.s12,
        AppSpacing.s16,
        0,
      ),
      child: Column(
        children: [
          TextField(
            controller: _search,
            onChanged: _tasksCtrl.setQuery,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Cari tugas atau klien\u2026',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: filter.query.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _search.clear();
                        _tasksCtrl.setQuery('');
                      },
                    ),
            ),
          ),
          const SizedBox(height: AppSpacing.s8),
          Row(
            children: [
              _dropdown(
                label: 'Status',
                value: filter.status,
                onChanged: _tasksCtrl.setStatusFilter,
                items: const [
                  DropdownMenuItem(value: null, child: Text('Semua')),
                  DropdownMenuItem(
                    value: TaskStatus.todo,
                    child: Text('Belum'),
                  ),
                  DropdownMenuItem(
                    value: TaskStatus.inProgress,
                    child: Text('Berjalan'),
                  ),
                  DropdownMenuItem(
                    value: TaskStatus.done,
                    child: Text('Selesai'),
                  ),
                ],
              ),
              const SizedBox(width: AppSpacing.s8),
              _dropdown(
                label: 'Klien',
                value: filter.clientId,
                onChanged: _tasksCtrl.setClientFilter,
                items: [
                  const DropdownMenuItem(value: null, child: Text('Semua')),
                  for (final c in clients)
                    DropdownMenuItem(value: c.id, child: Text(c.name)),
                ],
              ),
              const SizedBox(width: AppSpacing.s8),
              _dropdown(
                label: 'Valuta',
                value: filter.currency,
                onChanged: _tasksCtrl.setCurrencyFilter,
                items: [
                  const DropdownMenuItem(value: null, child: Text('Semua')),
                  for (final c in Currencies.all)
                    DropdownMenuItem(value: c, child: Text(c)),
                ],
              ),
              const SizedBox(width: AppSpacing.s8),
              _sortButton(latestFirst),
            ],
          ),
        ],
      ),
    );
  }

  Widget _empty(bool noTasks, TaskFilter filter) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.s24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.assignment_outlined,
            size: 56,
            color: AppColors.navInactive,
          ),
          const SizedBox(height: AppSpacing.s12),
          Text(
            noTasks
                ? 'Belum ada tugas.\nKetuk tombol + untuk menambahkan.'
                : 'Tidak ada tugas yang cocok.',
            textAlign: TextAlign.center,
          ),
          if (filter.isActive) ...[
            const SizedBox(height: AppSpacing.s12),
            TextButton(
              onPressed: () {
                _search.clear();
                _tasksCtrl.resetFilter();
              },
              child: const Text('Reset filter'),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(titleSpacing: AppSpacing.s16, title: _brand(theme)),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Get.to(() => const TaskFormPage()),
        tooltip: 'Tugas baru',
        backgroundColor: AppColors.blue,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
      body: Obx(() {
        final all = _tasksCtrl.tasks;
        final tasks = _tasksCtrl.filteredTasks;
        final clients = _clientsCtrl.clients;
        final filter = _tasksCtrl.filter.value;
        final latestFirst = _tasksCtrl.sortLatestFirst.value;
        final home = _profileCtrl.homeZone;
        final byId = {for (final c in clients) c.id: c};

        return CustomScrollView(
          slivers: [
            const SliverToBoxAdapter(child: _DashboardHeader()),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.s16,
                  AppSpacing.s24,
                  AppSpacing.s16,
                  0,
                ),
                child: Row(
                  children: [
                    Text('Daftar Tugas', style: theme.textTheme.titleMedium),
                    const SizedBox(width: AppSpacing.s8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.s8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.blue.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(AppRadius.r12),
                      ),
                      child: Text(
                        '${tasks.length}',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: AppColors.blue,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: _filters(filter, clients.toList(), latestFirst),
            ),
            if (tasks.isEmpty)
              SliverToBoxAdapter(
                child: Center(child: _empty(all.isEmpty, filter)),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.s16,
                  AppSpacing.s12,
                  AppSpacing.s16,
                  88,
                ),
                sliver: SliverList.builder(
                  itemCount: tasks.length,
                  itemBuilder: (context, i) => _TaskCard(
                    task: tasks[i],
                    client: byId[tasks[i].clientId],
                    homeZone: home,
                  ),
                ),
              ),
          ],
        );
      }),
    );
  }
}

class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader();

  String _duration(int seconds) {
    final h = seconds ~/ 3600;
    final m = (seconds % 3600) ~/ 60;
    return h == 0 ? '${m}m' : '${h}j ${m}m';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authCtrl = Get.find<AuthController>();
    final tasksCtrl = Get.find<TasksController>();
    final earningsCtrl = Get.find<EarningsController>();
    final currencyCtrl = Get.find<CurrencyController>();

    return Obx(() {
      final user = authCtrl.user.value;
      final tasks = tasksCtrl.tasks;
      final earnings = earningsCtrl.rows;
      final idrPerUsd = currencyCtrl.rates.value?.perUsd['IDR'];

      final name = (user?.fullName ?? user?.username ?? '').trim();
      final done = tasks.where((t) => t.status == TaskStatus.done).length;
      final seconds = earnings.fold<int>(0, (a, e) => a + e.totalSeconds);
      final late = earnings.fold<int>(0, (a, e) => a + e.lateMinutes);

      return Padding(
        padding: const EdgeInsets.all(AppSpacing.s16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              name.isEmpty ? 'Selamat Datang' : 'Selamat Datang, $name',
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: AppSpacing.s16),
            const CafeEntryCard(),
            const SizedBox(height: AppSpacing.s16),
            Container(
              padding: const EdgeInsets.all(AppSpacing.s16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(AppRadius.r24),
                boxShadow: AppShadows.soft,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Ringkasan Statistik',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.s12),
                  Row(
                    children: [
                      Expanded(
                        child: _StatTile(
                          icon: Icons.check_rounded,
                          color: AppColors.success,
                          label: 'Tugas Selesai',
                          value: '$done / ${tasks.length}',
                          unit: 'Tugas',
                        ),
                      ),
                      const SizedBox(width: AppSpacing.s12),
                      Expanded(
                        child: _StatTile(
                          icon: Icons.schedule_rounded,
                          color: AppColors.error,
                          label: 'Keterlambatan',
                          value: '$late',
                          unit: 'Menit',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.s12),
                  Row(
                    children: [
                      Expanded(
                        child: _StatTile(
                          icon: Icons.timer_outlined,
                          color: AppColors.blue,
                          label: 'Waktu Kerja',
                          value: _duration(seconds),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.s12),
                      Expanded(
                        child: _StatTile(
                          icon: Icons.currency_exchange_rounded,
                          color: AppColors.warning,
                          label: 'Kurs 1 USD',
                          value: idrPerUsd == null
                              ? '-'
                              : formatMoney(idrPerUsd, Currencies.idr),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.s24),
            Text('Menu Utama', style: theme.textTheme.titleMedium),
            const SizedBox(height: AppSpacing.s12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _MenuTile(
                    icon: Icons.add_rounded,
                    color: AppColors.blue,
                    title: 'Tambah Tugas',
                    onTap: () => Get.to(() => const TaskFormPage()),
                  ),
                ),
                const SizedBox(width: AppSpacing.s8),
                Expanded(
                  child: _MenuTile(
                    icon: Icons.payments_outlined,
                    color: AppColors.success,
                    title: 'Pendapatan',
                    onTap: () => Get.to(() => const EarningsPage()),
                  ),
                ),
                const SizedBox(width: AppSpacing.s8),
                Expanded(
                  child: _MenuTile(
                    icon: Icons.person_outline_rounded,
                    color: AppColors.orange,
                    title: 'Atur Persona',
                    onTap: () =>
                        Get.to(() => const PersonaSetupPage(onboarding: false)),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    });
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
    this.unit,
  });

  final IconData icon;
  final Color color;
  final String label;
  final String value;
  final String? unit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s8,
        vertical: AppSpacing.s12,
      ),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppRadius.r16),
        border: Border.all(color: AppColors.surfaceGray),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: AppColors.surfaceGray,
              borderRadius: BorderRadius.circular(AppRadius.r8),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: AppSpacing.s8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: theme.textTheme.labelSmall?.copyWith(fontSize: 10),
                  ),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text.rich(
                    TextSpan(
                      text: value,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.navy,
                      ),
                      children: [
                        if (unit != null)
                          TextSpan(
                            text: ' $unit',
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontSize: 10,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final radius = BorderRadius.circular(AppRadius.r16);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.s4,
            vertical: AppSpacing.s12,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: AppColors.surfaceGray,
                  borderRadius: BorderRadius.circular(AppRadius.r12),
                ),
                child: Icon(icon, color: color, size: 32),
              ),
              const SizedBox(height: AppSpacing.s8),
              for (final word in title.split(' '))
                SizedBox(
                  width: double.infinity,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      word,
                      maxLines: 1,
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.navy,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TaskCard extends StatelessWidget {
  const _TaskCard({
    required this.task,
    required this.client,
    required this.homeZone,
  });

  final Task task;
  final Client? client;
  final String homeZone;

  Future<void> _confirmDelete(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus tugas?'),
        content: Text('"${task.title}" akan dihapus beserta alarmnya.'),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Get.back(result: true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok == true) await Get.find<TasksController>().remove(task.id);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tasksCtrl = Get.find<TasksController>();
    final done = task.status == TaskStatus.done;
    final running = task.status == TaskStatus.inProgress;
    final overdue =
        task.status == TaskStatus.todo &&
        task.deadlineUtc.isBefore(DateTime.now().toUtc());
    final clientZone = client?.timezoneId ?? homeZone;
    final dual = TimeService.dual(
      task.deadlineUtc,
      homeZone: homeZone,
      clientZone: clientZone,
    );
    final sameZone = clientZone == homeZone;
    final c = client;

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.s8),
      child: ListTile(
        onTap: () => Get.to(() => TaskFormPage(task: task)),
        leading: Checkbox(
          value: done,
          onChanged: (v) => tasksCtrl.setStatus(
            task,
            v == true ? TaskStatus.done : TaskStatus.todo,
          ),
        ),
        title: Text(
          task.title,
          style: theme.textTheme.titleSmall?.copyWith(
            decoration: done ? TextDecoration.lineThrough : null,
            color: done ? AppColors.navInactive : AppColors.navy,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: AppSpacing.s4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                c == null
                    ? 'Klien tidak ditemukan'
                    : '${c.name} \u00B7 ${formatMoney(c.hourlyRate, c.currency)}/jam',
                style: theme.textTheme.bodySmall,
              ),
              if (sameZone)
                Text(dual.home, style: theme.textTheme.bodySmall)
              else ...[
                Text('Klien: ${dual.client}', style: theme.textTheme.bodySmall),
                Text('Kamu:  ${dual.home}', style: theme.textTheme.bodySmall),
              ],
              if (running)
                Text(
                  'Sedang berjalan',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: AppColors.blue,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              if (overdue)
                Text(
                  'Terlewat',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: AppColors.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
        ),
        isThreeLine: true,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!done)
              IconButton(
                icon: Icon(
                  running ? Icons.timer : Icons.play_circle_outline,
                  color: AppColors.blue,
                ),
                tooltip: running ? 'Buka timer' : 'Mulai sesi',
                onPressed: () =>
                    Get.to(() => TaskSessionPage(taskId: task.id)),
              ),
            IconButton(
              icon: const Icon(Icons.delete_outline),
              color: AppColors.navInactive,
              tooltip: 'Hapus',
              onPressed: () => _confirmDelete(context),
            ),
          ],
        ),
      ),
    );
  }
}
