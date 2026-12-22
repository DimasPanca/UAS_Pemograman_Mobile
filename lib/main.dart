import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:get/get.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/core/config/env.dart';
import 'app/core/theme/app_theme.dart';
import 'app/data/repositories/category_repository.dart';
import 'app/data/repositories/transaction_repository.dart';
import 'app/data/services/auth_service.dart';
import 'app/data/services/bank_import_service.dart';
import 'app/data/services/budget_watcher.dart';
import 'app/data/services/gmail_service.dart';
import 'app/data/services/google_auth_service.dart';
import 'app/data/services/local_db_service.dart';
import 'app/data/services/notification_service.dart';
import 'app/data/services/storage_service.dart';
import 'app/data/services/sync_service.dart';
import 'app/routes/app_pages.dart';
import 'app/routes/app_routes.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID');

  await Supabase.initialize(
    url: Env.supabaseUrl,
    publishableKey: Env.supabasePublishableKey,
  );

  await Get.putAsync(() => StorageService().init(), permanent: true);
  await Get.putAsync(() => GoogleAuthService().init(), permanent: true);
  Get.put(AuthService(), permanent: true);

  // Data transaksi dan kategori
  await Get.putAsync(() => LocalDbService().init(), permanent: true);
  Get.put(CategoryRepository(), permanent: true);
  Get.put(TransactionRepository(), permanent: true);
  Get.put(SyncService(), permanent: true);

  // Impor otomatis email BCA, notifikasi, dan pemantau anggaran
  await Get.putAsync(() => NotificationService().init(), permanent: true);
  Get.put(GmailService().init(), permanent: true);
  Get.put(BankImportService(), permanent: true);
  Get.put(BudgetWatcher(), permanent: true);

  runApp(const DompetSyncApp());
}

class DompetSyncApp extends StatelessWidget {
  const DompetSyncApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: Env.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: Get.find<StorageService>().themeMode,
      initialRoute: AppRoutes.splash,
      getPages: AppPages.pages,
      defaultTransition: Transition.cupertino,
      locale: const Locale('id', 'ID'),
      fallbackLocale: const Locale('en', 'US'),
      supportedLocales: const [Locale('id', 'ID'), Locale('en', 'US')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
    );
  }
}
