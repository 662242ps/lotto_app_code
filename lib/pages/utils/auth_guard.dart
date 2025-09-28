// lib/utils/auth_guard.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

// ถ้ามีไฟล์ config และ login อยู่ที่ path อื่น ให้แก้ import ให้ตรงโปรเจกต์คุณ
import 'package:flutter_application_2/config/config.dart';
import 'package:flutter_application_2/pages/login.dart';

/// ---- (ทางเลือก) โมเดลสำหรับตรวจโปรไฟล์แบบละเอียด ----
/// ถ้าคุณมีโมเดลของตัวเองอยู่แล้ว ให้ลบบล็อกนี้ทิ้ง และ import ของคุณแทน
class PorfileResponse {
  final String name;
  final DateTime birthday;
  final String email;
  final String phone;

  PorfileResponse({
    required this.name,
    required this.birthday,
    required this.email,
    required this.phone,
  });

  factory PorfileResponse.fromJson(Map<String, dynamic> json) =>
      PorfileResponse(
        name: (json['name'] ?? '').toString(),
        birthday:
            DateTime.tryParse((json['birthday'] ?? '').toString()) ??
            DateTime.fromMillisecondsSinceEpoch(0),
        email: (json['email'] ?? '').toString(),
        phone: (json['phone'] ?? '').toString(),
      );

  bool get isCoreValid =>
      name.trim().isNotEmpty &&
      email.trim().isNotEmpty &&
      phone.trim().isNotEmpty &&
      birthday.millisecondsSinceEpoch > 0;
}

/// ------------------------------------------------------------

class AuthGuard {
  /// เรียกใช้ตัวนี้ “หน้าไหนก็ได้”
  /// - ถ้า userIdx <= 0 -> แสดง dialog และพาไปหน้า Login
  /// - ถ้า validateWithApi = true -> จะยิง API /Users/{id} เพื่อตรวจว่ามีโปรไฟล์จริง
  /// คืนค่า true = ใช้งานต่อได้, false = ถูกนำไปหน้า Login แล้ว
  static Future<bool> guardUserOrLogout(
    BuildContext context, {
    required int userIdx,
    bool validateWithApi = false,
  }) async {
    // 1) กันเบื้องต้น: ไม่มีไอดี
    if (userIdx <= 0) {
      await _forceLogoutDialog(context);
      return false;
    }

    // 2) (ทางเลือก) ตรวจกับ API
    if (validateWithApi) {
      final ok = await _isProfileValid(userIdx);
      if (!ok) {
        await _forceLogoutDialog(context);
        return false;
      }
    }

    return true;
  }

  /// ใช้แทนการนำทางแบบปกติ: จะเช็คก่อน แล้วค่อยนำทาง
  static Future<void> pushReplacementGuarded(
    BuildContext context, {
    required int userIdx,
    required Widget Function() builder,
    bool validateWithApi = false,
  }) async {
    final ok = await guardUserOrLogout(
      context,
      userIdx: userIdx,
      validateWithApi: validateWithApi,
    );
    if (!ok) return;

    // ผ่านการตรวจแล้ว -> นำทาง
    // ignore: use_build_context_synchronously
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => builder()),
    );
  }

  /// เรียกใน initState ของแต่ละหน้า (กันไว้ตั้งแต่เปิดหน้า)
  static Future<void> guardOnStart(
    BuildContext context, {
    required int userIdx,
    bool validateWithApi = false,
  }) async {
    // ให้รอ build frame ก่อน เพื่อให้ showDialog ได้
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await guardUserOrLogout(
        context,
        userIdx: userIdx,
        validateWithApi: validateWithApi,
      );
    });
  }

  // ================== INTERNALS ==================

  static Future<bool> _isProfileValid(int uid) async {
    try {
      final cfg = await Configuration.getConfig();
      final base = (cfg['apiEndpoint'] ?? '').toString();
      if (base.isEmpty) return false;

      final url = Uri.parse('$base/Users/$uid');
      final res = await http.get(url);

      if (res.statusCode != 200) return false;
      if (res.body.isEmpty) return false;

      final map = jsonDecode(res.body);
      if (map is! Map<String, dynamic>) return false;

      final profile = PorfileResponse.fromJson(map);
      return profile.isCoreValid;
    } catch (_) {
      return false;
    }
  }

  static Future<void> _forceLogoutDialog(BuildContext context) async {
    await showDialog(
      context: context,
      barrierDismissible: false, // บังคับกดปุ่มเท่านั้น
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: Center(
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xF21F2937), // ดำทึบโปร่งเล็กน้อย
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white24, width: 1),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x66000000),
                  blurRadius: 20,
                  offset: Offset(0, 10),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    color: Colors.white,
                    size: 64,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'บัญชีคุณไม่มีอยู่แล้ว',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'โปรดเข้าสู่ระบบใหม่',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16, color: Colors.white),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context); // ปิด dialog
                        Navigator.pushAndRemoveUntil(
                          context,
                          MaterialPageRoute(builder: (_) => const Login()),
                          (route) => false,
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.redAccent,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text('ตกลง'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
