import 'package:get/get.dart';

import '../../core/notifications/notification_service.dart';
import '../../data/local/models/client.dart';
import '../../data/local/models/task.dart';
import '../../data/remote/persona_remote.dart';
import '../../data/repositories/client_repository.dart';
import '../../data/repositories/task_repository.dart';
import '../auth/auth_controller.dart';

/// ID notifikasi yang stabil dari ID tugas (uuid) -> int 28-bit.
int taskAlarmId(String taskId) {
  final hex = taskId.replaceAll('-', '');
  if (hex.length >= 7) {
    final v = int.tryParse(hex.substring(0, 7), radix: 16);
    if (v != null) return v;
  }
  return taskId.hashCode & 0x7fffffff;
}

class TaskFilter {
  const TaskFilter({
    this.query = '',
    this.status,
    this.clientId,
    this.currency,
  });

  final String query;
  final String? status;
  final String? clientId;
  final String? currency;

  bool get isActive =>
      query.trim().isNotEmpty ||
      status != null ||
      clientId != null ||
      currency != null;
}

/// Fungsi murni agar mudah diuji. Semua kriteria digabung dengan AND.
List<Task> applyTaskFilter(
  List<Task> tasks,
  Map<String, Client> clients,
  TaskFilter f,
) {
  final q = f.query.trim().toLowerCase();
  return tasks.where((t) {
    final c = clients[t.clientId];
    if (f.status != null && t.status != f.status) return false;
    if (f.clientId != null && t.clientId != f.clientId) return false;
    if (f.currency != null && c?.currency != f.currency) return false;
    if (q.isNotEmpty) {
      final hay = '${t.title} ${c?.name ?? ''}'.toLowerCase();
      if (!hay.contains(q)) return false;
    }
    return true;
  }).toList();
}

List<Task> sortTasksLatestFirst(List<Task> tasks) {
  final copy = [...tasks];
  copy.sort((a, b) {
    final da = a.status == TaskStatus.done ? 1 : 0;
    final db = b.status == TaskStatus.done ? 1 : 0;
    if (da != db) return da - db;
    return b.deadlineUtc.compareTo(a.deadlineUtc);
  });
  return copy;
}

/// Controller GetX untuk daftar klien milik pengguna yang sedang login.
class ClientsController extends GetxController {
  ClientsController({
    ClientRepository? repository,
    PersonaRemote? remote,
    AuthController? auth,
  }) : _repo = repository ?? Get.find<ClientRepository>(),
       _remote = remote ?? Get.find<PersonaRemote>(),
       _auth = auth ?? Get.find<AuthController>();

  final ClientRepository _repo;
  final PersonaRemote _remote;
  final AuthController _auth;

  final clients = <Client>[].obs;

  String get _uid {
    final uid = _auth.currentUserId;
    if (uid == null) throw StateError('Belum login.');
    return uid;
  }

  @override
  void onInit() {
    super.onInit();
    reload();
    ever(_auth.user, (_) => reload());
  }

  void reload() {
    final uid = _auth.currentUserId;
    clients.assignAll(uid == null ? const <Client>[] : _repo.getAll(uid));
  }

  Client? getById(String id) => _repo.getById(id);

  Future<void> add(Client client) async {
    final uid = _uid;
    final owned = client.withOwner(uid);
    await _repo.save(owned);
    clients.assignAll(_repo.getAll(uid));
    _remote.pushClient(owned);
  }

  Future<void> remove(String id) async {
    final uid = _uid;
    await _repo.delete(id);
    clients.assignAll(_repo.getAll(uid));
    _remote.deleteClient(id);
  }
}

/// Controller GetX untuk tugas, filter/sort, dan sinkronisasi alarm notifikasi.
class TasksController extends GetxController {
  TasksController({
    TaskRepository? repository,
    ClientsController? clients,
    NotificationService? notifications,
    AuthController? auth,
  }) : _repo = repository ?? Get.find<TaskRepository>(),
       _clients = clients ?? Get.find<ClientsController>(),
       _notifications = notifications ?? Get.find<NotificationService>(),
       _auth = auth ?? Get.find<AuthController>();

  final TaskRepository _repo;
  final ClientsController _clients;
  final NotificationService _notifications;
  final AuthController _auth;

