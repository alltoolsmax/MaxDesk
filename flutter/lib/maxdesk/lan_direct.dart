// MaxDesk: kết nối thẳng bằng IP trong LAN (giống "Direct IP mode" của CrossDesk).
// Dùng tính năng có sẵn của RustDesk (option "direct-server", cổng mặc định 21118):
// máy điều khiển chỉ cần gõ "IP" hoặc "IP:cổng" vào ô kết nối, không cần server.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hbb/common.dart';
import 'package:flutter_hbb/consts.dart';
import 'package:flutter_hbb/models/platform_model.dart';

const String _kInitKey = 'maxdesk-lan-init';
const int _kDefaultPort = 21118;

/// Lần đầu chạy MaxDesk: bật sẵn kết nối IP (người dùng tắt được, và sẽ không bị bật lại).
Future<void> maxDeskInitLanDirect() async {
  try {
    if (bind.mainGetLocalOption(key: _kInitKey) == 'Y') return;
    if (!isOptionFixed(kOptionDirectServer) &&
        bind.mainGetOptionSync(key: kOptionDirectServer).isEmpty) {
      await bind.mainSetOption(key: kOptionDirectServer, value: 'Y');
    }
    await bind.mainSetLocalOption(key: _kInitKey, value: 'Y');
  } catch (e) {
    debugPrint('MaxDesk LAN init: $e');
  }
}

Future<List<String>> _localIPv4() async {
  final out = <String>[];
  try {
    final ifs = await NetworkInterface.list(
        type: InternetAddressType.IPv4, includeLoopback: false);
    for (final i in ifs) {
      for (final a in i.addresses) {
        final ip = a.address;
        if (ip.startsWith('169.254.')) continue;
        out.add(ip);
      }
    }
  } catch (_) {}
  // ưu tiên dải LAN phổ biến
  int rank(String ip) => ip.startsWith('192.168.')
      ? 0
      : ip.startsWith('10.')
          ? 1
          : ip.startsWith('172.')
              ? 2
              : 3;
  out.sort((a, b) => rank(a).compareTo(rank(b)));
  return out;
}

class MaxDeskLanCard extends StatefulWidget {
  const MaxDeskLanCard({Key? key}) : super(key: key);

  @override
  State<MaxDeskLanCard> createState() => _MaxDeskLanCardState();
}

class _MaxDeskLanCardState extends State<MaxDeskLanCard> {
  List<String> _ips = [];

  @override
  void initState() {
    super.initState();
    maxDeskInitLanDirect().then((_) => _refresh());
  }

  Future<void> _refresh() async {
    final ips = await _localIPv4();
    if (mounted) setState(() => _ips = ips);
  }

  bool get _enabled =>
      option2bool(kOptionDirectServer, bind.mainGetOptionSync(key: kOptionDirectServer));

  int get _port {
    final p = int.tryParse(bind.mainGetOptionSync(key: kOptionDirectAccessPort));
    return (p == null || p <= 0) ? _kDefaultPort : p;
  }

  String _addr(String ip) => _port == _kDefaultPort ? ip : '$ip:$_port';

  @override
  Widget build(BuildContext context) {
    final enabled = _enabled;
    final locked = isOptionFixed(kOptionDirectServer);
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 10),
      decoration: BoxDecoration(
        color: const Color(0xFF141C38),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF232B4A)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.lan_outlined, size: 16, color: Color(0xFF22D3EE)),
            const SizedBox(width: 6),
            const Expanded(
              child: Text('Kết nối IP (LAN)',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFE6EBF5))),
            ),
            SizedBox(
              height: 26,
              child: FittedBox(
                child: Switch(
                  value: enabled,
                  activeColor: const Color(0xFF5B8CFF),
                  onChanged: locked
                      ? null
                      : (v) async {
                          await bind.mainSetOption(
                              key: kOptionDirectServer, value: v ? 'Y' : 'N');
                          await _refresh();
                        },
                ),
              ),
            ),
          ]),
          if (!enabled)
            const Text('Bật để máy khác trong cùng mạng kết nối thẳng, không cần server.',
                style: TextStyle(fontSize: 11.5, color: Color(0xFFA3ADC9)))
          else if (_ips.isEmpty)
            const Text('Không tìm thấy địa chỉ IP trong mạng nội bộ.',
                style: TextStyle(fontSize: 11.5, color: Color(0xFFA3ADC9)))
          else ...[
            const Text('Máy khác gõ địa chỉ này vào ô kết nối:',
                style: TextStyle(fontSize: 11.5, color: Color(0xFFA3ADC9))),
            const SizedBox(height: 4),
            for (final ip in _ips.take(3))
              InkWell(
                borderRadius: BorderRadius.circular(6),
                onTap: () {
                  Clipboard.setData(ClipboardData(text: _addr(ip)));
                  showToast(translate('Copied'));
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(children: [
                    Expanded(
                      child: SelectableText(_addr(ip),
                          style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF8B9CFF))),
                    ),
                    const Icon(Icons.copy_rounded, size: 14, color: Color(0xFFA3ADC9)),
                  ]),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
