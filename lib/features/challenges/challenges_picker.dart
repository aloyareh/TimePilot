import 'dart:math';

import '../../data/local/models/profile.dart';
import '../session/challenge_registry.dart';

/// Pemilih tantangan acak per taskId yang di-cache selama aplikasi berjalan.
class ChallengePicker {
  ChallengePicker([Random? random]) : _random = random ?? Random();

  final Random _random;
  final Map<String, String> _assigned = {};

  String assignedFor(String taskId) {
    return _assigned.putIfAbsent(taskId, () {
      final pool = challengeBuilders.keys.toList()..sort();
      if (pool.isEmpty) return ChallengeType.shake;
      return pool[_random.nextInt(pool.length)];
    });
  }
}
