// =================== End Model: PorfileResponse ====================

import 'package:flutter/material.dart';
import 'package:flutter_application_2/pages/main_user.dart';
import 'package:flutter_application_2/pages/profile.dart';
import 'package:flutter_application_2/pages/wallet.dart';
import 'package:flutter_application_2/pages/MyLotto.dart';
import 'package:flutter_application_2/pages/CheckReward.dart';
import 'package:flutter_application_2/pages/login.dart'; // ไปหน้า Login
import 'package:http/http.dart' as http;
import '../config/config.dart'; // Configuration.getConfig()

// FooterItem class
class _FooterItem {
  final String iconPath;
  final String label;
  const _FooterItem({required this.iconPath, required this.label});
}

class AppFooter extends StatelessWidget {
  final int activeIndex;
  final ValueChanged<int>? onTap;
  final int userIdx; // รับ userIdx เข้ามา

  const AppFooter({
    super.key,
    this.activeIndex = 0,
    this.onTap,
    required this.userIdx,
  });

  // ---------- Helper: โหลดโปรไฟล์และตรวจความถูกต้อง ----------
  Future<bool> _isProfileValid(int uid) async {
    try {
      if (uid <= 0) return false;

      final cfg = await Configuration.getConfig();
      final base = (cfg['apiEndpoint'] ?? '').toString();
      if (base.isEmpty) return false;

      final url = Uri.parse('$base/Users/$uid');
      final res = await http.get(url);

      if (res.statusCode != 200) return false;
      if (res.body.isEmpty) return false;

      // พยายาม parse ด้วยโมเดล
      final obj = porfileResponseFromJson(res.body);

      // ตรวจค่าบังคับขั้นพื้นฐาน
      final hasCore =
          obj.name.trim().isNotEmpty &&
          obj.email.trim().isNotEmpty &&
          obj.phone.trim().isNotEmpty &&
          obj.birthday.isValidDate();
      return hasCore;
    } catch (_) {
      return false; // พังเมื่อไหร่ถือว่าไม่ผ่าน
    }
  }

  // ---------- Dialog: แจ้งเตือนและบังคับออกจากระบบ ----------
  Future<void> _forceLogoutDialog(BuildContext context) async {
    await showDialog(
      context: context,
      barrierDismissible: false, // ต้องกด "ตกลง" เท่านั้น
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: Center(
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xF21F2937), // ดำโปร่งเล็กน้อย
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

  // ---------- เปลี่ยนหน้า แต่ตรวจโปรไฟล์ก่อน ----------
  Future<void> _handleTap(BuildContext context, int i) async {
    // ตรวจว่ามีโปรไฟล์จริงด้วยโมเดล/ API
    final ok = await _isProfileValid(userIdx);
    if (!ok) {
      await _forceLogoutDialog(context);
      return;
    }

    // call back ถ้ามี
    onTap?.call(i);

    // ไปยังหน้าต่าง ๆ พร้อมส่ง userIdx
    if (i == 0) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => MainUser(userIdx: userIdx)),
      );
    } else if (i == 1) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => MyLottery(userIdx: userIdx)),
      );
    } else if (i == 2) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => WalletPage(userIdx: userIdx)),
      );
    } else if (i == 3) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => CheckReward(userIdx: userIdx)),
      );
    } else if (i == 4) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => Profile(userIdx: userIdx)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = <_FooterItem>[
      _FooterItem(iconPath: 'assets/Icons/Home.png', label: 'หน้าหลัก'),
      _FooterItem(iconPath: 'assets/Icons/serch.png', label: 'ลอตเตอรี่ของฉัน'),
      _FooterItem(iconPath: 'assets/Icons/Vector.png', label: 'กระเป๋าเงิน'),
      _FooterItem(iconPath: 'assets/Icons/lottery.png', label: 'ตรวจรางวัล'),
      _FooterItem(iconPath: 'assets/Icons/posona.png', label: 'สมาชิก'),
    ];

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.only(top: 10, bottom: 12),
        decoration: const BoxDecoration(
          color: Color(0xFF35588A),
          boxShadow: [
            BoxShadow(
              color: Color(0x33000000),
              blurRadius: 8,
              offset: Offset(0, -2),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: List.generate(items.length, (i) {
            final item = items[i];
            final bool active = i == activeIndex;

            return Expanded(
              child: InkWell(
                onTap: () => _handleTap(context, i),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(
                      item.iconPath,
                      width: 32,
                      height: 32,
                      color: active ? const Color(0xFFFFD54F) : Colors.white,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      item.label,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}

// -------------- Extension ช่วยเช็ควันเกิดพัง/ไม่พัง --------------
extension _DateCheck on DateTime {
  bool isValidDate() {
    try {
      // แปลงกลับเป็น string แล้ว parse ใหม่ เพื่อเช็คว่าค่าถูกต้องจริง
      final s = toIso8601String();
      final d = DateTime.parse(s);
      return d.millisecondsSinceEpoch != 0;
    } catch (_) {
      return false;
    }
  }
}
