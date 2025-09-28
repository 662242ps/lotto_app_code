import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../config/config.dart';
import '../widgets/app_footer.dart';
import '../widgets/app_header.dart';

// models
import '../model/response/Reward_Rasponse.dart'; // RewardRasponse / Reward
import '../model/response/Mylotto_Response.dart'; // MylottotResponse / Order
// โมเดล request สำหรับ redeem (ชื่อเดิมที่ให้มาเป็น OrderRasponse)
import '../model/request/Order_Raquest.dart';

class CheckReward extends StatefulWidget {
  final int userIdx;
  const CheckReward({super.key, required this.userIdx});

  @override
  State<CheckReward> createState() => _CheckRewardState();
}

class _CheckRewardState extends State<CheckReward> {
  bool hasResult = false; // มีการประกาศรางวัลแล้วหรือยัง
  bool _loading = false; // โหลดผลรางวัลล่าสุดอยู่หรือไม่
  bool _loadingMy = false; // โหลดลอตเตอรี่ของฉันอยู่หรือไม่

  // เก็บเลขรางวัลที่ดึงมา
  String? p1, p2, p3, last3, last2;

  // my lotto
  List<Order> _myOrders = [];

  @override
  void initState() {
    super.initState();
    _refreshAll();
  }

  Future<void> _refreshAll() async {
    await Future.wait([_loadLatest(), _loadMyLotto()]);
  }

  // ---------- helpers ----------
  String _fixLen(String s, int len) {
    final t = s.trim();
    final padded = t.padLeft(len, '0');
    return padded.substring(padded.length - len);
  }

  String _pretty6(String? six) {
    final raw = (six ?? '').replaceAll(RegExp(r'\D'), '');
    final s = raw.padLeft(6, '0').substring(0, 6);
    return '${s.substring(0, 3)} ${s.substring(3)}';
  }

  void _clearAll() {
    p1 = null;
    p2 = null;
    p3 = null;
    last3 = null;
    last2 = null;
  }

  void _applyRewards(RewardRasponse resp) {
    _clearAll();
    bool anyWin = false;

    for (final r in resp.rewards) {
      final wRaw = r.winning;
      if (wRaw == null) continue;
      final w = wRaw.toString().trim();
      if (w.isEmpty) continue;

      anyWin = true;
      switch (r.tier) {
        case 1:
          p1 = _fixLen(w, 6);
          break;
        case 2:
          p2 = _fixLen(w, 6);
          break;
        case 3:
          p3 = _fixLen(w, 6);
          break;
        case 4:
          last3 = _fixLen(w, 3);
          break;
        case 5:
          last2 = _fixLen(w, 2);
          break;
      }
    }

    setState(() => hasResult = anyWin);
  }

