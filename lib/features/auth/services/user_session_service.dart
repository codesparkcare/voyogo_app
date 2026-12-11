import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../../../core/constants/api_endpoints.dart';

class VoyogoUser {
  final String id;
  final String phone;
  final String firstName;
  final String lastName;
  final String email;

  const VoyogoUser({
    required this.id,
    required this.phone,
    required this.firstName,
    required this.lastName,
    required this.email,
  });

  String get fullName {
    final name = '$firstName $lastName'.trim();
    return name.isNotEmpty ? name : phone;
  }

  String get initial {
    final name = fullName.trim();
    if (name.isEmpty) return 'V';
    final ch = name[0].toUpperCase();
    return RegExp(r'[A-Z]').hasMatch(ch) ? ch : 'V';
  }

  VoyogoUser copyWith({
    String? firstName,
    String? lastName,
    String? email,
  }) {
    return VoyogoUser(
      id: id,
      phone: phone,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      email: email ?? this.email,
    );
  }
}

class UserSessionService {
  UserSessionService._();
  static final UserSessionService instance = UserSessionService._();

  final ValueNotifier<VoyogoUser?> currentUser = ValueNotifier<VoyogoUser?>(null);
  String _sessionCookie = '';

  Future<VoyogoUser?> syncFirebaseLogin({
    required String phone,
    required String firebaseUid,
  }) async {
    try {
      final dio = Dio();
      final res = await dio.post<dynamic>(
        '${ApiEndpoints.liveBaseUrl}/user/verify_firebase_login',
        data: {
          'phone': phone,
          'firebase_uid': firebaseUid,
        },
        options: Options(
          contentType: Headers.formUrlEncodedContentType,
          responseType: ResponseType.json,
        ),
      );

      final rawCookies = res.headers['set-cookie'] ?? const [];
      final cookiePairs = rawCookies
          .map((c) => c.split(';').first.trim())
          .where((c) => c.isNotEmpty)
          .join('; ');
      if (cookiePairs.isNotEmpty) {
        _sessionCookie = cookiePairs;
      }

      final data = res.data is String ? jsonDecode(res.data as String) : res.data;
      if (data is Map && data['status'] == true && data['user'] is Map) {
        final u = data['user'] as Map;
        final user = VoyogoUser(
          id: (u['id'] ?? '').toString(),
          phone: (u['phone'] ?? phone).toString(),
          firstName: (u['first_name'] ?? '').toString(),
          lastName: (u['last_name'] ?? '').toString(),
          email: (u['email'] ?? '').toString(),
        );
        currentUser.value = user;
        return user;
      }
      return null;
    } catch (e) {
      debugPrint('[Auth] syncFirebaseLogin error: $e');
      return null;
    }
  }

  Future<bool> updateProfile({
    required String firstName,
    required String lastName,
    required String email,
  }) async {
    try {
      final dio = Dio();
      await dio.post<dynamic>(
        '${ApiEndpoints.liveBaseUrl}/user/update_profile',
        data: {
          'first_name': firstName.trim(),
          'last_name': lastName.trim(),
          'email': email.trim(),
        },
        options: Options(
          contentType: Headers.formUrlEncodedContentType,
          followRedirects: false,
          validateStatus: (s) => s != null && s < 400,
          headers: _sessionCookie.isNotEmpty ? {'Cookie': _sessionCookie} : null,
        ),
      );

      final existing = currentUser.value;
      if (existing != null) {
        currentUser.value = existing.copyWith(
          firstName: firstName.trim(),
          lastName: lastName.trim(),
          email: email.trim(),
        );
      }
      return true;
    } catch (e) {
      debugPrint('[Auth] updateProfile error: $e');
      return false;
    }
  }

  Future<void> logout() async {
    try {
      if (_sessionCookie.isNotEmpty) {
        final dio = Dio();
        await dio.get<dynamic>(
          '${ApiEndpoints.liveBaseUrl}/user/logout',
          options: Options(
            followRedirects: false,
            validateStatus: (s) => s != null && s < 400,
            headers: {'Cookie': _sessionCookie},
          ),
        );
      }
    } catch (_) {}
    await FirebaseAuth.instance.signOut();
    _sessionCookie = '';
    currentUser.value = null;
  }
}
