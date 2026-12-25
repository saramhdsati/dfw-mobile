import '../models.dart';
import 'api_base.dart';

mixin AuthAccountApiMixin on DfwApiBase {
  Future<void> login(String emailOrPhone, String password) async {
    final res = await request('POST', '/auth/login', payload: {
      'login': emailOrPhone,
      'password': password,
    });
    final data = res['data'] is Map ? Map<String, dynamic>.from(res['data'] as Map) : <String, dynamic>{};
    final token = data['token']?.toString();
    final user = data['user'] is Map ? Map<String, dynamic>.from(data['user'] as Map) : null;
    if (token == null || token.isEmpty) {
      throw ApiException('Login token missing');
    }
    await state.setAuth(token, user, loginHint: emailOrPhone);
  }

  Future<Map<String, dynamic>> registerBuyer({
    required String name,
    required String email,
    String? phone,
    required String password,
    required String passwordConfirmation,
  }) async {
    return request('POST', '/auth/register', payload: {
      'name': name,
      'email': email,
      if (phone != null && phone.isNotEmpty) 'phone': phone,
      'password': password,
      'password_confirmation': passwordConfirmation,
    });
  }

  Future<void> verifyEmail({required String email, required String code}) async {
    final res = await request('POST', '/auth/verify-email', payload: {
      'email': email,
      'code': code,
    });
    final data = res['data'] is Map ? Map<String, dynamic>.from(res['data'] as Map) : <String, dynamic>{};
    final token = data['token']?.toString();
    final user = data['user'] is Map ? Map<String, dynamic>.from(data['user'] as Map) : null;
    if (token != null && token.isNotEmpty) {
      await state.setAuth(token, user, loginHint: email);
    }
  }

  Future<void> resendVerificationCode({String? email, String? phone}) async {
    await request('POST', '/auth/resend-verification-code', payload: {
      if (email != null && email.isNotEmpty) 'email': email,
      if (phone != null && phone.isNotEmpty) 'phone': phone,
    });
  }

  Future<void> resetPasswordSendCode({String? email, String? phone}) async {
    await request('POST', '/auth/reset-password/send-code', payload: {
      if (email != null && email.isNotEmpty) 'email': email,
      if (phone != null && phone.isNotEmpty) 'phone': phone,
    });
  }

  Future<String> resetPasswordVerifyCode({String? email, String? phone, required String code}) async {
    final res = await request('POST', '/auth/reset-password/verify-code', payload: {
      if (email != null && email.isNotEmpty) 'email': email,
      if (phone != null && phone.isNotEmpty) 'phone': phone,
      'code': code,
    });
    final data = res['data'] is Map ? res['data'] as Map : const {};
    final token = data['reset_token']?.toString();
    if (token == null || token.isEmpty) {
      throw ApiException('Reset token missing');
    }
    return token;
  }

  Future<void> resetPasswordSetNew({
    required String resetToken,
    required String password,
    required String passwordConfirmation,
  }) async {
    final res = await request('POST', '/auth/reset-password/set-new-password', payload: {
      'reset_token': resetToken,
      'password': password,
      'password_confirmation': passwordConfirmation,
    });
    final data = res['data'] is Map ? Map<String, dynamic>.from(res['data'] as Map) : <String, dynamic>{};
    final token = data['token']?.toString();
    final user = data['user'] is Map ? Map<String, dynamic>.from(data['user'] as Map) : null;
    if (token != null && token.isNotEmpty) {
      await state.setAuth(token, user);
    }
  }

  Future<Map<String, dynamic>> registerFactoryTrial({
    required String factoryName,
    String? factoryNameAr,
    required String ownerName,
    required String email,
    String? phone,
    required String password,
    required String passwordConfirmation,
    String? address,
    String? notes,
  }) async {
    final res = await request('POST', '/demo-requests', payload: {
      'factory_name': factoryName,
      if (factoryNameAr != null && factoryNameAr.isNotEmpty) 'factory_name_ar': factoryNameAr,
      'owner_name': ownerName,
      'email': email,
      if (phone != null && phone.isNotEmpty) 'phone': phone,
      'password': password,
      'password_confirmation': passwordConfirmation,
      if (address != null && address.isNotEmpty) 'address': address,
      if (notes != null && notes.isNotEmpty) 'notes': notes,
    });
    final data = res['data'] is Map ? Map<String, dynamic>.from(res['data'] as Map) : <String, dynamic>{};
    final token = data['token']?.toString();
    final user = data['user'] is Map ? Map<String, dynamic>.from(data['user'] as Map) : null;
    if (token != null && token.isNotEmpty) {
      await state.setAuth(token, user, loginHint: email);
    }
    return data;
  }

  Future<String> getVendorSsoUrl() async {
    final res = await request('POST', '/auth/vendor-sso', payload: {});
    final data = res['data'] is Map ? res['data'] as Map : const {};
    final url = data['redirect_url']?.toString();
    if (url == null || url.isEmpty) {
      throw ApiException('SSO URL unavailable');
    }
    return url;
  }

  Future<Map<String, dynamic>> refreshUser() async {
    final res = await request('GET', '/user');
    final data = res['data'] is Map ? res['data'] as Map : const {};
    final user = data['user'] is Map ? Map<String, dynamic>.from(data['user'] as Map) : null;
    if (user != null) {
      await state.setAuth(state.token, user);
    }
    return user ?? {};
  }

  Future<void> logout() async {
    try {
      await request('POST', '/logout', payload: {});
    } catch (_) {}
    await state.setAuth(null, null);
  }

  Future<Map<String, dynamic>> updateProfile({
    required String name,
    required String email,
    String? phone,
    String? imagePath,
  }) async {
    final Map<String, dynamic> res;
    if (imagePath != null && imagePath.isNotEmpty) {
      res = await sendMultipart(
        '/profile',
        fields: {
          'name': name,
          'email': email,
          if (phone != null && phone.isNotEmpty) 'phone': phone,
        },
        singleFiles: {'image': imagePath},
      );
    } else {
      res = await request('PUT', '/profile', payload: {
        'name': name,
        'email': email,
        if (phone != null && phone.isNotEmpty) 'phone': phone,
      });
    }
    final data = res['data'] is Map ? res['data'] as Map : const {};
    final user = data['user'] is Map ? Map<String, dynamic>.from(data['user'] as Map) : null;
    if (user != null) {
      await state.setAuth(state.token, user);
    }
    return user ?? {};
  }

  Future<void> updatePassword({
    required String currentPassword,
    required String password,
    required String passwordConfirmation,
  }) async {
    await request('PUT', '/password', payload: {
      'current_password': currentPassword,
      'password': password,
      'password_confirmation': passwordConfirmation,
    });
  }

  Future<List<NotificationItemModel>> getNotifications() async {
    final res = await request('GET', '/notifications');
    final list = res['data'];
    if (list is! List) return [];
    final items = list.whereType<Map>().map((e) => NotificationItemModel.fromJson(Map<String, dynamic>.from(e))).toList();
    final unread = toIntOrNull(res['unread_count']) ?? items.where((n) => !n.isRead).length;
    state.setCounters(unreadNotifications: unread);
    return items;
  }

  Future<void> markNotificationRead(String id) async {
    await request('GET', '/notifications/$id/read');
  }

  Future<void> markAllNotificationsRead() async {
    await request('GET', '/notifications/read-all');
    state.setCounters(unreadNotifications: 0);
  }
}
