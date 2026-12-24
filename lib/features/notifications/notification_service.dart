import 'dart:async';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

enum NotificationSetupStatus {
  notRequested,
  grantedAndRegistered,
  grantedLocalOnly,
  denied,
  unavailable,
}

class NotificationSetupResult {
  const NotificationSetupResult(this.status, {this.token});

  final NotificationSetupStatus status;
  final String? token;
}

/// Firebase Cloud Messaging setup. The app stays fully usable when
/// Firebase config files are not present yet; setup then reports
/// [NotificationSetupStatus.unavailable] instead of crashing.
class NotificationService {
  static const _askedKey = 'notifications_permission_asked_v1';
  static const _tokenKey = 'notifications_fcm_token_v1';
  bool _listenersStarted = false;

  Future<bool> shouldAskOnFirstOpen() async {
    final prefs = await SharedPreferences.getInstance();
    return !(prefs.getBool(_askedKey) ?? false);
  }

  Future<void> markAsked() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_askedKey, true);
  }

  Future<NotificationSetupResult> requestAndRegister() async {
    await markAsked();
    try {
      if (Firebase.apps.isEmpty) await Firebase.initializeApp();
      final messaging = FirebaseMessaging.instance;
      final settings = await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        return const NotificationSetupResult(NotificationSetupStatus.denied);
      }
      await messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );
      _startTokenRefreshListener(messaging);
      final tokenFuture = messaging.onRegistered.first.timeout(
        const Duration(seconds: 15),
      );
      await messaging.register();
      final token = await tokenFuture;
      if (token.isEmpty) {
        return const NotificationSetupResult(
          NotificationSetupStatus.unavailable,
        );
      }
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_tokenKey, token);
      final registered = await _registerToken(token);
      return NotificationSetupResult(
        registered
            ? NotificationSetupStatus.grantedAndRegistered
            : NotificationSetupStatus.grantedLocalOnly,
        token: token,
      );
    } catch (_) {
      return const NotificationSetupResult(NotificationSetupStatus.unavailable);
    }
  }

  void _startTokenRefreshListener(FirebaseMessaging messaging) {
    if (_listenersStarted) return;
    _listenersStarted = true;
    messaging.onRegistered.listen((token) async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_tokenKey, token);
      await _registerToken(token);
    });
  }

  Future<bool> _registerToken(String token) async {
    try {
      await Supabase.instance.client.rpc(
        'register_app_device_token',
        params: {
          'p_token': token,
          'p_platform': Platform.isIOS ? 'ios' : 'android',
        },
      );
      return true;
    } catch (_) {
      // Table not applied yet: token remains saved on-device and will
      // register on a later setup/refresh after the migration lands.
      return false;
    }
  }
}

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  if (Firebase.apps.isEmpty) await Firebase.initializeApp();
}
