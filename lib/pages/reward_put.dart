import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../config/config.dart'; // Configuration.getConfig()
import '../model/request/Reward_Request.dart'; // RewardRequest { id, statusType }
import '../model/response/Reward_Rasponse.dart'; // RewardRasponse / Reward

class RewardPutPace extends StatefulWidget {
  final int userIdx;
  const RewardPutPace({super.key, required this.userIdx});

  @override
  State<RewardPutPace> createState() => _RewardPutState();
}

class _RewardPutState extends State<RewardPutPace> {
  // readOnly controllers สำหรับโชว์ผลรางวัล
  final TextEditingController prize1Ctl = TextEditingController();
  final TextEditingController prize2Ctl = TextEditingController();
  final TextEditingController prize3Ctl = TextEditingController();
  final TextEditingController last3Ctl = TextEditingController();
  final TextEditingController last2Ctl = TextEditingController();

  bool _busy = false;
  bool _hasWinning = false; // ✅ มีเลขรางวัลประกาศแล้วหรือยัง
  int? _rewardId;
  DateTime? _rewardDate;

  @override
  void initState() {
    super.initState();
    _loadLatest(); // โหลดผลรางวัลงวดล่าสุดทันทีที่เข้าหน้า
  }

  // -------- helpers --------
  String _fixLen(String s, int len) {
    final padded = s.padLeft(len, '0');
    return padded.substring(padded.length - len);
  }

  void _clearAll() {
    prize1Ctl.clear();
    prize2Ctl.clear();
    prize3Ctl.clear();
    last3Ctl.clear();
    last2Ctl.clear();
  }

  void _applyRewards(RewardRasponse resp) {
    _rewardId = resp.rewardId;
    _rewardDate = resp.date;

    _clearAll();

    bool anyWin = false;

    for (final r in resp.rewards) {
      final winRaw = r.winning;
      if (winRaw == null) continue;
      final win = winRaw.toString().trim();
      if (win.isEmpty) continue;

      anyWin = true; // ✅ เจอเลขรางวัลแล้ว

      switch (r.tier) {
        case 1:
          prize1Ctl.text = _fixLen(win, 6);
          break;
        case 2:
          prize2Ctl.text = _fixLen(win, 6);
          break;
        case 3:
          prize3Ctl.text = _fixLen(win, 6);
          break;
        case 4:
          last3Ctl.text = _fixLen(win, 3);
          break;
        case 5:
          last2Ctl.text = _fixLen(win, 2);
          break;
      }
    }

    setState(() {
      _hasWinning = anyWin;
    });
  }

