import 'package:dompet_sync/app/core/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('EmptyState menampilkan judul, pesan, dan tombol aksi',
      (tester) async {
    var tapped = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EmptyState(
            icon: Icons.inbox_rounded,
            title: 'Belum ada data',
            message: 'Tambahkan data pertama kamu',
            actionLabel: 'Tambah',
            onAction: () => tapped = true,
          ),
        ),
      ),
    );

    expect(find.text('Belum ada data'), findsOneWidget);
    expect(find.text('Tambahkan data pertama kamu'), findsOneWidget);

    await tester.tap(find.text('Tambah'));
    expect(tapped, isTrue);
  });
}
