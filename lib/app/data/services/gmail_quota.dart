import 'dart:async';

/// Pembatas pemakaian kuota Gmail API.
///
/// Google membatasi 6.000 unit per menit untuk setiap pengguna, dan membaca
/// satu email lengkap memakai 60 unit. Kelas ini mencatat pemakaian 60 detik
/// terakhir, lalu menahan permintaan berikutnya sampai kuotanya cukup.
class GmailQuota {
  GmailQuota({
    this.unitsPerWindow = 5400,
    Duration Function()? elapsed,
    Future<void> Function(Duration)? sleep,
  })  : _elapsed = elapsed ?? _startStopwatch(),
        _sleep = sleep ?? Future<void>.delayed;

  static const window = Duration(minutes: 1);

  /// Sengaja 10% di bawah batas Google supaya ada ruang aman.
  final int unitsPerWindow;

  final Duration Function() _elapsed;
  final Future<void> Function(Duration) _sleep;
  static Duration Function() _startStopwatch() {
    final watch = Stopwatch()..start();
    return () => watch.elapsed;
  }

  final _used = <({Duration at, int units})>[];
  Future<void> _queue = Future.value();

  /// Memesan [units]. Permintaan dilayani berurutan, sehingga beberapa
  /// permintaan yang datang bersamaan tidak bisa melewati batas.
  Future<void> acquire(int units, {void Function(Duration wait)? onWait}) =>
      _queue = _queue.then((_) => _reserve(units, onWait));

  Future<void> _reserve(int units, void Function(Duration)? onWait) async {
    while (true) {
      final now = _elapsed();
      _used.removeWhere((u) => now - u.at >= window);
      final total = _used.fold(0, (sum, u) => sum + u.units);
      if (_used.isEmpty || total + units <= unitsPerWindow) {
        _used.add((at: now, units: units));
        return;
      }
      final wait = window - (now - _used.first.at);
      onWait?.call(wait);
      await _sleep(wait);
    }
  }
}
