import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_application_2/model/request/resetRequest.dart';
import 'package:http/http.dart' as http;

import '../config/config.dart'; // ใช้ Configuration.getConfig()
import '../model/response/Lotto_response.dart';
import '../widgets/app_header.dart';
import 'reward_put.dart'; // หน้าออกรางวัล

class MainAdmin extends StatefulWidget {
  final int userIdx;
  const MainAdmin({super.key, required this.userIdx});

  @override
  State<MainAdmin> createState() => _MainAdminState();
}

class _MainAdminState extends State<MainAdmin> {
  final TextEditingController numberCtl = TextEditingController(text: '');
  final TextEditingController qtyCtl = TextEditingController(text: '1');

  int qty = 1; // จำนวนใบที่ต้องการสุ่ม
  bool _submitting = false; // สถานะปุ่มเพิ่มเลขทีละใบ
  bool _randomSubmitting = false; // สถานะปุ่มสุ่มหลายใบ

  Future<List<LottoResponse>>? _future;

  @override
  void initState() {
    super.initState();
    _loadLotto();
  }

  void _loadLotto() {
    setState(() {
      _future = _fetchLotto();
    });
  }

  /// โหลด /lotto และรองรับผลลัพธ์ทั้งสองรูปแบบ:
  /// 1) { message, reward_id, total, lotto: [...] }
  /// 2) [ {...}, {...} ]
  Future<List<LottoResponse>> _fetchLotto() async {
    final cfg = await Configuration.getConfig();
    final base = cfg['apiEndpoint'];
    final url = Uri.parse('$base/lotto');

    final res = await http.get(url);
    if (res.statusCode != 200) {
      throw Exception('โหลด /lotto ไม่สำเร็จ (${res.statusCode})');
    }

    final body = jsonDecode(res.body);

    List<dynamic> raw;
    if (body is Map && body.containsKey('lotto')) {
      raw = body['lotto'] as List;
    } else if (body is List) {
      raw = body;
    } else {
      throw Exception('รูปแบบข้อมูล /lotto ไม่ถูกต้อง');
    }

    return raw.map((e) => LottoResponse.fromJson(e)).toList();
  }

  // ============== POST /lotto (เพิ่มเลขเดี่ยวจาก numberCtl) ==============
  Future<void> _addLotto() async {
    final raw = numberCtl.text.trim();

    if (raw.isEmpty || !RegExp(r'^\d{6}$').hasMatch(raw)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('กรุณากรอกเลขลอตเตอรี่ 6 หลักให้ถูกต้อง')),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final cfg = await Configuration.getConfig();
      final base = cfg['apiEndpoint'];
      final url = Uri.parse('$base/lotto');

      // แบ็กเอนด์ใหม่ต้องการ id (admin) ด้วย
      final body = jsonEncode({
        'id': widget.userIdx,
        'number': raw,
        'price': 80,
        'status': 'ยังไม่ถูกซื้อ',
      });

      final res = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: body,
      );