  // ---------- โหลดผลรางวัลงวดล่าสุด ----------
  Future<void> _loadLatest() async {
    if (_loading) return;
    setState(() => _loading = true);

    try {
      final cfg = await Configuration.getConfig();
      final base = cfg['apiEndpoint'] as String;
      final url = Uri.parse('$base/reward/latest');

      final res = await http.get(url);
      if (res.statusCode != 200) {
        _clearAll();
        setState(() => hasResult = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('โหลดผลล่าสุดไม่สำเร็จ: ${res.statusCode}')),
        );
        return;
      }

      final resp = rewardRasponseFromJson(res.body);
      _applyRewards(resp);
    } catch (e) {
      _clearAll();
      setState(() => hasResult = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('ผิดพลาดขณะโหลดผลล่าสุด: $e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ---------- โหลดลอตเตอรี่ของฉัน ----------
  Future<void> _loadMyLotto() async {
    if (_loadingMy) return;
    setState(() => _loadingMy = true);

    try {
      final cfg = await Configuration.getConfig();
      final base = cfg['apiEndpoint'] as String;
      final url = Uri.parse('$base/mylotto/${widget.userIdx}');

      const headers = {"Content-Type": "application/json; charset=utf-8"};
      final res = await http.get(url, headers: headers);

      if (res.statusCode == 200) {
        final jsonData = jsonDecode(res.body);
        final parsed = MylottotResponse.fromJson(jsonData);
        setState(() => _myOrders = parsed.orders ?? []);
      } else {
        setState(() => _myOrders = []);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('โหลดลอตเตอรี่ของฉันไม่สำเร็จ: ${res.statusCode}'),
          ),
        );
      }
    } catch (e) {
      setState(() => _myOrders = []);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('ผิดพลาดขณะโหลดลอตเตอรี่ของฉัน: $e')),
      );
    } finally {
      if (mounted) setState(() => _loadingMy = false);
    }
  }

  // ---------- ตรวจรางวัลรายใบ: GET /orders/check/:order_id ----------
  Future<void> _checkOrder({
    required int orderId,
    required String shownNumber,
  }) async {
    // แสดง dialog กำลังตรวจ
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Dialog(
        insetPadding: EdgeInsets.symmetric(horizontal: 48),
        child: Padding(
          padding: EdgeInsets.all(20.0),
          child: SizedBox(
            height: 64,
            child: Center(child: CircularProgressIndicator()),
          ),
        ),
      ),
    );

    try {
      final cfg = await Configuration.getConfig();
      final base = cfg['apiEndpoint'] as String;
      final url = Uri.parse('$base/orders/check/$orderId');

      final res = await http.get(url);

      if (!mounted) return;
      Navigator.pop(context); // ปิด loading dialog

      if (res.statusCode != 200) {
        showDialog(
          context: context,
          builder: (_) => CheckResultDialog(
            isWin: null,
            numberShown: shownNumber,
            tier: null,
            prize: null,
            onClaim: null,
            message: 'ตรวจรางวัลไม่สำเร็จ\n(${res.statusCode}) ${res.body}',
          ),
        );
        return;
      }

      final data = jsonDecode(res.body) as Map<String, dynamic>;

      // กรณี “ยังไม่ออกรางวัล”
      if (data['message'] is String &&
          (data['message'] as String).contains('ยังไม่ออกรางวัล')) {
        showDialog(
          context: context,
          builder: (_) => CheckResultDialog(
            isWin: null,
            numberShown: shownNumber,
            tier: null,
            prize: null,
            onClaim: null,
            message: '⏳ ยังไม่ออกรางวัล\nกรุณาลองใหม่หลังประกาศผล',
          ),
        );
        return;
      }

      // ถูกรางวัล?
      final bool win = data['tier'] != null && data['prize'] != null;
      if (win) {
        final tier = data['tier'];
        final prize = data['prize'];

        showDialog(
          context: context,
          builder: (_) => CheckResultDialog(
            isWin: true,
            numberShown: shownNumber,
            tier: tier is int ? tier : int.tryParse('$tier'),
            prize: prize is int ? prize : int.tryParse('$prize'),
            onClaim: () {
              // ปิด dialog ผลตรวจ แล้วไปกด redeem
              Navigator.pop(context);
              _redeem(orderId: orderId, shownNumber: shownNumber);
            },
            message: null,
          ),
        );
      } else {
        showDialog(
          context: context,
          builder: (_) => CheckResultDialog(
            isWin: false,
            numberShown: shownNumber,
            tier: null,
            prize: null,
            onClaim: null,
            message: null,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context); // ปิด loading dialog
      showDialog(
        context: context,
        builder: (_) => CheckResultDialog(
          isWin: null,
          numberShown: shownNumber,
          tier: null,
          prize: null,
          onClaim: null,
          message: e.toString(),
        ),
      );
    }
  }

  // ---------- รับรางวัล: POST /orders/redeem ----------
  Future<void> _redeem({
    required int orderId,
    required String shownNumber,
  }) async {
    // loading dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Dialog(
        insetPadding: EdgeInsets.symmetric(horizontal: 48),
        child: Padding(
          padding: EdgeInsets.all(20.0),
          child: SizedBox(
            height: 64,
            child: Center(child: CircularProgressIndicator()),
          ),
        ),
      ),
    );

    try {
      final cfg = await Configuration.getConfig();
      final base = cfg['apiEndpoint'] as String;
      final url = Uri.parse('$base/orders/redeem');

      final req = OrderRaquest(orderId: orderId); // {"order_id": ...}

      final res = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(req.toJson()),
      );

      if (!mounted) return;
      Navigator.pop(context); // ปิด loading

      if (res.statusCode != 200) {
        // แสดงข้อความ error
        showDialog(
          context: context,
          builder: (_) => CheckResultDialog(
            isWin: null,
            numberShown: shownNumber,
            tier: null,
            prize: null,
            onClaim: null,
            message: 'รับรางวัลไม่สำเร็จ\n(${res.statusCode}) ${res.body}',
          ),
        );
        return;
      }

      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final prize = data['prize'];
      final tier = data['tier'];
      final wallet = data['newWallet'];

      // แจ้งสำเร็จแบบสวย ๆ
      showDialog(
        context: context,
        builder: (_) => CheckResultDialog(
          isWin: true,
          numberShown: shownNumber,
          tier: tier is int ? tier : int.tryParse('$tier'),
          prize: prize is int ? prize : int.tryParse('$prize'),
          onClaim: () => Navigator.pop(context),
          message: null,
        ),
      );

      // รีเฟรชรายการ/สถานะ
      await _loadMyLotto();

      // snackbar บอกยอดเงินใหม่ (ถ้าอยาก)
      if (wallet != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('ยอดเงินคงเหลือใหม่: $wallet บาท')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context); // ปิด loading
      showDialog(
        context: context,
        builder: (_) => CheckResultDialog(
          isWin: null,
          numberShown: shownNumber,
          tier: null,
          prize: null,
          onClaim: null,
          message: 'เกิดข้อผิดพลาด: $e',
        ),
      );
    }
  }

  // แปลงค่าทุกชนิดให้เป็น int (รองรับ dynamic)
  int? _asInt(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    if (v is String) return int.tryParse(v.trim());
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: Colors.cyan[50],
      appBar: AppHeader(userId: widget.userIdx),

      body: RefreshIndicator(
        onRefresh: _refreshAll,
        child: Center(
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  // กล่องผลรางวัล (รอผล / แสดงผล + ลอตเตอรี่ของฉันในตัว)
                  Container(
                    width: screenWidth * 0.9,
                    constraints: const BoxConstraints(maxWidth: 420),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.blueAccent, width: 1.5),
                      boxShadow: const [
                        BoxShadow(
                          color: Colors.black12,
                          blurRadius: 8,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 24,
                        horizontal: 16,
                      ),
                      child: hasResult ? _buildResult() : _buildWaiting(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),

      bottomNavigationBar: AppFooter(activeIndex: 3, userIdx: widget.userIdx),
    );
  }

  // ---------- หน้ารอผล ----------
  Widget _buildWaiting() {
    return Column(
      children: [
        const Text(
          'ตรวจลอตเตอรี่',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 60),
        const Text(
          'ขณะนี้\nยังไม่สามารถตรวจรางวัลได้',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 20),
        SizedBox(
          height: 42,
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _loading ? null : _loadLatest,
            icon: const Icon(Icons.refresh),
            label: Text(_loading ? 'กำลังโหลด...' : 'เช็คอีกครั้ง'),
          ),
        ),
      ],
    );
  }

  // ---------- หน้าแสดงผล (รวม "ลอตเตอรี่ของฉัน" ไว้ด้านล่าง) ----------
  Widget _buildResult() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'ตรวจลอตเตอรี่',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),

        // รางวัลที่ 1
        const Text(
          'รางวัลที่ 1',
          textAlign: TextAlign.center,
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const Text('รางวัลละ 6,000,000', textAlign: TextAlign.center),
        const SizedBox(height: 4),
        _numberBox(p1 != null ? _pretty6(p1) : '--- ---'),
        const SizedBox(height: 16),

        // รางวัลที่ 2 และ 3
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _prizeColumn(
              'รางวัลที่ 2',
              'รางวัลละ 2,000,000',
              p2 != null ? _pretty6(p2) : '--- ---',
            ),
            _prizeColumn(
              'รางวัลที่ 3',
              'รางวัลละ 1,000,000',
              p3 != null ? _pretty6(p3) : '--- ---',
            ),
          ],
        ),
        const SizedBox(height: 16),

        // เลขท้าย 3 / 2 ตัว
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _prizeColumn(
              'รางวัลเลขท้าย 3ตัว',
              'รางวัลละ 3,000',
              last3 ?? '---',
            ),
            _prizeColumn('รางวัลเลขท้าย 2ตัว', 'รางวัลละ 2,000', last2 ?? '--'),
          ],
        ),

        // ===== ลอตเตอรี่ของฉัน =====
        const SizedBox(height: 24),
        const Divider(height: 1, thickness: 1, color: Colors.black12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: const Center(
            child: Text(
              'ลอตเตอรี่ของฉัน',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ),
        ),
        const Divider(height: 1, thickness: 1, color: Colors.black12),

        if (_loadingMy)
          const Padding(
            padding: EdgeInsets.all(24.0),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_myOrders.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24.0),
            child: Text("ไม่พบลอตเตอรี่ที่ซื้อ"),
          )
        else
          ListView.builder(
            physics: const NeverScrollableScrollPhysics(),
            shrinkWrap: true,
            padding: const EdgeInsets.all(16.0),
            itemCount: _myOrders.length,
            itemBuilder: (context, index) {
              final o = _myOrders[index];
              final d = o as dynamic; // ยืดหยุ่นชื่อ key

              // รองรับหลาย key และหลาย type
              final int? orderId =
                  _asInt(d.orderId) ?? _asInt(d.id) ?? _asInt(d.order_id);

              final shown = _pretty6(o.number);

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
                    shown,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  subtitle: Text(
                    "ราคา: ${o.price ?? '-'} บาท\nสถานะ: ${o.orderStatus ?? '-'}",
                    style: const TextStyle(fontSize: 12),
                  ),
                  onTap: orderId == null
                      ? null
                      : () => _checkOrder(orderId: orderId, shownNumber: shown),
                  trailing: orderId == null
                      ? const Icon(Icons.error_outline, color: Colors.redAccent)
                      : const Icon(Icons.chevron_right),
                ),
              );
            },
          ),

        const SizedBox(height: 12),
        SizedBox(
          height: 42,
          child: OutlinedButton.icon(
            onPressed: (_loading || _loadingMy) ? null : _refreshAll,
            icon: const Icon(Icons.refresh),
            label: Text(
              (_loading || _loadingMy) ? 'กำลังโหลด...' : 'รีเฟรชรายการ',
            ),
          ),
        ),
      ],
    );
  }

  Widget _prizeColumn(String title, String subtitle, String number) {
    return Column(
      children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        Text(subtitle, style: const TextStyle(fontSize: 12)),
        const SizedBox(height: 4),
        _numberBox(number),
      ],
    );
  }

  Widget _numberBox(String num) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.black26),
      ),
      child: Text(
        num,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
        ),
      ),
    );
  }
}

