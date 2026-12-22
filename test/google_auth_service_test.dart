import 'package:dompet_sync/app/core/utils/app_exception.dart';
import 'package:dompet_sync/app/data/services/google_auth_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart';

/// Mencatat panggilan ke Google. Panggilan yang memunculkan dialog dicatat
/// di [dialogs].
class _FakePlatform extends GoogleSignInPlatform {
  final requests = <AuthorizationRequestDetails>[];
  final dialogs = <String>[];
  final cleared = <String>[];
  var hasPermission = true;

  @override
  Future<void> init(InitParameters params) async {}

  @override
  Future<AuthenticationResults?> attemptLightweightAuthentication(
    AttemptLightweightAuthenticationParameters params,
  ) async {
    dialogs.add('ringan');
    return null;
  }

  @override
  bool supportsAuthenticate() => true;

  @override
  Future<AuthenticationResults> authenticate(
    AuthenticateParameters params,
  ) async {
    dialogs.add('pilih akun');
    return const AuthenticationResults(
      user: GoogleSignInUserData(email: 'baru@x.id', id: '1'),
      authenticationTokens: AuthenticationTokenData(idToken: 'id'),
    );
  }

  @override
  Future<ClientAuthorizationTokenData?> clientAuthorizationTokensForScopes(
    ClientAuthorizationTokensForScopesParameters params,
  ) async {
    requests.add(params.request);
    if (params.request.promptIfUnauthorized) dialogs.add('izin');
    return hasPermission || params.request.promptIfUnauthorized
        ? const ClientAuthorizationTokenData(accessToken: 'token')
        : null;
  }

  @override
  Future<void> clearAuthorizationToken(
    ClearAuthorizationTokenParams params,
  ) async =>
      cleared.add(params.accessToken);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Service extends GoogleAuthService {
  @override
  bool get isConfigured => true;
}

void main() {
  final platform = _FakePlatform();
  late GoogleAuthService google;

  setUpAll(() async {
    GoogleSignInPlatform.instance = platform;
    google = await _Service().init();
  });

  setUp(() {
    platform
      ..requests.clear()
      ..dialogs.clear()
      ..cleared.clear()
      ..hasPermission = true;
  });

  test('sinkron otomatis memakai akun tersimpan tanpa dialog', () async {
    final token = await google.accessTokenFor(
      const ['s'],
      interactive: false,
      email: 'dimas@x.id',
    );
    expect(token, 'token');
    expect(platform.requests.single.email, 'dimas@x.id');
    expect(platform.dialogs, isEmpty);
  });

  test('izin dicabut: sinkron otomatis gagal dengan pesan, tanpa dialog',
      () async {
    platform.hasPermission = false;
    await expectLater(
      google.accessTokenFor(const ['s'], interactive: false, email: 'a@x.id'),
      throwsA(isA<AppException>()),
    );
    expect(platform.dialogs, isEmpty);
  });

  test('menghubungkan pertama kali menampilkan pilih akun lalu izin', () async {
    platform.hasPermission = false;
    await google.accessTokenFor(const ['s'], interactive: true);
    expect(platform.dialogs, ['pilih akun', 'izin']);
    expect(platform.requests.last.email, 'baru@x.id');
    expect(google.account?.email, 'baru@x.id');
  });

  test('membuang token lama tidak memunculkan dialog', () async {
    await google.clearToken('basi');
    expect(platform.cleared, ['basi']);
    expect(platform.dialogs, isEmpty);
  });
}
