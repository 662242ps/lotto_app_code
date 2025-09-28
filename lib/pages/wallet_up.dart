import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_application_2/config/config.dart';
import 'package:flutter_application_2/widgets/app_footer.dart';
import 'package:http/http.dart' as http;

import 'package:flutter_application_2/model/request/deposit_post_req.dart';
import 'package:flutter_application_2/model/response/deposit_post_res.dart';
import 'package:flutter_application_2/pages/login.dart'; // ➕ ใช้พาไปหน้า Login เมื่อผู้ใช้ถูกลบ

class WalletUpPage extends StatefulWidget {
  final int userIdx;
  final double balance; // ยอดปัจจุบัน (โชว์ในการ์ด)
  const WalletUpPage({super.key, required this.userIdx, required this.balance});

  @override
  State<WalletUpPage> createState() => _WalletUpPageState();
}

class _WalletUpPageState extends State<WalletUpPage> {
  final TextEditingController amountCtl = TextEditingController(text: '500');
  String? apiUrl; // base API endpoint จาก config
  String responseText = '';
  bool _submitting = false; // ล็อกปุ่มกันกดซ้ำ

  @override
  void initState() {
    super.initState();
    Configuration.getConfig().then((cfg) {
      if (!mounted) return;
      setState(() => apiUrl = cfg['apiEndpoint']);
    });
  }

  String _fmt(num n) => n
      .toStringAsFixed(0)
      .replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',');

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
      final base = apiUrl ?? (await Configuration.getConfig())['apiEndpoint'];
      if (base == null || (base as String).isEmpty) {
        await _forceLogoutDialog();
        return false;
      }
      final res = await http.get(Uri.parse('$base/users/${widget.userIdx}'));
      if (res.statusCode != 200) {
        await _forceLogoutDialog();
        return false;
      }
      final body = res.body;
      if (body.isEmpty) {
        await _forceLogoutDialog();
        return false;
      }
      // ถ้าต้องการเช็ค key เพิ่มเติมก็ทำได้ เช่น user_id ฯลฯ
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
  // ACTION: เติมเงิน
  // =========================
  Future<void> _submit() async {
    // ✋ กันก่อนทำงาน: ตรวจ user ยังอยู่ไหม
    final ok = await _ensureUserValid();
    if (!ok) return;

    final raw = amountCtl.text.trim();
    final amt = int.tryParse(raw) ?? 0;

    if (amt <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('กรุณากรอกจำนวนเงินให้ถูกต้อง')),
      );
      return;
    }

    if (_submitting) return;
    setState(() {
      _submitting = true;
      responseText = '';
    });

    try {
      final base = apiUrl ?? (await Configuration.getConfig())['apiEndpoint'];
      // ✅ ใช้ Request Model
      final req = DepositPostReq(amount: amt);

      final response = await http.post(
        Uri.parse('$base/deposit/${widget.userIdx}'),
        headers: {"Content-Type": "application/json; charset=utf-8"},
        body: depositPostReqToJson(req), // ✅ ส่ง DepositPostReq ไป
      );

      log('Response status: ${response.statusCode}');
      log('Response body: ${response.body}');

      if (response.statusCode == 200) {
        // ✅ แปลง Response JSON -> DepositPostRes
        final resObj = depositPostResFromJson(response.body);

        // ✅ แสดง Popup เมื่อเติมเงินสำเร็จ
        if (!mounted) return;
        await showDialog(
          context: context,
          barrierDismissible: false,
          builder: (BuildContext context) {
            return Dialog(
              backgroundColor: Colors.transparent,
              insetPadding: const EdgeInsets.all(20),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.lightBlue[50],
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.check_circle,
                      color: Colors.green,
                      size: 80,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      resObj.message, // ✅ ใช้ message จาก response
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "ยอดเงินคงเหลือ: ${resObj.user.wallet} บาท", // ✅ ใช้ user.wallet จาก response
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 16,
                        color: Colors.green,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.pop(context);
                          Navigator.pop(context); // กลับไปหน้า WalletPage
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text("ตกลง"),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      } else if (response.statusCode == 404) {
        // เซิร์ฟเวอร์แจ้งไม่พบผู้ใช้ -> เด้งออก
        await _forceLogoutDialog();
        setState(() => responseText = 'ไม่พบผู้ใช้');
      } else {
        setState(() {
          responseText = 'ไม่สำเร็จ (${response.statusCode}) ${response.body}';
        });
      }
    } catch (e) {
      setState(() {
        responseText = 'เกิดข้อผิดพลาด: $e';
      });
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;

    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            SizedBox.expand(
              child: Image.asset(
                'assets/images/bg (2).png',
                fit: BoxFit.cover,
                alignment: Alignment.topCenter,
              ),
            ),
            Container(height: 320, color: const Color(0xAA55D6DD)),

            SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Back + Title
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(
                            Icons.arrow_back_ios_new_rounded,
                            color: Colors.white,
                          ),
                          onPressed: () => Navigator.pop(context),
                        ),
                        const SizedBox(width: 4),
                        const Text(
                          'LOTTERY',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            letterSpacing: 1.3,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    Center(
                      child: Container(
                        width: w.clamp(0, 420),
                        padding: const EdgeInsets.fromLTRB(18, 20, 18, 26),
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
                            // การ์ดวอลเล็ตเล็ก
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: const Color(0xFFE5E7EB),
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x1A000000),
                                    blurRadius: 8,
                                    offset: Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Row(
                                children: [
                                  const CircleAvatar(
                                    radius: 18,
                                    backgroundColor: Color(0xFFFFF3E0),
                                    child: Icon(
                                      Icons.account_balance_wallet_rounded,
                                      color: Colors.orange,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  const Text(
                                    'วอลเล็ต',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 16,
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    _fmt(widget.balance),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: Colors.black54,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 22),

                            // ช่องกรอกจำนวน
                            TextField(
                              controller: amountCtl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: false,
                                  ),
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              decoration: InputDecoration(
                                hintText: '0',
                                filled: true,
                                fillColor: const Color(0xFFF7F7F7),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                            const SizedBox(height: 24),

                            // ปุ่มเติมเงิน
                            SizedBox(
                              width: double.infinity,
                              height: 48,
                              child: ElevatedButton(
                                onPressed: _submitting ? null : _submit,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFFE0A007),
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  elevation: 0,
                                ),
                                child: _submitting
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Text(
                                        'เติมเงิน',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: .2,
                                        ),
                                      ),
                              ),
                            ),

                            if (responseText.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              Text(
                                responseText,
                                style: const TextStyle(color: Colors.red),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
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
