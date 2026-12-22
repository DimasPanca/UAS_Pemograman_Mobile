import 'package:dompet_sync/app/data/services/gmail_quota.dart';
import 'package:flutter_test/flutter_test.dart';

/// Jam palsu: "tidur" langsung memajukan waktu, jadi test tidak menunggu.
class FakeClock {
  Duration time = Duration.zero;
  final sleeps = <Duration>[];

  Duration elapsed() => time;

  Future<void> sleep(Duration d) async {
    sleeps.add(d);
    time += d;
  }
}

void main() {
  late FakeClock clock;
  late GmailQuota quota;

  setUp(() {
    clock = FakeClock();
    quota = GmailQuota(elapsed: clock.elapsed, sleep: clock.sleep);
  });

  test('90 email pertama (5.400 unit) langsung jalan tanpa menunggu', () async {
    await Future.wait(List.generate(90, (_) => quota.acquire(60)));
    expect(clock.sleeps, isEmpty);
  });

  test('150 email tidak pernah melewati batas dalam 60 detik mana pun',
      () async {
    final starts = <Duration>[];
    await Future.wait(List.generate(150, (_) async {
      await quota.acquire(60);
      starts.add(clock.time);
    }));

    expect(starts, hasLength(150));
    for (final s in starts) {
      final inWindow =
          starts.where((t) => t >= s && t < s + const Duration(minutes: 1));
      expect(inWindow.length * 60, lessThanOrEqualTo(5400));
    }
  });

  test('memberi tahu berapa lama harus menunggu saat kuota habis', () async {
    final waits = <Duration>[];
    await quota.acquire(5400);
    clock.time = const Duration(seconds: 15);
    await quota.acquire(60, onWait: waits.add);
    expect(waits, [const Duration(seconds: 45)]);
  });
}