  final tasks = <Task>[].obs;
  final filter = const TaskFilter().obs;
  final sortLatestFirst = false.obs;

  String get _uid {
    final uid = _auth.currentUserId;
    if (uid == null) throw StateError('Belum login.');
    return uid;
  }

  @override
  void onInit() {
    super.onInit();
    reload();
    ever(_auth.user, (_) => reload());
  }

  void reload() {
    final uid = _auth.currentUserId;
    tasks.assignAll(uid == null ? const <Task>[] : _sorted(_repo.getAll(uid)));
  }

  List<Task> get filteredTasks {
    final byId = {for (final c in _clients.clients) c.id: c};
    final filtered = applyTaskFilter(tasks, byId, filter.value);
    if (!sortLatestFirst.value) return filtered;
    return sortTasksLatestFirst(filtered);
  }

  void setQuery(String q) => filter.value = TaskFilter(
    query: q,
    status: filter.value.status,
    clientId: filter.value.clientId,
    currency: filter.value.currency,
  );

  void setStatusFilter(String? s) => filter.value = TaskFilter(
    query: filter.value.query,
    status: s,
    clientId: filter.value.clientId,
    currency: filter.value.currency,
  );

  void setClientFilter(String? c) => filter.value = TaskFilter(
    query: filter.value.query,
    status: filter.value.status,
    clientId: c,
    currency: filter.value.currency,
  );

  void setCurrencyFilter(String? c) => filter.value = TaskFilter(
    query: filter.value.query,
    status: filter.value.status,
    clientId: filter.value.clientId,
    currency: c,
  );

  void resetFilter() => filter.value = const TaskFilter();

  void setSortLatestFirst(bool value) => sortLatestFirst.value = value;

  static List<Task> _sorted(List<Task> list) {
    final copy = [...list];
    copy.sort((a, b) {
      final da = a.status == TaskStatus.done ? 1 : 0;
      final db = b.status == TaskStatus.done ? 1 : 0;
      if (da != db) return da - db;
      return a.deadlineUtc.compareTo(b.deadlineUtc);
    });
    return copy;
  }

  Future<void> save(Task task) async {
    final uid = _uid;
    final owned = task.withOwner(uid);
    await _repo.save(owned);
    await _syncAlarm(owned);
    tasks.assignAll(_sorted(_repo.getAll(uid)));
  }

  Future<void> setStatus(Task task, String status) =>
      save(_copy(task, status: status));

  Future<void> remove(String id) async {
    final uid = _uid;
    await _repo.delete(id);
    try {
      await _notifications.init();
      await _notifications.cancel(taskAlarmId(id));
    } catch (_) {}
    tasks.assignAll(_sorted(_repo.getAll(uid)));
  }

  Task _copy(Task t, {String? status}) => Task(
    id: t.id,
    title: t.title,
    clientId: t.clientId,
    deadlineUtc: t.deadlineUtc,
    status: status ?? t.status,
    createdAt: t.createdAt,
    updatedAt: DateTime.now().toUtc(),
    isDeleted: t.isDeleted,
    ownerId: t.ownerId,
  );

  Future<void> resyncAlarms(List<Task> source) async {
    try {
      await _notifications.init();
      final now = DateTime.now().toUtc();
      for (final t in source) {
        if (t.status != TaskStatus.todo || !t.deadlineUtc.isAfter(now)) continue;
        final client = _clients.getById(t.clientId);
        await _notifications.scheduleAt(
          id: taskAlarmId(t.id),
          whenUtc: t.deadlineUtc,
          title: t.title,
          body: client == null ? null : 'Klien: ${client.name}',
          payload: t.id,
        );
      }
    } catch (_) {}
  }

  Future<void> _syncAlarm(Task t) async {
    try {
      await _notifications.init();
      final id = taskAlarmId(t.id);
      if (t.isDeleted ||
          t.status == TaskStatus.done ||
          t.status == TaskStatus.inProgress) {
        await _notifications.cancel(id);
        return;
      }
      final client = _clients.getById(t.clientId);
      final scheduled = await _notifications.scheduleAt(
        id: id,
        whenUtc: t.deadlineUtc,
        title: t.title,
        body: client == null ? null : 'Klien: ${client.name}',
        payload: t.id,
      );
      if (!scheduled) {
        await _notifications.cancel(id);
      }
    } catch (_) {}
  }
}
