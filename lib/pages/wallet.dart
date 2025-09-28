import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'package:flutter_application_2/widgets/app_footer.dart';
import 'package:flutter_application_2/pages/wallet_up.dart';
import 'package:flutter_application_2/pages/wallet_down.dart';
import 'package:flutter_application_2/pages/login.dart'; // ➕ ใช้พาไปหน้า Login
import '../config/config.dart';
// ปรับ path ให้ตรงกับไฟล์โมเดลกระเป๋าของคุณ
import '../model/response/wallet_get_request.dart';
import '../widgets/app_header.dart';

class WalletPage extends StatefulWidget {
  final int userIdx;
  const WalletPage({super.key, required this.userIdx});

  @override
  State<WalletPage> createState() => _WalletPageState();
}

class _WalletPageState extends State<WalletPage> {
  // state
  WalletGetRequest? _wallet; // ข้อมูลจาก API
  Future<WalletGetRequest>? _walletFuture; // ใช้คู่กับ FutureBuilder
  double creditLimit = 200000000; // สมมติวงเงิน (ถ้ามี API ค่อยแทน)

  // ---------- helpers ----------
  String _fmtInt(num n) {
    final s = n.toStringAsFixed(0);
    return s.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',');
  }

  String _fmtWallet(String? s) {
    if (s == null || s.isEmpty) return '…';
    final v = double.tryParse(s);
    if (v == null) return s;
    return _fmtInt(v);
  }

  num _walletAsNum() {
    final v = double.tryParse(_wallet?.wallet ?? '');
    return v ?? 0;
  }

  // =========================
  // GUARD: กันการทำงานภายในหน้า
  // =========================

  /// ตรวจว่าผู้ใช้ยังมีอยู่จริงจาก API `/users/{id}`
  /// - คืน true เมื่อยังใช้งานได้
  /// - ถ้าไม่พบ/พัง จะแสดง dialog และพาไป login จากนั้นคืน false
  Future<bool> _ensureUserValid() async {
    try {
      if (widget.userIdx <= 0) {
        await _forceLogoutDialog();
        return false;
      }
      final cfg = await Configuration.getConfig();
      final base = (cfg['apiEndpoint'] ?? '').toString();
      if (base.isEmpty) {
        await _forceLogoutDialog();
        return false;
      }
      final url = Uri.parse('$base/users/${widget.userIdx}');
      final res = await http.get(url);

      if (res.statusCode != 200) {
        await _forceLogoutDialog();
        return false;
      }

      final data = jsonDecode(res.body);
      if (data == null || (data is! Map) || data['user_id'] == null) {
        await _forceLogoutDialog();
        return false;
      }
      return true;
    } catch (_) {
      await _forceLogoutDialog();
      return false;
    }
  }

  Future<void> _forceLogoutDialog() async {
    if (!mounted) return;
    await showDialog(
      context: context,
      barrierDismissible: false, // ต้องกด "ตกลง" เท่านั้น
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

  // =========================
  // โหลด wallet จริง (ถ้าล้มเหลวเพราะไม่พบผู้ใช้ → เด้ง logout)
  // =========================
  Future<void> _loadWallet() async {
    final cfg = await Configuration.getConfig();
    final base = cfg['apiEndpoint'];
    final url = '$base/users/${widget.userIdx}';

    setState(() {
      _walletFuture = http.get(Uri.parse(url)).then((res) async {
        if (res.statusCode != 200) {
          // ถ้าผู้ใช้ไม่อยู่แล้ว ให้เด้งออก
          await _forceLogoutDialog();
          throw Exception('โหลด wallet ไม่สำเร็จ (${res.statusCode})');
        }
        final data = jsonDecode(res.body);
        if (data == null || (data is! Map) || data['user_id'] == null) {
          await _forceLogoutDialog();
          throw Exception('ไม่พบข้อมูลผู้ใช้');
        }
        _wallet = WalletGetRequest(
          userId: data['user_id'] ?? widget.userIdx,
          wallet: (data['wallet'] ?? '').toString(),
        );
        return _wallet!;
      });
    });
  }

  // ---------- navigation (guard ก่อนทุกครั้ง) ----------
  Future<void> _onTopup() async {
    final ok = await _ensureUserValid();
    if (!ok) return;

    // ไปหน้าเติมเงิน
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => WalletUpPage(
          userIdx: widget.userIdx,
          balance: _walletAsNum().toDouble(), // ส่งยอดปัจจุบันจริง
        ),
      ),
    );
    _loadWallet(); // กลับมาแล้วรีเฟรช
  }

  Future<void> _onWithdraw() async {
    final ok = await _ensureUserValid();
    if (!ok) return;

    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => WalletDownPage(
          userIdx: widget.userIdx,
          balance: _walletAsNum().toDouble(),
        ),
      ),
    );
    _loadWallet();
  }

  @override
  void initState() {
    super.initState();
    _loadWallet();
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;

    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            // พื้นหลัง
            SizedBox.expand(
              child: Image.asset(
                'assets/images/bg (2).png',
                fit: BoxFit.cover,
                alignment: Alignment.topCenter,
              ),
            ),
            // โทนฟ้าทับด้านบน
            Container(height: 320, color: const Color(0xAA55D6DD)),

            // เนื้อหา
            SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // หัว + badge กระเป๋า
                    AppHeader(
                      userId: widget.userIdx, // ส่ง userId ที่ล็อกอินอยู่
                    ),

                    // การ์ดวอลเล็ต (ใช้ FutureBuilder เพื่อแสดงกำลังโหลด/ error)
                    FutureBuilder<WalletGetRequest>(
                      future: _walletFuture,
                      builder: (context, snap) {
                        if (snap.connectionState == ConnectionState.waiting) {
                          return const Padding(
                            padding: EdgeInsets.only(top: 60),
                            child: Center(child: CircularProgressIndicator()),
                          );
                        }
                        if (snap.hasError) {
                          // หมายเหตุ: กรณี user หายไป เราเด้ง dialog แล้ว
                          return Padding(
                            padding: const EdgeInsets.only(top: 40),
                            child: Column(
                              children: [
                                Text(
                                  'โหลดข้อมูลวอลเล็ตไม่สำเร็จ: ${snap.error}',
                                  style: const TextStyle(color: Colors.red),
                                ),
                                const SizedBox(height: 8),
                                OutlinedButton(
                                  onPressed: _loadWallet,
                                  child: const Text('ลองใหม่'),
                                ),
                              ],
                            ),
                          );
                        }

                        final balance = _walletAsNum();

                        return Center(
                          child: Container(
                            width: w.clamp(0, 420),
                            padding: const EdgeInsets.fromLTRB(18, 22, 18, 22),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(24),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x33000000),
                                  blurRadius: 18,
                                  offset: Offset(0, 8),
                                ),
                              ],
                            ),
                            child: Column(
                              children: [
                                // แถวหัวการ์ด + รีเฟรช
                                Row(
                                  children: [
                                    const SizedBox(width: 4),
                                    const Text(
                                      'วอลเล็ต',
                                      style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w900,
                                        color: Color(0xFF222222),
                                      ),
                                    ),
                                    const Spacer(),
                                    IconButton(
                                      tooltip: 'รีเฟรช',
                                      onPressed: _loadWallet,
                                      icon: const Icon(Icons.refresh),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),

                                // ไอคอนใหญ่
                                Container(
                                  width: 88,
                                  height: 88,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEFF7FF),
                                    borderRadius: BorderRadius.circular(18),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Color(0x14000000),
                                        blurRadius: 8,
                                        offset: Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.payments_rounded,
                                    size: 44,
                                    color: Color(0xFF3AA7C3),
                                  ),
                                ),
                                const SizedBox(height: 14),

                                const Text(
                                  'ยอดเงินคงเหลือ',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Color(0xFF7A7F87),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 10),

                                // ตัวเลขใหญ่ + บาท
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      _fmtInt(balance),
                                      style: const TextStyle(
                                        fontSize: 34,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 1.2,
                                        color: Color(0xFF1F2937),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    const Padding(
                                      padding: EdgeInsets.only(bottom: 4),
                                      child: Text(
                                        'บาท',
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: Color(0xFF7A7F87),
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),

                                const SizedBox(height: 14),
                                const Divider(
                                  thickness: 1.2,
                                  color: Color(0xFFE5E7EB),
                                ),
                                const SizedBox(height: 8),

                                // วงเงินในวอลเล็ต
                                Row(
                                  children: [
                                    const Text(
                                      'วงเงินในวอลเล็ต',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: Color(0xFF7A7F87),
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const Spacer(),
                                    Text(
                                      _fmtInt(creditLimit),
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: Color(0xFF1F2937),
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),

                                const SizedBox(height: 24),

                                // ปุ่ม เติมเงิน / ถอนเงิน
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceEvenly,
                                  children: [
                                    _ActionIcon(
                                      icon: Icons.add_card_rounded,
                                      label: 'เติมเงิน',
                                      onTap:
                                          _onTopup, // 👈 จะ guard ก่อนทุกครั้ง
                                    ),
                                    _ActionIcon(
                                      icon:
                                          Icons.account_balance_wallet_outlined,
                                      label: 'ถอนเงิน',
                                      onTap:
                                          _onWithdraw, // 👈 จะ guard ก่อนทุกครั้ง
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),

                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: AppFooter(userIdx: widget.userIdx, activeIndex: 2),
    );
  }
}

class _ActionIcon extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ActionIcon({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            width: 80,
            height: 64,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE5E7EB)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x14000000),
                  blurRadius: 8,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Icon(icon, size: 30, color: const Color(0xFF2B2B2B)),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}
