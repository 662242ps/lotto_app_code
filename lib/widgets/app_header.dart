import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../config/config.dart'; // Configuration.getConfig()
import '../pages/login.dart'; // ปรับ path ให้ตรงโปรเจกต์ของคุณ

/// ข้อมูลที่จำเป็นสำหรับ Header
class _UserHeaderData {
  final String role; // 'user' หรือ 'admin'
  final String wallet; // โชว์กระเป๋าสำหรับ user
  _UserHeaderData({required this.role, required this.wallet});
}

class AppHeader extends StatelessWidget implements PreferredSizeWidget {
  final int userId;

  const AppHeader({super.key, required this.userId});

  Future<_UserHeaderData> _loadUser() async {
    final config = await Configuration.getConfig();
    final base = config['apiEndpoint'];
    final url = '$base/Users/$userId'; // ปรับ U/u ให้ตรงกับ backend

    final res = await http.get(Uri.parse(url));
    if (res.statusCode != 200) {
      throw Exception('โหลดข้อมูลผู้ใช้ไม่สำเร็จ (${res.statusCode})');
    }

    final data = jsonDecode(res.body);
    final role = (data['role'] ?? '')
        .toString()
        .trim()
        .toLowerCase(); // 'user'|'admin'
    final wallet = (data['wallet'] ?? '0').toString();
    return _UserHeaderData(role: role, wallet: wallet);
  }

  Future<void> _showLogoutDialog(BuildContext context) async {
    await showDialog(
      context: context,
      barrierDismissible: true,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent, // โปร่งใส
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: Center(
          child: Container(
            // ===== กรอบพื้นหลังแจ้งเตือน =====
            decoration: BoxDecoration(
              color: const Color.fromARGB(239, 126, 227, 255),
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
                    'คำเตือน',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'คุณตกลงที่จะออกจากระบบหรือไม่?',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16, color: Colors.white),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      ElevatedButton(
                        onPressed: () => Navigator.pop(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: Colors.black,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text("ไม่"),
                      ),
                      ElevatedButton(
                        onPressed: () {
                          Navigator.pop(context);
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
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text("ใช่"),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.transparent, // ทำหัวโปร่งใส
      elevation: 0,
      scrolledUnderElevation: 0,
      titleSpacing: 16,
      title: FutureBuilder<_UserHeaderData>(
        future: _loadUser(),
        builder: (context, snap) {
          // ระหว่างโหลด
          if (snap.connectionState == ConnectionState.waiting) {
            return Row(
              children: const [
                Text(
                  'LOTTERY',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: 1.2,
                  ),
                ),
                Spacer(),
                SizedBox(
                  height: 22,
                  width: 22,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ],
            );
          }

          // โหลดพลาด: fallback เป็นหัวเรียบ ๆ
          if (snap.hasError || !snap.hasData) {
            return Row(
              children: const [
                Text(
                  'LOTTERY',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: 1.2,
                  ),
                ),
                Spacer(),
              ],
            );
          }

          final data = snap.data!;
          final isAdmin = data.role == 'admin';

          // --- admin: แสดงปุ่ม logout + dialog ---
          if (isAdmin) {
            return Row(
              children: [
                const Text(
                  'LOTTERY',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: 1.2,
                  ),
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'ออกจากระบบ',
                  onPressed: () => _showLogoutDialog(context),
                  icon: const Icon(Icons.logout_rounded, color: Colors.white),
                ),
              ],
            );
          }

          // --- user: แสดงยอด wallet ---
          return Row(
            children: [
              const Text(
                'LOTTERY',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  letterSpacing: 1.2,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.95),
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x33000000),
                      blurRadius: 8,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.account_balance_wallet_rounded,
                      color: Colors.orange,
                      size: 18,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      data.wallet,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF263238),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
