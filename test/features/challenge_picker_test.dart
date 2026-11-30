import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:time_pilot/data/local/models/profile.dart';
import 'package:time_pilot/features/challenges/challenges_picker.dart';
import 'package:time_pilot/features/session/challenge_registry.dart';

Widget _dummy(BuildContext c, int d) => const SizedBox();

void main() {
  setUp(challengeBuilders.clear);
  tearDown(challengeBuilders.clear);

  test('hanya memilih dari tantangan yang terdaftar', () {
    challengeBuilders[ChallengeType.shake] = _dummy;
    challengeBuilders[ChallengeType.balance] = _dummy;
    final picker = ChallengePicker(Random(7));

    final seen = <String>{};
    for (var i = 0; i < 100; i++) {
      seen.add(picker.assignedFor('task-$i'));
    }
    expect(seen, {ChallengeType.shake, ChallengeType.balance});
    expect(seen.contains(ChallengeType.memory), isFalse);
  });

  test('pilihan untuk satu tugas tidak berubah saat dibaca ulang', () {
    challengeBuilders[ChallengeType.shake] = _dummy;
    challengeBuilders[ChallengeType.balance] = _dummy;
    final picker = ChallengePicker();

    final first = picker.assignedFor('t1');
    for (var i = 0; i < 20; i++) {
      expect(picker.assignedFor('t1'), first);
    }
  });

  test('registry kosong -> fallback shake', () {
    final picker = ChallengePicker();
    expect(picker.assignedFor('t1'), ChallengeType.shake);
  });

  test('tantangan baru yang didaftarkan otomatis ikut undian', () {
    challengeBuilders[ChallengeType.shake] = _dummy;
    challengeBuilders[ChallengeType.balance] = _dummy;
    challengeBuilders[ChallengeType.memory] = _dummy;
    final picker = ChallengePicker(Random(3));

    final seen = {
      for (var i = 0; i < 200; i++) picker.assignedFor('t$i'),
    };
    expect(seen, {
      ChallengeType.shake,
      ChallengeType.balance,
      ChallengeType.memory,
    });
  });
}
