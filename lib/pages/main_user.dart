import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_application_2/model/request/withdraw_post_req.dart';
import 'package:http/http.dart' as http;

import 'package:flutter_application_2/widgets/app_footer.dart';
import '../config/config.dart';
import '../model/response/Lotto_response.dart';
import '../widgets/app_header.dart';
import '../model/response/Wallet_Get_Request.dart';
import '../model/request/orders_post_req.dart';

import 'package:flutter_application_2/pages/wallet_up.dart';
import 'package:flutter_application_2/pages/login.dart'; // ➕ ใช้พาไปหน้า Login ตอนบังคับออก

class MainUser extends StatefulWidget {
  final int userIdx;
  const MainUser({super.key, required this.userIdx});

  @override
  State<MainUser> createState() => _MainUserState();
}

class _MainUserState extends State<MainUser> {
  // เปลี่ยนเป็น nullable เพื่อกันการอ่านก่อนถูก set
  String? apiUrl;

  final TextEditingController searchCtl = TextEditingController();

  WalletGetRequest? _wallet;
  Future<WalletGetRequest>? _walletFuture;

  Future<List<LottoResponse>>? _future;
  List<LottoResponse> _all = [];
  List<LottoResponse> _filtered = [];

  bool _canShow(LottoResponse e) {
    final s = (e.status ?? '').trim();
    return s == 'ยังไม่ถูกซื้อ' || s.isEmpty || s.toLowerCase() == 'available';
    // เพิ่มสถานะอื่น ๆ ที่ถือว่ายังขายได้ตามต้องการ
  }

  String pretty(String? six) {
    final raw = (six ?? '').replaceAll(RegExp(r'\D'), '');
    final s = raw.padLeft(6, '0').substring(0, 6);
    return '${s.substring(0, 3)} ${s.substring(3)}';
  }

  @override
  void initState() {
    super.initState();
    Configuration.getConfig().then((cfg) {
      if (!mounted) return;
      setState(() => apiUrl = cfg['apiEndpoint']);
    });
    _load();
    _loadWallet();
  }

  // =========================
  // GUARD: กันการทำงานภายในหน้า
  // =========================

