import 'dart:convert';
import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:flutter_application_2/widgets/app_footer.dart';
import 'package:flutter_application_2/widgets/app_header.dart';
import 'package:http/http.dart' as http;

// import model
import '../model/response/mylotto_post_res.dart';
import '../config/config.dart';

class MyLottery extends StatefulWidget {
  final int userIdx;
  const MyLottery({super.key, required this.userIdx});

  @override
  State<MyLottery> createState() => _MyLotteryState();
}

class _MyLotteryState extends State<MyLottery> {
  Future<MylottoPostRes?>? _future;

  @override
  void initState() {
    super.initState();
    _future = showMylottery();
  }

  // โหลดข้อมูลจาก API
  Future<MylottoPostRes?> showMylottery() async {
    try {
      final cfg = await Configuration.getConfig();
      final base = cfg['apiEndpoint'];
      final url = '$base/mylotto/${widget.userIdx}';

      final response = await http.get(
        Uri.parse(url),
        headers: {"Content-Type": "application/json; charset=utf-8"},
      );

      if (response.statusCode == 200) {
        final jsonData = jsonDecode(response.body);
        return MylottoPostRes.fromJson(jsonData);
      } else {
        log("❌ API error: ${response.statusCode} ${response.body}");
      }
    } catch (e) {
      log("⚠ showMylottery error: $e");
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: Colors.cyan[50],
      appBar: AppHeader(userId: widget.userIdx),
      body: Center(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              width: screenWidth * 0.9,
              constraints: const BoxConstraints(maxWidth: 400),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: FutureBuilder<MylottoPostRes?>(
                future: _future,
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.all(24.0),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  if (snap.hasError) {
                    return Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Text(
                        "⚠ Error: ${snap.error}",
                        style: const TextStyle(color: Colors.red),
                      ),
                    );
                  }
                  final data = snap.data;
                  if (data == null ||
                      data.orders == null ||
                      data.orders!.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.all(24.0),
                      child: Text("ไม่พบลอตเตอรี่ที่ซื้อ"),
                    );
                  }

                  return LotteryList(orders: data.orders!);
                },
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: AppFooter(activeIndex: 1, userIdx: widget.userIdx),
    );
  }
}

class LotteryList extends StatelessWidget {
  final List<Order> orders;
  const LotteryList({super.key, required this.orders});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Divider(height: 1, thickness: 1, color: Colors.black12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: const Center(
            child: Text(
              'ลอตเตอรี่ที่ซื้อ',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ),
        ),
        const Divider(height: 1, thickness: 1, color: Colors.black12),

        // แสดงรายการสลากที่ซื้อจาก orders
        ListView.builder(
          physics: const NeverScrollableScrollPhysics(),
          shrinkWrap: true,
          padding: const EdgeInsets.all(16.0),
          itemCount: orders.length,
          itemBuilder: (context, index) {
            final o = orders[index];
            return Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 2,
              margin: const EdgeInsets.symmetric(vertical: 8.0),
              child: ListTile(
                leading: SizedBox(
                  width: 40,
                  height: 40,
                  child: Image.asset(
                    'assets/images/4984058.png',
                    fit: BoxFit.contain,
                  ),
                ),
                title: Text(
                  o.number ?? "-",
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                subtitle: Text(
                  "ราคา: ${o.price ?? '-'} บาท\nสถานะ: ${o.orderStatus ?? '-'}",
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
