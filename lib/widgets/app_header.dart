import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../config/config.dart'; // Configuration.getConfig()
import '../pages/login.dart'; // <-- ใช้กับปุ่ม Logout (ปรับ path ให้ตรงโปรเจกต์)

/// ข้อมูลที่จำเป็นสำหรับ Header
class _UserHeaderData {
  final String role; // 'user' หรือ 'admin'
  final String wallet; // string เพื่อโชว์ใน badge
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

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: const Color(0xFF55D6DD),
      elevation: 0,
      titleSpacing: 16,
      title: FutureBuilder<_UserHeaderData>(
        future: _loadUser(),
        builder: (context, snap) {
          // ระหว่างโหลด
          if (snap.connectionState == ConnectionState.waiting) {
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
                  height: 22,
                  width: 22,
                  margin: const EdgeInsets.only(right: 6),
                  child: const CircularProgressIndicator(strokeWidth: 2),
                ),
              ],
            );
          }

          // โหลดพลาด: fallback เป็นหัวแบบผู้ใช้ธรรมดา (ไม่ให้แอพพัง)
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

          // --- แบบ admin ---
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
                  onPressed: () {
                    // ออกจากระบบ -> ไปหน้า Login และล้าง stack
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (_) => const Login()),
                      (route) => false,
                    );
                  },
                  icon: const Icon(Icons.logout_rounded, color: Colors.white),
                  tooltip: 'ออกจากระบบ',
                ),
              ],
            );
          }

          // --- แบบ user เดิม (โชว์ wallet) ---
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
