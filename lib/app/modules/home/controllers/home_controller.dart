import 'package:get/get.dart';

import '../../../core/utils/formatters.dart';
import '../../../data/services/auth_service.dart';

class HomeController extends GetxController {
  final _auth = Get.find<AuthService>();

  String get greeting => Fmt.greeting();
  String get displayName => _auth.displayName;
  String? get avatarUrl => _auth.avatarUrl;
}