  // ------------------ โหลดผลล่าสุดจาก GET /reward/latest ------------------
  Future<void> _loadLatest() async {
    try {
      final cfg = await Configuration.getConfig();
      final base = cfg['apiEndpoint'] as String;
      final url = Uri.parse('$base/reward/latest');

      final res = await http.get(url);
      if (res.statusCode != 200) {
        _clearAll();
        setState(() {
          _rewardId = null;
          _rewardDate = null;
          _hasWinning = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('โหลดผลล่าสุดไม่สำเร็จ: ${res.statusCode}')),
        );
        return;
      }

      final resp = rewardRasponseFromJson(res.body);
      _applyRewards(resp);
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('ผิดพลาดขณะโหลดผลล่าสุด: $e')));
    }
  }

  /// POST /reward/draw โดยส่ง { id, statusType }
  Future<void> _draw({required String statusType}) async {
    if (_busy) return;
    setState(() => _busy = true);

    try {
      final req = RewardRequest(id: widget.userIdx, statusType: statusType);

      final cfg = await Configuration.getConfig();
      final base = cfg['apiEndpoint'] as String;
      final url = Uri.parse('$base/reward/draw');

      final res = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(req.toJson()), // {"id":..., "statusType":"sold|all"}
      );

      if (res.statusCode != 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('สุ่มไม่สำเร็จ (${res.statusCode}): ${res.body}'),
          ),
        );
        return;
      }

      // หลังสุ่มเสร็จ โหลดผลล่าสุดมาโชว์
      await _loadLatest();

      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final mode = (data['mode'] ?? statusType).toString();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('✅ สุ่มรางวัลสำเร็จ (โหมด: $mode)')),
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('ผิดพลาด: $e')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _drawSoldOnly() => _draw(statusType: 'sold');
  Future<void> _drawAll() => _draw(statusType: 'all');

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;

    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            // BG
            SizedBox.expand(
              child: Container(
                decoration: const BoxDecoration(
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
                child: Align(
                  alignment: Alignment.topCenter,
                  child: Opacity(
                    opacity: .15,
                    child: Image.asset(
                      'assets/images/bg (2).png',
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: 260,
                    ),
                  ),
                ),
              ),
            ),

            SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Column(
                  children: [
                    const SizedBox(height: 8),
                    const Text(
                      'ออกรางวัล',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        letterSpacing: .5,
                      ),
                    ),
                    if (_rewardId != null || _rewardDate != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        [
                          if (_rewardId != null) 'งวดที่: $_rewardId',
                          if (_rewardDate != null)
                            'วันที่: ${_rewardDate!.toIso8601String().split("T").first}',
                        ].join('   |   '),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),

                    // Card
                    Container(
                      width: w.clamp(0, 420),
                      padding: const EdgeInsets.fromLTRB(18, 20, 18, 22),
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
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          // รางวัลที่ 1
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: const [
                              Text(
                                'รางวัลที่  ',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              Text(
                                '1',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'รางวัลละ: 6,000,000',
                            style: TextStyle(
                              color: Color(0xFF9AA1A9),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          _NumberBox(
                            controller: prize1Ctl,
                            maxLen: 6,
                            hint: '000000',
                          ),
                          const SizedBox(height: 18),

                          // รางวัล 2 & 3
                          Row(
                            children: const [
                              Expanded(
                                child: Column(
                                  children: [
                                    Text(
                                      'รางวัลที่  2',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    SizedBox(height: 4),
                                    Text(
                                      'รางวัลละ: 2,000,000',
                                      style: TextStyle(
                                        color: Color(0xFF9AA1A9),
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  children: [
                                    Text(
                                      'รางวัลที่  3',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    SizedBox(height: 4),
                                    Text(
                                      'รางวัลละ: 1,000,000',
                                      style: TextStyle(
                                        color: Color(0xFF9AA1A9),
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: _NumberBox(
                                  controller: prize2Ctl,
                                  maxLen: 6,
                                  hint: '000000',
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _NumberBox(
                                  controller: prize3Ctl,
                                  maxLen: 6,
                                  hint: '000000',
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 16),

                          // เลขท้าย 3 / 2
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF7FAFE),
                                    borderRadius: BorderRadius.circular(14),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Color(0x14000000),
                                        blurRadius: 8,
                                        offset: Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'รางวัลเลขท้าย  3ตัว',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      const Text(
                                        'รางวัลละ: 3,000',
                                        style: TextStyle(
                                          color: Color(0xFF9AA1A9),
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      _NumberBox(
                                        controller: last3Ctl,
                                        maxLen: 3,
                                        hint: '000',
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF7FAFE),
                                    borderRadius: BorderRadius.circular(14),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Color(0x14000000),
                                        blurRadius: 8,
                                        offset: Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'รางวัลเลขท้าย 2ตัว',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      const Text(
                                        'รางวัลละ: 2,000',
                                        style: TextStyle(
                                          color: Color(0xFF9AA1A9),
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      _NumberBox(
                                        controller: last2Ctl,
                                        maxLen: 2,
                                        hint: '00',
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 20),

                          // ปุ่มสุ่ม + รีเฟรชผลล่าสุด (แสดงเฉพาะเมื่อยังไม่มีการประกาศรางวัล)
                          if (!_hasWinning) ...[
                            Row(
                              children: [
                                Expanded(
                                  child: SizedBox(
                                    height: 44,
                                    child: ElevatedButton(
                                      onPressed: _busy ? null : _drawSoldOnly,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(
                                          0xFFF59E0B,
                                        ),
                                        foregroundColor: const Color(
                                          0xFF1F2937,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        elevation: 0,
                                      ),
                                      child: _busy
                                          ? const SizedBox(
                                              width: 18,
                                              height: 18,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                              ),
                                            )
                                          : const Text(
                                              'สุ่มรางวัลที่ขายได้',
                                              style: TextStyle(
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: SizedBox(
                                    height: 44,
                                    child: ElevatedButton(
                                      onPressed: _busy ? null : _drawAll,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(
                                          0xFFF59E0B,
                                        ),
                                        foregroundColor: const Color(
                                          0xFF1F2937,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        elevation: 0,
                                      ),
                                      child: const Text(
                                        'สุ่มรางวัลทั้งหมด',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                          ],

                          // ปุ่มโหลดผลล่าสุด (รีเฟรชด้วยมือ)
                          SizedBox(
                            width: double.infinity,
                            height: 42,
                            child: OutlinedButton.icon(
                              onPressed: _busy ? null : _loadLatest,
                              icon: const Icon(Icons.refresh),
                              label: const Text('โหลดผลรางวัลงวดล่าสุด'),
                            ),
                          ),

                          const SizedBox(height: 16),

                          // ปุ่มกลับ
                          SizedBox(
                            width: double.infinity,
                            height: 48,
                            child: ElevatedButton(
                              onPressed: () => Navigator.pop(context),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFEAB308),
                                foregroundColor: const Color(0xFF1F2937),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                elevation: 0,
                              ),
                              child: const Text(
                                'กลับ',
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ================== widgets ย่อย ==================
class _NumberBox extends StatelessWidget {
  final TextEditingController controller;
  final int maxLen;
  final String hint;
  const _NumberBox({
    required this.controller,
    required this.maxLen,
    required this.hint,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: TextField(
        controller: controller,
        readOnly: true, // ปิดการพิมพ์
        showCursor: false,
        enableInteractiveSelection: false, // กันเลือก/คัดลอก/วาง
        textAlign: TextAlign.center,
        keyboardType: TextInputType.number,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(maxLen),
        ],
        decoration: InputDecoration(
          hintText: hint,
          isDense: true,
          filled: true,
          fillColor: const Color(0xFFF1F5FB),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 10,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Color(0xFFE3E8EF)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Color(0xFFE3E8EF)),
          ),
        ),
        style: const TextStyle(fontWeight: FontWeight.w800),
      ),
    );
  }
}
