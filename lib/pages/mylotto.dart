import 'dart:convert';
import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../widgets/app_header.dart';
import '../widgets/app_footer.dart';
import '../config/config.dart';
import '../model/response/mylotto_post_res.dart';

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
    _future = _loadMyLottery();
  }

  // โหลดข้อมูลจาก API
  Future<MylottoPostRes?> _loadMyLottery() async {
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
      appBar: AppHeader(userId: widget.userIdx),
      extendBodyBehindAppBar: true, // ให้พื้นหลังลอดใต้หัว
      backgroundColor: const Color(0xFF9CE3F3), // โทนฟ้ารอง พกรูปไม่ทัน

      body: Stack(
        children: [
          // 1) ไล่สีเต็มจอ (เผื่อรูปไม่เจอ/โหลดช้า)
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFF9CE3F3),
                    Color(0xFF7FD1EC),
                    Color(0xFF6BC6EF),
                  ],
                ),
              ),
            ),
          ),

          // 2) รูปพื้นหลังเต็มจอ
          Positioned.fill(
            child: Image.asset(
              'assets/images/bg (2).png',
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
          ),

          // 3) ไล่สีโปร่งช่วยให้อ่านง่าย
          const Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.center,
                    colors: [Color(0xAA55D6DD), Colors.transparent],
                  ),
                ),
              ),
            ),
          ),

          // 4) เนื้อหา
          SafeArea(
            top: false, // เราจัดชดเชยหัวเอง
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 16,
                ),
                child: Column(
                  children: [
                    const SizedBox(height: kToolbarHeight + 12), // ชดเชยหัว
                    // กล่องเนื้อหา (สีขาวเฉพาะการ์ด)
                    Container(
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
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ),
        ],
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
