import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/app_bindings.dart';
import 'core/env.dart';
import 'core/navigation.dart';
import 'core/navigation/main_shell.dart';
import 'core/notifications/notification_service.dart';
import 'core/theme/app_theme.dart';
import 'data/local/hive_boxes.dart';
import 'data/local/models/profile.dart';
import 'data/models/app_user.dart';
import 'features/auth/auth_controller.dart';
import 'features/auth/auth_gate.dart';
import 'features/challenges/balance_challenge_page.dart';
import 'features/challenges/math_challenge_page.dart';
import 'features/challenges/puzzle_challenge_page.dart';
import 'features/challenges/shake_challenge_page.dart';
import 'features/profile/persona_gate.dart';
import 'features/session/challenge_registry.dart';
import 'features/session/task_session_page.dart';
import 'features/sync/sync_widgets.dart';
import 'features/tasks/task_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await HiveBoxes.init();
  Env.assertConfigured();
  await Supabase.initialize(
    url: Env.supabaseUrl,
    publishableKey: Env.supabasePublishableKey,
  );

  challengeBuilders[ChallengeType.shake] = (context, difficulty) =>
      ShakeChallengePage(difficulty: difficulty);
  challengeBuilders[ChallengeType.balance] = (context, difficulty) =>
      BalanceChallengePage(difficulty: difficulty);
  challengeBuilders[ChallengeType.puzzle] = (context, difficulty) =>
      PuzzleChallengePage(difficulty: difficulty);
  challengeBuilders[ChallengeType.math] = (context, difficulty) =>
      MathChallengePage(difficulty: difficulty);

  AppBindings().dependencies();
  runApp(const MainApp());
}

class MainApp extends StatefulWidget {
  const MainApp({super.key});

  @override
  State<MainApp> createState() => _MainAppState();
}

class _MainAppState extends State<MainApp> {
  String? _pendingTaskId;
  late final Future<void> _notifReady;
  Worker? _authWorker;
  String? _lastUid;

  AuthController get _auth => Get.find<AuthController>();
  NotificationService get _notif => Get.find<NotificationService>();

  @override
  void initState() {
    super.initState();
    _notifReady = _notif.init(onSelect: _openTask).catchError((Object _) {});
    _lastUid = _auth.currentUserId;
    _authWorker = ever<AppUser?>(_auth.user, (next) {
      if (next != null) _flushPending();
      final nextUid = next?.id;
      if (nextUid != _lastUid) {
        final prevUid = _lastUid;
        _lastUid = nextUid;
        _onUserChanged(prevUid, nextUid);
      }
    });
    if (_lastUid != null) {
      _onUserChanged(null, _lastUid);
    }
    _handleLaunch();
  }

  @override
  void dispose() {
    _authWorker?.dispose();
    super.dispose();
  }

  Future<void> _onUserChanged(String? prev, String? next) async {
    await _notifReady;
    if (next == null) {
      if (prev != null) {
        try {
          await _notif.cancelAll();
        } catch (_) {}
      }
      return;
    }
    final tasksCtrl = Get.find<TasksController>();
    await tasksCtrl.resyncAlarms(tasksCtrl.tasks);
  }

  Future<void> _handleLaunch() async {
    await _notifReady;
    final launched = await _notif.launchPayload();
    if (launched != null) await _openTask(launched);
  }

  Future<void> _openTask(String? taskId) async {
    if (taskId == null) return;
    _pendingTaskId = taskId;
    if (!_auth.isRestoring.value) {
      _flushPending();
      return;
    }
    late final Worker w;
    w = ever<bool>(_auth.isRestoring, (restoring) {
      if (!restoring) {
        w.dispose();
        _flushPending();
      }
    });
  }

  void _flushPending() {
    final id = _pendingTaskId;
    if (id == null) return;
    if (_auth.user.value == null) return;
    final nav = rootNavigatorKey.currentState;
    if (nav == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _flushPending());
      return;
    }
    _pendingTaskId = null;
    nav.push(
      MaterialPageRoute<void>(
        builder: (_) => TaskSessionPage(taskId: id, autoStart: true),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      scaffoldMessengerKey: rootMessengerKey,
      navigatorKey: rootNavigatorKey,
      theme: AppTheme.light,
      debugShowCheckedModeBanner: false,
      home: const AuthGate(
        child: SyncLifecycle(child: PersonaGate(child: MainShell())),
      ),
    );
  }
}
