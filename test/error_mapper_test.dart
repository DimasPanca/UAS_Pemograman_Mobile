import 'package:dompet_sync/app/core/utils/app_exception.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('tabel Supabase yang belum dibuat dijelaskan dengan pesan yang tepat',
      () {
    const error = PostgrestException(
      message: "Could not find the table 'public.categories' in the schema cache",
      code: 'PGRST205',
    );
    expect(ErrorMapper.message(error), contains('supabase/migrations'));
  });
}
