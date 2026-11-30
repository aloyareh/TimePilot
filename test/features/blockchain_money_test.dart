import 'package:flutter_test/flutter_test.dart';
import 'package:time_pilot/features/session/session_money.dart';

void main() {
  group('computeSessionMoney', () {
    test('1 jam, tarif 20, telat 15 menit: kotor 20, denda 5, bersih 15', () {
      final m = computeSessionMoney(
        durationSeconds: 3600,
        lateMinutes: 15,
        hourlyRate: 20,
        currency: 'GBP',
      );
      expect(m.gross, closeTo(20, 1e-9));
      expect(m.penalty, closeTo(5, 1e-9));
      expect(m.net, closeTo(15, 1e-9));
      expect(m.netMinor, 1500);
    });

    test('tepat waktu: tanpa denda', () {
      final m = computeSessionMoney(
        durationSeconds: 1800,
        lateMinutes: 0,
        hourlyRate: 10,
        currency: 'USD',
      );
      expect(m.penalty, 0);
      expect(m.net, closeTo(5, 1e-9));
    });

    test('denda lebih besar dari pendapatan: bersih dibatasi 0', () {
      final m = computeSessionMoney(
        durationSeconds: 60,
        lateMinutes: 120,
        hourlyRate: 10,
        currency: 'USD',
      );
      expect(m.net, 0);
      expect(m.netMinor, 0);
    });
  });
}