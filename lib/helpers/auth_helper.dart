import 'package:active_ecommerce_cms_demo_app/helpers/system_config.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/auth_repository.dart';
import 'package:flutter/foundation.dart' show debugPrint;

import '../data_model/login_response.dart';
import 'shared_value_helper.dart';

class AuthHelper {
  // Set while the startup load + /auth/info refresh is running.
  static Future<void>? _startup;
  static Future<void>? _fetching;

  /// True while the saved user is still being loaded / refreshed.
  static bool get isSyncing => _startup != null || _fetching != null;

  /// Logged in but without a usable id (would send user_id 0 / null).
  static bool get hasInvalidUser =>
      is_logged_in.$ == true && (user_id.$ ?? 0) <= 0;

  setUserData(LoginResponse loginResponse) {
    if (loginResponse.result == true) {
      SystemConfig.systemUser = loginResponse.user;
      is_logged_in.$ = true;
      is_logged_in.save();
      access_token.$ = loginResponse.access_token;
      access_token.save();
      user_id.$ = loginResponse.user?.id;
      user_id.save();
      user_name.$ = loginResponse.user?.name;
      user_name.save();
      user_email.$ = loginResponse.user?.email ?? "";
      user_email.save();
      user_phone.$ = loginResponse.user?.phone ?? "";
      user_phone.save();
      avatar_original.$ = loginResponse.user?.avatar_original;
      avatar_original.save();
    }
  }

  clearUserData() {
    SystemConfig.systemUser = null;
    is_logged_in.$ = false;
    is_logged_in.save();
    access_token.$ = "";
    access_token.save();
    user_id.$ = 0;
    user_id.save();
    user_name.$ = "";
    user_name.save();
    user_email.$ = "";
    user_email.save();
    user_phone.$ = "";
    user_phone.save();
    avatar_original.$ = "";
    avatar_original.save();

    temp_user_id.$ = "";
    temp_user_id.save();
  }

  /// Startup: load the saved login state (like access_token), then refresh it
  /// from the server. Calls to [ensureUserReady] wait for this to finish.
  Future<void> loadSavedUserAndRefresh() {
    final running = _startup;
    if (running != null) return running;
    final f = () async {
      try {
        await Future.wait([
          access_token.load(),
          is_logged_in.load(),
          user_id.load(),
        ]);
      } catch (_) {}
      await fetch_and_set();
    }();
    _startup = f;
    f.whenComplete(() => _startup = null);
    return f;
  }

  Future<void> fetch_and_set() {
    final running = _fetching;
    if (running != null) return running;
    final f = _fetchAndSet();
    _fetching = f;
    f.whenComplete(() => _fetching = null);
    return f;
  }

  Future<void> _fetchAndSet() async {
    try {
      var userByTokenResponse = await AuthRepository().getUserByTokenResponse();
      debugPrint("[CART] auth/info result=${userByTokenResponse.result} "
          "user.id=${userByTokenResponse.user?.id}");
      if (userByTokenResponse.result == true) {
        setUserData(userByTokenResponse);
        debugPrint("[CART] user_id set to ${user_id.$} "
            "is_logged_in=${is_logged_in.$}");
      } else {
        clearUserData();
        debugPrint("[CART] auth/info not valid -> logged out");
      }
    } catch (e) {
      // Network/parse failure: keep the saved values.
      debugPrint("[CART] auth/info FAILED: $e");
    }
  }

  /// Call before any request that sends user_id. Waits for the startup
  /// refresh; if the user is logged in without a valid id it re-runs
  /// fetch_and_set, and if there is still none it logs the user out instead
  /// of sending user_id 0.
  Future<void> ensureUserReady() async {
    final startup = _startup;
    if (startup != null) await startup;
    final fetching = _fetching;
    if (fetching != null) await fetching;

    if (hasInvalidUser) {
      await fetch_and_set();
      if (hasInvalidUser) {
        debugPrint("[CART] logged in without a valid user_id -> logging out");
        clearUserData();
      }
    }
  }
}
