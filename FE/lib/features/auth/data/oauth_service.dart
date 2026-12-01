import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:kakao_flutter_sdk_user/kakao_flutter_sdk_user.dart';
import '../../../core/config/app_config.dart';

class OAuthResult {
  const OAuthResult.token(String this.token) : error = null;
  const OAuthResult.cancelled() : token = null, error = null;
  const OAuthResult.failed(String this.error) : token = null;

  final String? token;
  final String? error;
}

class OAuthService {
  static final _google = GoogleSignIn(
    clientId: AppConfig.googleClientId.isNotEmpty ? AppConfig.googleClientId : null,
    serverClientId: AppConfig.googleServerClientId.isNotEmpty
        ? AppConfig.googleServerClientId
        : null,
    scopes: ['email', 'profile'],
  );

  static bool get googleConfigured => AppConfig.googleServerClientId.isNotEmpty;

  static Future<OAuthResult> signInWithGoogle() async {
    if (!googleConfigured) {
      return const OAuthResult.failed('구글 로그인 설정이 아직 끝나지 않았어요.');
    }
    try {
      final account = await _google.signIn();
      if (account == null) return const OAuthResult.cancelled();
      final idToken = (await account.authentication).idToken;
      if (idToken == null) {
        return const OAuthResult.failed('구글에서 로그인 정보를 받지 못했어요. 잠시 후 다시 시도해 주세요.');
      }
      return OAuthResult.token(idToken);
    } on PlatformException catch (e) {
      if (e.code == GoogleSignIn.kSignInCanceledError) {
        return const OAuthResult.cancelled();
      }
      if (e.code == GoogleSignIn.kNetworkError) {
        return const OAuthResult.failed('인터넷 연결을 확인한 뒤 다시 시도해 주세요.');
      }
      return const OAuthResult.failed('구글 로그인을 시작하지 못했어요. 앱 설정을 확인해 주세요.');
    } catch (_) {
      return const OAuthResult.failed('구글 로그인을 시작하지 못했어요. 잠시 후 다시 시도해 주세요.');
    }
  }

  static Future<OAuthResult> signInWithKakao() async {
    if (AppConfig.kakaoNativeAppKey.isEmpty) {
      return const OAuthResult.failed('카카오 로그인 설정이 아직 끝나지 않았어요.');
    }
    try {
      OAuthToken token;
      if (await isKakaoTalkInstalled()) {
        token = await UserApi.instance.loginWithKakaoTalk();
      } else {
        token = await UserApi.instance.loginWithKakaoAccount();
      }
      return OAuthResult.token(token.accessToken);
    } on PlatformException catch (e) {
      if (e.code == 'CANCELED') return const OAuthResult.cancelled();
      return const OAuthResult.failed('카카오 로그인을 시작하지 못했어요. 잠시 후 다시 시도해 주세요.');
    } catch (_) {
      return const OAuthResult.failed('카카오 로그인을 시작하지 못했어요. 잠시 후 다시 시도해 주세요.');
    }
  }

  static Future<void> signOutGoogle() async {
    await _google.signOut();
  }
}
