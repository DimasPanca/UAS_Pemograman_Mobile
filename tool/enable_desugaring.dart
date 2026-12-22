// Mengaktifkan core library desugaring di android/app/build.gradle(.kts).
// Dibutuhkan oleh flutter_local_notifications.
//
// Jalankan sekali dari root proyek:
//   dart run tool/enable_desugaring.dart
//
// Aman dijalankan berulang kali.
import 'dart:io';

const _desugarVersion = '2.1.4';

void main() {
  final kts = File('android/app/build.gradle.kts');
  final groovy = File('android/app/build.gradle');

  if (kts.existsSync()) {
    _patch(
      kts,
      flag: 'isCoreLibraryDesugaringEnabled = true',
      dependency:
          'coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:$_desugarVersion")',
    );
  } else if (groovy.existsSync()) {
    _patch(
      groovy,
      flag: 'coreLibraryDesugaringEnabled true',
      dependency:
          "coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:$_desugarVersion'",
    );
  } else {
    stderr.writeln(
      'File android/app/build.gradle(.kts) tidak ditemukan. '
      'Jalankan "flutter create ." terlebih dahulu.',
    );
    exitCode = 1;
  }
}

void _patch(File file, {required String flag, required String dependency}) {
  var text = file.readAsStringSync();
  var changed = false;

  if (!text.contains('CoreLibraryDesugaringEnabled') &&
      !text.contains('coreLibraryDesugaringEnabled')) {
    final match = RegExp(r'compileOptions\s*\{').firstMatch(text);
    if (match == null) {
      stderr.writeln('Blok compileOptions tidak ditemukan di ${file.path}.');
      exitCode = 1;
      return;
    }
    text = text.replaceRange(
      match.end,
      match.end,
      '\n        $flag',
    );
    changed = true;
  }

  if (!text.contains('desugar_jdk_libs')) {
    final deps = RegExp(r'\ndependencies\s*\{').firstMatch(text);
    if (deps != null) {
      text = text.replaceRange(deps.end, deps.end, '\n    $dependency');
    } else {
      text = '$text\ndependencies {\n    $dependency\n}\n';
    }
    changed = true;
  }

  if (changed) {
    file.writeAsStringSync(text);
    stdout.writeln('Desugaring diaktifkan di ${file.path}.');
  } else {
    stdout.writeln('Desugaring sudah aktif di ${file.path}. Tidak ada perubahan.');
  }
}