  /// ตรวจว่าผู้ใช้ยังมีอยู่จริงจาก API `/users/{id}`
  /// - คืน true เมื่อยังใช้งานได้
  /// - ถ้าไม่พบ/พัง จะแสดง dialog และพาไป login จากนั้นคืน false
  Future<bool> _ensureUserValid() async {
    try {
      // กันเลขผิดปกติ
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

      // ใช้ endpoint เดียวกับที่โหลด wallet (ในไฟล์นี้ใช้ /users/{id} อยู่แล้ว)
      final url = Uri.parse('$base/users/${widget.userIdx}');
      final res = await http.get(url);

      if (res.statusCode != 200) {
        await _forceLogoutDialog();
        return false;
      }

      // body ต้องมีอย่างน้อย user_id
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
  // โหลดข้อมูล
  // =========================

  // โหลดรายการลอตเตอรี่
  void _load() async {
    final config = await Configuration.getConfig();
    final base = config['apiEndpoint'];
    final url = '$base/lotto';

    setState(() {
      _future = http.get(Uri.parse(url)).then((res) {
        if (res.statusCode != 200) {
          throw Exception('โหลดรายการ lotto ไม่สำเร็จ (${res.statusCode})');
        }

        final body = jsonDecode(res.body);

        final list = (body is Map && body.containsKey('lotto'))
            ? (body['lotto'] as List)
                  .map((e) => LottoResponse.fromJson(e))
                  .toList()
            : (body as List).map((e) => LottoResponse.fromJson(e)).toList();

        _all = list;
        _filtered = list.where(_canShow).toList();
        return list;
      });
    });
  }

  // โหลดยอดเงินกระเป๋า
  void _loadWallet() async {
    final config = await Configuration.getConfig();
    final base = config['apiEndpoint'];

    final url = '$base/users/${widget.userIdx}';

    setState(() {
      _walletFuture = http.get(Uri.parse(url)).then((res) {
        if (res.statusCode != 200) {
          throw Exception('โหลด wallet ไม่สำเร็จ (${res.statusCode})');
        }
        final data = jsonDecode(res.body);

        final w = WalletGetRequest(
          userId: data['user_id'] ?? widget.userIdx,
          wallet: (data['wallet'] ?? '').toString(),
        );

        _wallet = w;
        return w;
      });
    });
  }

  void _filter() {
    final q = searchCtl.text.trim();
    if (q.isEmpty) {
      setState(() => _filtered = _all.where(_canShow).toList());
      return;
    }
    setState(() {
      _filtered = _all
          .where(_canShow)
          .where((e) => (e.number ?? '').contains(q))
          .toList();
    });
  }

  // =========================
  // Actions ที่ต้องใช้ userId
  // =========================

  // ---------- POST orders ----------
  Future<void> orders(int userId, int lottoId, double price) async {
    // ✋ กันก่อนสั่งซื้อ: ตรวจ user ยังอยู่ไหม
    final ok = await _ensureUserValid();
    if (!ok) return;

    try {
      // ✅ เช็คเงินอีกครั้ง
      final walletVal = double.tryParse(_wallet?.wallet ?? '0') ?? 0;
      if (walletVal < price) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("❌ ยอดเงินไม่พอในการซื้อสลาก")),
        );
        return;
      }

      // กันกรณี apiUrl ยังไม่ถูกตั้งค่า
      final base = apiUrl ?? (await Configuration.getConfig())['apiEndpoint'];

      // 1) ยิง API orders
      final req = OrdersPostReq(userId: userId, lottoId: lottoId);
      final response = await http.post(
        Uri.parse('$base/orders'),
        headers: {"Content-Type": "application/json; charset=utf-8"},
        body: ordersPostReqToJson(req),
      );

      if (response.statusCode == 200) {
        // 2) ยิง API withdraw เพื่อตัดเงิน
        final reqWithdraw = WithdrawPostReq(amount: price.toInt());
        final responseWithdraw = await http.post(
          Uri.parse('$base/withdraw/$userId'),
          headers: {"Content-Type": "application/json; charset=utf-8"},
          body: withdrawPostReqToJson(reqWithdraw),
        );

        if (responseWithdraw.statusCode == 200) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("✅ ซื้อสลากและหักเงินสำเร็จ")),
          );
          _load();
          _loadWallet();
        } else {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                "⚠ สั่งซื้อสำเร็จ แต่หักเงินไม่สำเร็จ: "
                "${responseWithdraw.statusCode}",
              ),
            ),
          );
        }
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("❌ ซื้อสลากไม่สำเร็จ: ${response.statusCode}"),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("เกิดข้อผิดพลาดในการซื้อสลาก")),
      );
    }
  }

  // ---------- Dialog ยืนยันซื้อ ----------
  void _showConfirm(
    String shownNumber,
    double price,
    double wallet,
    int lottoId,
  ) async {
    // ✋ กันก่อนเปิด dialog ซื้อ: ตรวจ user ยังอยู่ไหม
    final ok = await _ensureUserValid();
    if (!ok) return;

    if (wallet < price) {
      await showDialog(
        context: context,
        barrierDismissible: true,
        builder: (_) => Dialog(
          backgroundColor: const Color(0xFF55D6DD),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'ไม่สามารถดำเนินการได้',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                const Text(
                  'ยอดเงินใน wallet ไม่เพียงพอ',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.orange,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text(
                          'ตกลง',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () async {
                          // ✋ กันก่อนจะไปเติมเงิน: ตรวจ user
                          final ok2 = await _ensureUserValid();
                          if (!ok2) return;

                          Navigator.pop(context);
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => WalletUpPage(
                                userIdx: widget.userIdx,
                                balance:
                                    double.tryParse(_wallet?.wallet ?? '0') ??
                                    0,
                              ),
                            ),
                          );
                          _loadWallet();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text(
                          'เติมเงิน',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
      return;
    }

    // ✅ ใช้ StatefulBuilder + ตัวแปร processing เพื่อ "ซ่อนปุ่ม" ระหว่าง await
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false, // กันกดปิดระหว่างกำลังสั่งซื้อ
      builder: (_) {
        bool processing = false;

        return StatefulBuilder(
          builder: (context, setDialogState) {
            Widget actions;
            if (processing) {
              actions = const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Center(child: CircularProgressIndicator()),
              );
            } else {
              actions = Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context, false),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFF5A623),
                        foregroundColor: Colors.white,
                      ),
                      child: const Text(
                        'ไม่',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        // ✋ กันก่อนสั่งซื้อ (กันซ้ำซ้อนอีกชั้น)
                        final ok3 = await _ensureUserValid();
                        if (!ok3) return;

                        // กันกดซ้ำ
                        if (processing) return;
                        setDialogState(() => processing = true);

                        try {
                          await orders(widget.userIdx, lottoId, price);
                          if (Navigator.of(context).canPop()) {
                            Navigator.pop(context, true);
                          }
                        } catch (_) {
                          setDialogState(() => processing = false);
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF51B05A),
                        foregroundColor: Colors.white,
                      ),
                      child: const Text(
                        'ใช่',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              );
            }

            return Dialog(
              backgroundColor: const Color(0xFF9BE2EA),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'คำเตือน',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'คุณตกลงที่จะซื้อหรือไม่',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE0F5F7),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Center(
                        child: Text(
                          shownNumber,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: Colors.black,
                            letterSpacing: 1.5,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    actions,
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (result == true && mounted) {
      _load();
      _loadWallet();
    }
  }

  // =========================
  // UI
  // =========================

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
            Container(
              height: 320,
              decoration: const BoxDecoration(color: Color(0xAA55D6DD)),
            ),
            SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppHeader(userId: widget.userIdx),
                    const SizedBox(height: 16),
                    const Center(
                      child: Text(
                        'ยินดีต้อนรับ',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Center(
                      child: Container(
                        width: w.clamp(0, 420),
                        padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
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
                            const Text(
                              'ลอตเตอรี่',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF222222),
                              ),
                            ),
                            const SizedBox(height: 14),
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF7FAFC),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: const Color(0xFFE5E7EB),
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x14000000),
                                    blurRadius: 8,
                                    offset: Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Column(
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: TextField(
                                          controller: searchCtl,
                                          keyboardType: TextInputType.number,
                                          textAlign: TextAlign.center,
                                          onChanged: (_) => _filter(),
                                          decoration: InputDecoration(
                                            hintText: 'พิมพ์เลขเพื่อค้นหา',
                                            filled: true,
                                            fillColor: const Color(0xFFF0F2F7),
                                            contentPadding:
                                                const EdgeInsets.symmetric(
                                                  horizontal: 14,
                                                  vertical: 10,
                                                ),
                                            border: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              borderSide: const BorderSide(
                                                color: Color(0xFFE0E6ED),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      SizedBox(
                                        height: 42,
                                        child: ElevatedButton(
                                          onPressed: _load,
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: const Color(
                                              0xFF7C9EE4,
                                            ),
                                            foregroundColor: Colors.white,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            elevation: 0,
                                          ),
                                          child: const Text(
                                            'รีเฟรช',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  FutureBuilder<List<LottoResponse>>(
                                    future: _future,
                                    builder: (context, snap) {
                                      if (snap.connectionState ==
                                          ConnectionState.waiting) {
                                        return const Padding(
                                          padding: EdgeInsets.symmetric(
                                            vertical: 24,
                                          ),
                                          child: Center(
                                            child: CircularProgressIndicator(),
                                          ),
                                        );
                                      }
                                      if (snap.hasError) {
                                        return Padding(
                                          padding: const EdgeInsets.all(16.0),
                                          child: Column(
                                            children: [
                                              Text(
                                                'โหลดข้อมูลไม่สำเร็จ: ${snap.error}',
                                                style: const TextStyle(
                                                  color: Colors.red,
                                                ),
                                              ),
                                              const SizedBox(height: 8),
                                              OutlinedButton(
                                                onPressed: _load,
                                                child: const Text('ลองใหม่'),
                                              ),
                                            ],
                                          ),
                                        );
                                      }

                                      final items = _filtered;
                                      if (items.isEmpty) {
                                        return const Padding(
                                          padding: EdgeInsets.symmetric(
                                            vertical: 24,
                                          ),
                                          child: Text(
                                            'ไม่พบรายการ',
                                            style: TextStyle(
                                              color: Colors.black54,
                                            ),
                                          ),
                                        );
                                      }

                                      return GridView.builder(
                                        shrinkWrap: true,
                                        physics:
                                            const NeverScrollableScrollPhysics(),
                                        gridDelegate:
                                            const SliverGridDelegateWithFixedCrossAxisCount(
                                              crossAxisCount: 2,
                                              mainAxisSpacing: 12,
                                              crossAxisSpacing: 12,
                                              mainAxisExtent: 130,
                                            ),
                                        itemCount: items.length,
                                        itemBuilder: (_, i) {
                                          final item = items[i];
                                          return _TicketCard(
                                            number: pretty(item.number),
                                            price: (item.price ?? '0'),
                                            status: (item.status ?? ''),
                                            onTap: () {
                                              final priceVal =
                                                  double.tryParse(
                                                    item.price ?? '0',
                                                  ) ??
                                                  0;
                                              final walletVal =
                                                  double.tryParse(
                                                    _wallet?.wallet ?? '0',
                                                  ) ??
                                                  0;
                                              _showConfirm(
                                                pretty(item.number),
                                                priceVal,
                                                walletVal,
                                                item.lottoId!,
                                              );
                                            },
                                          );
                                        },
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: AppFooter(userIdx: widget.userIdx, activeIndex: 0),
    );
  }
}

// ===== Widgets =====

class _TicketCard extends StatelessWidget {
  final String number;
  final String price;
  final String status;
  final VoidCallback? onTap;

  const _TicketCard({
    required this.number,
    required this.price,
    required this.status,
    this.onTap,
  });

  String _fmtBaht(String s) {
    final v = double.tryParse(s) ?? 0;
    return v.toStringAsFixed(2);
    // ถ้าต้องการฟอร์แมตแบบมีคอมม่าก็ไปใช้ intl.NumberFormat ได้
  }

  @override
  Widget build(BuildContext context) {
    final s = status.trim().toLowerCase();
    final isAvailable = s.isEmpty || s == 'ยังไม่ถูกซื้อ' || s == 'available';
    final label = isAvailable ? 'ยังไม่ถูกซื้อ' : 'ถูกซื้อแล้ว';

    return Container(
      padding: const EdgeInsets.all(6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: isAvailable ? onTap : null, // กันกดถ้าซื้อแล้ว
            child: Container(
              height: 52,
              decoration: BoxDecoration(
                color: const Color(0xFFE8EDFF),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFF8AD0EC), width: 1.4),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x1F000000),
                    blurRadius: 6,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  number,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 2,
                    color: Color(0xFF1E293B),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${_fmtBaht(price)} บาท',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Colors.black87,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: isAvailable
                      ? const Color(0xFFE6F8F0)
                      : const Color(0xFFFFEFEF),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: isAvailable
                        ? const Color(0xFF0B8F55)
                        : const Color(0xFFD93D3D),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