/// ===== Dialog แบบใหม่ (หน้าตาตามภาพ) =====
class CheckResultDialog extends StatelessWidget {
  final bool?
  isWin; // true = ถูกรางวัล, false = ไม่ถูก, null = ข้อความกลาง/ผิดพลาด
  final String numberShown; // เลขสำหรับโชว์ (เว้นวรรค 3-3 แล้ว)
  final int? tier; // ชั้นรางวัล (ถ้าถูกรางวัล)
  final int? prize; // มูลค่า (ถ้าถูกรางวัล)
  final VoidCallback? onClaim; // กด "รับรางวัล"
  final String? message; // ข้อความพิเศษ (ยังไม่ออกรางวัล/ผิดพลาด)

  const CheckResultDialog({
    super.key,
    required this.isWin,
    required this.numberShown,
    required this.tier,
    required this.prize,
    required this.onClaim,
    required this.message,
  });

  Color get _cardColor => const Color(0xFF98E0E0);
  Color get _chipColor => const Color(0xFFE4F3F3);
  Color get _primary => const Color(0xFF7D9BEF);
  Color get _accept => const Color(0xFF6AAAE3);
  TextStyle get _btnText =>
      const TextStyle(color: Colors.white, fontWeight: FontWeight.w800);

  @override
  Widget build(BuildContext context) {
    final bool win = isWin == true;
    final bool neutral = isWin == null;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Container(
        width: 320,
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
        decoration: BoxDecoration(
          color: _cardColor,
          borderRadius: BorderRadius.circular(12),
          boxShadow: const [
            BoxShadow(
              color: Color(0x33000000),
              blurRadius: 10,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              win
                  ? Icons.sentiment_satisfied_alt_rounded
                  : (neutral
                        ? Icons.info_outline_rounded
                        : Icons.sentiment_dissatisfied_rounded),
              size: 64,
              color: Colors.black54,
            ),
            const SizedBox(height: 6),

            if (win) ...[
              const Text(
                'ดีใจด้วย',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
              ),
              Text(
                'คุณถูกรางวัลที่ ${tier ?? '-'}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                'เงินรางวัล  ${prize != null ? _formatBaht(prize!) : 'xxxxx'}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ] else if (neutral) ...[
              const Text(
                'แจ้งเตือน',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
              ),
              Text(
                message ?? '',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ] else ...[
              const Text(
                'เสียใจด้วย',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
              ),
              const Text(
                'คุณไม่ถูกรางวัล',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
            ],

            const SizedBox(height: 12),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                color: _chipColor,
                borderRadius: BorderRadius.circular(8),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x22000000),
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  numberShown,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 14),

            if (win) ...[
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: onClaim,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _accept,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: Text('รับรางวัล', style: _btnText),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: Text('ตกลง', style: _btnText),
                    ),
                  ),
                ],
              ),
            ] else ...[
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text('ตกลง', style: _btnText),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // helper ฟอร์แมตเงิน
  static String _formatBaht(int n) {
    final s = n.toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      final revIdx = s.length - i - 1;
      buf.write(s[i]);
      if (revIdx % 3 == 0 && i != s.length - 1) buf.write(',');
    }
    return '$buf บาท';
  }
}