      if (res.statusCode == 200 || res.statusCode == 201) {
        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('เพิ่มลอตเตอรี่สำเร็จ')));
        numberCtl.clear();
        _loadLotto();
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('เพิ่มไม่สำเร็จ: ${res.body}')));
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('เชื่อมต่อไม่ได้: $e')));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }
  // ========================================================================

  // ---- helpers ----
  String pretty(String six) {
    final s = six.padLeft(6, '0').substring(0, 6);
    return '${s.substring(0, 3)} ${s.substring(3)}';
  }

  String randomSix() => Random().nextInt(1000000).toString().padLeft(6, '0');

  int _parseQty(String s) {
    final n = int.tryParse(s) ?? qty;
    return (n.clamp(1, 99)) as int; // cast ให้เป็น int ชัดเจน
  }

  Future<bool> _postOneLotto(String number) async {
    final cfg = await Configuration.getConfig();
    final base = cfg['apiEndpoint'];
    final url = Uri.parse('$base/lotto');

    final res = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'id': widget.userIdx, // ส่ง id แอดมินตามสเปกใหม่
        'number': number,
        'price': 80,
        'status': 'ยังไม่ถูกซื้อ',
      }),
    );
    return res.statusCode == 200 || res.statusCode == 201;
  }

  // ============== สุ่มเลขหลายใบแล้ว POST ทีละหมายเลข ==============
  Future<void> _randomInsertMany() async {
    final count = _parseQty(qtyCtl.text);
    setState(() {
      qty = count;
      _randomSubmitting = true;
    });

    try {
      // สุ่มเลขไม่ซ้ำตามจำนวน
      final setNums = <String>{};
      while (setNums.length < count) {
        setNums.add(randomSix());
      }

      int ok = 0, fail = 0;
      for (final num in setNums) {
        final success = await _postOneLotto(num);
        if (success) {
          ok++;
        } else {
          fail++;
        }
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('สุ่มเพิ่มสำเร็จ: $ok ใบ / ไม่สำเร็จ: $fail ใบ'),
        ),
      );
      _loadLotto();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('ผิดพลาด: $e')));
    } finally {
      if (mounted) setState(() => _randomSubmitting = false);
    }
  }
  // ========================================================================

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;

    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            // BG ไล่สี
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
              ),
            ),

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
                    // Header
                    AppHeader(userId: widget.userIdx),

                    const SizedBox(height: 16),
                    const Center(
                      child: Text(
                        'ยินดีต้อนรับ Admin',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // การ์ดหลัก
                    Center(
                      child: MediaQuery(
                        data: MediaQuery.of(
                          context,
                        ).copyWith(textScaler: const TextScaler.linear(1.0)),
                        child: Container(
                          width: w.clamp(0, 420),
                          padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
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
                              const Text(
                                'ลอตเตอรี่',
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF111111),
                                ),
                              ),
                              const SizedBox(height: 16),

                              // กรอกเลข + ปุ่มเพิ่ม (จัดให้ตรง)
                              Row(
                                crossAxisAlignment:
                                    CrossAxisAlignment.end, // สำคัญ
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'เพิ่มหมายเลขลอตเตอรี่',
                                          style: TextStyle(
                                            color: Color(0xFF666666),
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        TextField(
                                          controller: numberCtl,
                                          keyboardType: TextInputType.number,
                                          maxLength: 6,
                                          decoration: InputDecoration(
                                            counterText: '',
                                            isDense: true,
                                            filled: true,
                                            fillColor: const Color(0xFFF3F6FA),
                                            hintText: 'กรอกเลข 6 หลัก',
                                            contentPadding:
                                                const EdgeInsets.symmetric(
                                                  horizontal: 14,
                                                  vertical: 12,
                                                ),
                                            border: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              borderSide: const BorderSide(
                                                color: Color(0xFFE3E8EF),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  // ปุ่มเพิ่มสูง 48 ให้เสมอ TextField
                                  SizedBox(
                                    height: 48,
                                    child: FilledButton.icon(
                                      onPressed: _submitting ? null : _addLotto,
                                      style: FilledButton.styleFrom(
                                        minimumSize: const Size(0, 48),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        backgroundColor: const Color(
                                          0xFF8FB5E4,
                                        ),
                                        foregroundColor: Colors.white,
                                        elevation: 0,
                                      ),
                                      icon: _submitting
                                          ? const SizedBox(
                                              width: 16,
                                              height: 16,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                              ),
                                            )
                                          : const Icon(
                                              Icons.add_rounded,
                                              size: 20,
                                            ),
                                      label: Text(
                                        _submitting ? 'กำลังเพิ่ม…' : 'เพิ่ม',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 14),

                              // ตัวนับ + ช่องพิมพ์จำนวน + ปุ่ม +/-
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Container(
                                    height: 48,
                                    width: 48,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFE6F2FF),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: const Icon(
                                      Icons.casino_rounded,
                                      color: Color(0xFF1769AA),
                                      size: 28,
                                    ),
                                  ),
                                  const SizedBox(width: 16),

                                  // ช่องพิมพ์จำนวน
                                  SizedBox(
                                    width: 120,
                                    child: TextField(
                                      controller: qtyCtl,
                                      keyboardType: TextInputType.number,
                                      textAlign: TextAlign.center,
                                      onChanged: (s) {
                                        final v = _parseQty(s);
                                        if (v != qty) setState(() => qty = v);
                                      },
                                      decoration: InputDecoration(
                                        isDense: true,
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                              horizontal: 12,
                                              vertical: 10,
                                            ),
                                        hintText: 'จำนวน',
                                        filled: true,
                                        fillColor: const Color(0xFFF3F6FA),
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                          borderSide: const BorderSide(
                                            color: Color(0xFFE3E8EF),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),

                                  Column(
                                    children: [
                                      _RoundIconButton(
                                        icon: Icons.add_rounded,
                                        onTap: () {
                                          final v =
                                              ((qty + 1).clamp(1, 999)) as int;
                                          setState(() {
                                            qty = v;
                                            qtyCtl.text = '$v';
                                          });
                                        },
                                      ),
                                      const SizedBox(height: 10),
                                      _RoundIconButton(
                                        icon: Icons.remove_rounded,
                                        onTap: () {
                                          final v =
                                              ((qty - 1).clamp(1, 999)) as int;
                                          setState(() {
                                            qty = v;
                                            qtyCtl.text = '$v';
                                          });
                                        },
                                      ),
                                    ],
                                  ),
                                ],
                              ),

                              const SizedBox(height: 12),

                              // ปุ่มสุ่มเลขตาม qty
                              SizedBox(
                                height: 40,
                                child: FilledButton(
                                  onPressed: _randomSubmitting
                                      ? null
                                      : _randomInsertMany,
                                  style: FilledButton.styleFrom(
                                    backgroundColor: const Color(0xFF8FB5E4),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  child: _randomSubmitting
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Text(
                                          'สุ่มเลข',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                ),
                              ),

                              const SizedBox(height: 16),

                              // กริดจาก API /lotto (แสดงทั้งหมด)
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
                                    return Column(
                                      children: [
                                        Text(
                                          'โหลดข้อมูลไม่สำเร็จ: ${snap.error}',
                                          style: const TextStyle(
                                            color: Colors.red,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        OutlinedButton.icon(
                                          onPressed: _loadLotto,
                                          icon: const Icon(Icons.refresh),
                                          label: const Text('ลองใหม่'),
                                        ),
                                      ],
                                    );
                                  }

                                  final list =
                                      snap.data ?? const <LottoResponse>[];
                                  if (list.isEmpty) {
                                    return const Padding(
                                      padding: EdgeInsets.symmetric(
                                        vertical: 16,
                                      ),
                                      child: Text(
                                        'ไม่พบรายการ',
                                        style: TextStyle(color: Colors.black54),
                                      ),
                                    );
                                  }

                                  final screenW = MediaQuery.of(
                                    context,
                                  ).size.width;
                                  final crossAxisCount = screenW >= 900
                                      ? 4
                                      : (screenW >= 640 ? 3 : 2);

                                  return GridView.builder(
                                    shrinkWrap: true,
                                    physics:
                                        const NeverScrollableScrollPhysics(),
                                    gridDelegate:
                                        SliverGridDelegateWithFixedCrossAxisCount(
                                          crossAxisCount: crossAxisCount,
                                          mainAxisSpacing: 10,
                                          crossAxisSpacing: 10,
                                          childAspectRatio: 3.0,
                                        ),
                                    itemCount: list.length,
                                    itemBuilder: (_, i) {
                                      final it = list[i];
                                      return _NumberTile(
                                        index: i + 1,
                                        number: pretty(it.number),
                                      );
                                    },
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 18),

                    // ปุ่มใหญ่ล่าง
                    Center(
                      child: Column(
                        children: [
                          _BigActionButton(
                            label: 'ออกรางวัล',
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      RewardPutPace(userIdx: widget.userIdx),
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 12),
                          _BigActionButton(
                            label: 'รีเซ็ต',
                            onPressed: _confirmReset, // ยืนยันก่อนรีเซ็ต
                            alt: true,
                          ),
                        ],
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
    );
  }

  Future<void> _resetReward() async {
    final cfg = await Configuration.getConfig();
    final base = cfg['apiEndpoint'] as String;
    final url = Uri.parse('$base/reward/reset');

    // ส่ง id ผ่านโมเดล ResetRequest
    final payload = ResetRequest(id: widget.userIdx).toJson();

    try {
      final res = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      );

      if (!mounted) return;

      if (res.statusCode == 200) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('✅ รีเซ็ตงวดใหม่สำเร็จ')));
        // เคลียร์ช่องกรอก + รีโหลดรายการ
        numberCtl.clear();
        qtyCtl.text = '1';
        qty = 1;
        _loadLotto();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('รีเซ็ตไม่สำเร็จ (${res.statusCode}): ${res.body}'),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('เชื่อมต่อไม่ได้: $e')));
    }
  }

  Future<void> _confirmReset() async {
    final ok = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (_) => AlertDialog(
        title: const Text('ยืนยันรีเซ็ตงวดใหม่'),
        content: const Text(
          'การรีเซ็ตจะลบ orders และ lotto ทั้งหมด และสร้างงวดใหม่ คุณแน่ใจหรือไม่?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('ยกเลิก'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('รีเซ็ต'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await _resetReward();
    }
  }
}

// ========= Widgets ย่อย =========

class _RoundIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _RoundIconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFFFC107),
      shape: const CircleBorder(),
      elevation: 3,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10.0),
          child: Icon(icon, color: Colors.black87, size: 22),
        ),
      ),
    );
  }
}

class _NumberTile extends StatelessWidget {
  final int index;
  final String number;
  const _NumberTile({required this.index, required this.number});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 56),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1F000000),
            blurRadius: 8,
            offset: Offset(0, 4),
          ),
        ],
        border: Border.all(color: const Color(0xFFE3E8EF), width: 1.0),
      ),
      child: Row(
        children: [
          Flexible(
            flex: 0,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 90),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'ชุดที่ $index',
                    maxLines: 1,
                    softWrap: false,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1D4ED8),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  number,
                  maxLines: 1,
                  softWrap: false,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF111827),
                    letterSpacing: 1.3,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BigActionButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  final bool alt;
  const _BigActionButton({
    required this.label,
    required this.onPressed,
    this.alt = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 420),
      decoration: const BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 12,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: SizedBox(
        width: double.infinity,
        height: 48,
        child: ElevatedButton(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: alt
                ? const Color(0xFFEAB308)
                : const Color(0xFFF59E0B),
            foregroundColor: const Color(0xFF1F2937),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            elevation: 0,
          ),
          child: Text(
            label,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
        ),
      ),
    );
  }
}
