import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_user.dart';
import '../services/api_service.dart';

class AuthProvider extends ChangeNotifier {
  final ApiService api;
  AppUser? user;
  bool busy = false;
  String? restoreError;
  AuthProvider(this.api);
  firebase.FirebaseAuth get _auth => firebase.FirebaseAuth.instance;
  Future<void> restore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool('firebase_remember') == false) await _auth.signOut();
      final account = await _auth.authStateChanges().first;
      if (account != null) {
        user = AppUser.fromJson(await api.request('auth/me/'));
      }
    } catch (e) {
      user = null;
      restoreError = e.toString();
      await _auth.signOut();
    }
    notifyListeners();
  }

  Future<void> authenticate(
    Map<String, dynamic> fields, {
    bool register = false,
    bool remember = true,
  }) async {
    busy = true;
    notifyListeners();
    firebase.User? created;
    try {
      if (kIsWeb) {
        await _auth.setPersistence(
          remember ? firebase.Persistence.LOCAL : firebase.Persistence.SESSION,
        );
      }
      final email = (fields[register ? 'email' : 'identity'] as String).trim();
      if (!email.contains('@')) {
        throw const ApiException('Sign in with your registered email address.');
      }
      if (register) {
        if ((fields['password'] as String).length < 8) {
          throw const ApiException('Use at least 8 password characters.');
        }
        try {
          final credential = await _auth.createUserWithEmailAndPassword(
            email: email,
            password: fields['password'],
          );
          created = credential.user;
        } on firebase.FirebaseAuthException catch (e) {
          if (e.code != 'email-already-in-use') rethrow;
          // Confirm ownership before safely resuming a partially completed registration.
          await _auth.signInWithEmailAndPassword(
            email: email,
            password: fields['password'],
          );
        }
        try {
          user = AppUser.fromJson(
            await api.request(
              'auth/register/',
              method: 'POST',
              body: {'name': fields['name'], 'phone': fields['phone']},
            ),
          );
        } catch (e) {
          // A timeout may have committed the profile. Recover before rolling back Auth.
          try {
            user = AppUser.fromJson(await api.request('auth/me/'));
          } catch (_) {
            // Do not delete Auth on an ambiguous network failure: the profile may have committed.
            if (created != null &&
                e is ApiException &&
                (e.status == 400 || e.status == 409)) {
              await created.delete();
            }
            await _auth.signOut();
            rethrow;
          }
        }
      } else {
        await _auth.signInWithEmailAndPassword(
          email: email,
          password: fields['password'],
        );
        try {
          user = AppUser.fromJson(await api.request('auth/me/'));
        } catch (_) {
          await _auth.signOut();
          rethrow;
        }
      }
      await (await SharedPreferences.getInstance()).setBool(
        'firebase_remember',
        remember,
      );
    } on firebase.FirebaseAuthException catch (e) {
      throw ApiException(e.message ?? 'Authentication failed.');
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> update(Map<String, dynamic> data) async {
    user = AppUser.fromJson(
      await api.request('auth/me/', method: 'PATCH', body: data),
    );
    notifyListeners();
  }

  Future<void> logout() async {
    try {
      await api.request('auth/logout/', method: 'POST');
    } finally {
      await _auth.signOut();
      user = null;
      notifyListeners();
    }
  }

  Future<void> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on firebase.FirebaseAuthException catch (e) {
      if (e.code != 'user-not-found') {
        throw ApiException(e.message ?? 'Reset email could not be sent.');
      }
    }
  }
}
