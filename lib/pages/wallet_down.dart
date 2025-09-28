import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_application_2/config/config.dart';
import 'package:flutter_application_2/widgets/app_footer.dart';
import 'package:http/http.dart' as http;

import 'package:flutter_application_2/model/request/withdraw_post_req.dart';
import 'package:flutter_application_2/model/response/withdraw_post_res.dart';

class WalletDownPage extends StatefulWidget {
  final int userIdx;
  final double balance; // ยอดปัจจุบัน (โชว์ในการ์ด/ใช้ตรวจสิทธิ์)
  const WalletDownPage({
    super.key,
    required this.userIdx,
    required this.balance,
  });

  @override
  State<WalletDownPage> createState() => _WalletDownPageState();
}

class _WalletDownPageState extends State<WalletDownPage> {
  final TextEditingController amountCtl = TextEditingController(text: '0');
  String? apiUrl; // base API endpoint จาก config
  String responseText = '';

  @override
  void initState() {
    super.initState();
    // โหลดค่า config
    Configuration.getConfig().then((cfg) {
      setState(() => apiUrl = cfg['apiEndpoint']); // เช่น http://10.0.2.2:3000
    });
  }

  String _fmt(num n) => n
      .toStringAsFixed(0)
      .replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',');

  Future<void> _submit() async {
    final raw = amountCtl.text.trim();
    final amt = int.tryParse(raw) ?? 0;

    if (amt <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('กรุณากรอกจำนวนเงินให้ถูกต้อง')),
      );
      return;
    }
    if (amt > widget.balance) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('ยอดเงินไม่เพียงพอ')));
      return;
    }

    // ✅ ใช้ Request Model
    final req = WithdrawPostReq(amount: amt);

    try {
      final response = await http.post(
        Uri.parse('$apiUrl/withdraw/${widget.userIdx}'),
        headers: {"Content-Type": "application/json; charset=utf-8"},
        body: withdrawPostReqToJson(req),
      );

      log('Response status: ${response.statusCode}');
      log('Response body: ${response.body}');

      if (response.statusCode == 200) {
        // ✅ parse response JSON -> WithdrawPostRes
        final resObj = withdrawPostResFromJson(response.body);

        // ✅ แสดง Popup เมื่อถอนเงินสำเร็จ
        showDialog(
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
                      resObj.message, // ✅ ใช้ข้อความจาก backend
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "ยอดเงินคงเหลือ: ${resObj.user.wallet} บาท", // ✅ ใช้ user.wallet
                      style: const TextStyle(
                        fontSize: 18,
                        color: Colors.green,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context);
                        Navigator.pop(context);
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
                  ],
                ),
              ),
            );
          },
        );
      } else {
        setState(() {
          responseText = 'ไม่สำเร็จ (${response.statusCode}) ${response.body}';
        });
      }
    } catch (e) {
      setState(() {
        responseText = 'เกิดข้อผิดพลาด: $e';
      });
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
                            Image.asset(
                              'assets/images/lottery_logo.png',
                              height: 88,
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) => const Icon(
                                Icons.confirmation_number_rounded,
                                size: 64,
                                color: Color(0xFF3AA7C3),
                              ),
                            ),
                            const SizedBox(height: 16),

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

                            const Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                'จำนวนเงินที่จะถอน',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF3A3A3A),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),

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
                                  borderSide: const BorderSide(
                                    color: Color(0xFFE0E0E0),
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  borderSide: const BorderSide(
                                    color: Color(0xFFE0E0E0),
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(height: 24),

                            SizedBox(
                              width: double.infinity,
                              height: 48,
                              child: ElevatedButton(
                                onPressed: _submit,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFFE0A007),
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  elevation: 0,
                                ),
                                child: const Text(
                                  'ถอนเงิน',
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
