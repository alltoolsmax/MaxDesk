// MaxDesk: logo có vệt neon chạy quanh viền + popup "Thông tin ứng dụng"
// giống GCloud Hub / Max Video AI.
import 'dart:math' as math;
import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hbb/common.dart' hide Dialog;
import 'package:flutter_hbb/maxdesk/admin_server.dart';
import 'package:flutter_hbb/models/platform_model.dart';
import 'package:url_launcher/url_launcher.dart';

class _Contact {
  final String label;
  final Color color;
  final String? text;
  final IconData? icon;
  final String href;
  const _Contact(this.label, this.color, this.href, {this.text, this.icon});
}

class MaxDeskInfo {
  static const name = 'MaxDesk';
  static const author = 'Mr. Huỳnh';
  static const owner = 'Huỳnh Xuyên Sơn';
  static const year = 2026;
  static const slogan =
      'Điều khiển máy tính từ xa miễn phí — qua Internet, trong mạng LAN và nhiều máy cùng lúc';
  static const contacts = <_Contact>[
    _Contact('Zalo', Color(0xFF0068FF), 'https://zalo.me/0979007367', text: 'Zalo'),
    _Contact('Email', Color(0xFFEA580C), 'mailto:info@mrhuynh.net',
        icon: Icons.mail_rounded),
    _Contact('Website', Color(0xFF10B981), 'https://mrhuynh.net',
        icon: Icons.public_rounded),
    _Contact('Facebook', Color(0xFF1877F2), 'https://facebook.com/mr.huynhxuyenson',
        text: 'f'),
  ];
  static const bank = 'BIDV';
  static const account = '8844588159';
  static const holder = 'HUYNH XUYEN SON';
  static const coffeeTitle = 'Mời Sơn một ly cà phê';
  static const coffeeText =
      'Nếu MaxDesk giúp công việc của bạn nhẹ nhàng hơn một chút, hãy mời mình một ly cà phê nhé! '
      'Mỗi ly cà phê là thêm một chút năng lượng để mình thức khuya làm thêm tính năng mới. '
      'Cảm ơn bạn thật nhiều! 💙';
}

// ================= Logo neon =================
class MaxDeskNeonLogo extends StatefulWidget {
  final double size;
  final VoidCallback? onTap;
  const MaxDeskNeonLogo({Key? key, this.size = 44, this.onTap}) : super(key: key);

  @override
  State<MaxDeskNeonLogo> createState() => _MaxDeskNeonLogoState();
}

class _MaxDeskNeonLogoState extends State<MaxDeskNeonLogo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))
        ..repeat();
  bool _hover = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Tooltip(
        message: 'MaxDesk by Mr. Huỳnh — Thông tin ứng dụng',
        child: GestureDetector(
          onTap: widget.onTap ?? () => showMaxDeskAbout(context),
          child: SizedBox(
            width: s + 8,
            height: s + 8,
            child: AnimatedBuilder(
              animation: _c,
              builder: (_, child) => CustomPaint(
                foregroundPainter: _NeonPainter(_c.value, s * 0.27),
                child: child,
              ),
              child: Center(
                child: Container(
                  width: s,
                  height: s,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(s * 0.27),
                    boxShadow: [
                      BoxShadow(
                          color: const Color(0xFF3B82F6)
                              .withOpacity(_hover ? 0.85 : 0.5),
                          blurRadius: _hover ? 18 : 12),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(s * 0.27),
                    child: loadIcon(s),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NeonPainter extends CustomPainter {
  final double t;
  final double radius;
  _NeonPainter(this.t, this.radius);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(2, 2, size.width - 4, size.height - 4);
    final rr = RRect.fromRectAndRadius(rect, Radius.circular(radius + 2));
    final path = Path()..addRRect(rr);
    // vòng sáng thở nhẹ
    final breathe = 0.2 + 0.4 * (0.5 + 0.5 * math.sin(t * 2 * math.pi));
    canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = const Color(0xFF60A5FA).withOpacity(breathe)
          ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 1.5));
    final metric = path.computeMetrics().first;
    final len = metric.length;
    void comet(double start, double frac, double width, double opacity) {
      final segLen = len * frac;
      final head = (start * len) % len;
      const steps = 12;
      for (var i = 0; i < steps; i++) {
        final a = head - segLen * (i + 1) / steps;
        final b = head - segLen * i / steps;
        final k = 1 - i / steps;
        final paint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = width
          ..color = Color.lerp(const Color(0xFF3B82F6), const Color(0xFF7DD3FC), k)!
              .withOpacity(opacity * k)
          ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 2.5);
        _drawSeg(canvas, metric, a, b, len, paint);
      }
      // đốm trắng ở đầu vệt
      final tan = metric.getTangentForOffset(head);
      if (tan != null) {
        canvas.drawCircle(
            tan.position,
            width * 0.75,
            Paint()
              ..color = Colors.white.withOpacity(opacity)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3));
      }
    }

    comet(t, 0.16, 3.0, 1);
    comet(t + 0.5, 0.07, 2.2, 0.8);
  }

  void _drawSeg(Canvas c, PathMetric m, double a, double b, double len, Paint p) {
    a = a % len;
    b = b % len;
    if (a < 0) a += len;
    if (b < 0) b += len;
    if (a <= b) {
      c.drawPath(m.extractPath(a, b), p);
    } else {
      c.drawPath(m.extractPath(a, len), p);
      c.drawPath(m.extractPath(0, b), p);
    }
  }

  @override
  bool shouldRepaint(covariant _NeonPainter old) => old.t != t;
}

// ================= Popup thông tin =================
const _panel = Color(0xFF101734);
const _text = Color(0xFFE6EBF5);
const _muted = Color(0xFFA3ADC9);
const _blue = Color(0xFF5B8CFF);

Future<void> showMaxDeskAbout(BuildContext context) async {
  String version = '';
  try {
    version = await bind.mainGetVersion();
  } catch (_) {}
  if (!context.mounted) return;
  await showDialog(
    context: context,
    barrierColor: Colors.black.withOpacity(0.55),
    builder: (ctx) => Dialog(
      backgroundColor: _panel,
      insetPadding: const EdgeInsets.all(20),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFF2D3866)),
      ),
      child: Stack(clipBehavior: Clip.none, children: [
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 780),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
          child: LayoutBuilder(builder: (ctx, c) {
            final wide = c.maxWidth > 640;
            final left = _aboutLeft(ctx, version);
            final right = _aboutRight(ctx);
            return wide
                ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(flex: 105, child: left),
                    const SizedBox(width: 24),
                    Expanded(flex: 100, child: right),
                  ])
                : Column(children: [left, const SizedBox(height: 18), right]);
          }),
        ),
      ),
      Positioned(
        right: -12,
        top: -12,
        child: Material(
          color: _panel,
          shape: const CircleBorder(side: BorderSide(color: Color(0xFF2D3866))),
          elevation: 6,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () => Navigator.of(ctx).pop(),
            child: const Padding(
              padding: EdgeInsets.all(7),
              child: Icon(Icons.close_rounded, size: 18, color: _text),
            ),
          ),
        ),
      ),
      ]),
    ),
  );
}

Widget _sec(String title, Widget child) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: const TextStyle(
                color: _text, fontSize: 14, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        child,
      ],
    );

Widget _aboutLeft(BuildContext context, String version) {
  return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Row(children: [
      MaxDeskNeonLogo(size: 58, onTap: () {}),
      const SizedBox(width: 16),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          RichText(
            text: TextSpan(children: [
              const TextSpan(
                  text: '${MaxDeskInfo.name} ',
                  style: TextStyle(
                      color: _text, fontSize: 19, fontWeight: FontWeight.w800)),
              WidgetSpan(
                alignment: PlaceholderAlignment.baseline,
                baseline: TextBaseline.alphabetic,
                child: ShaderMask(
                  shaderCallback: (r) => const LinearGradient(colors: [
                    Color(0xFF5B8CFF),
                    Color(0xFF8B5CF6),
                    Color(0xFFEC4899)
                  ]).createShader(r),
                  child: const Text('by ${MaxDeskInfo.author}',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w700)),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 4),
          Text(version.isEmpty ? '' : 'Phiên bản $version',
              style: const TextStyle(color: _blue, fontSize: 12.5)),
          const SizedBox(height: 6),
          const Text(MaxDeskInfo.slogan,
              style: TextStyle(color: _muted, fontSize: 12.5, height: 1.4)),
        ]),
      ),
    ]),
    const SizedBox(height: 14),
    _sec(
      'Bản quyền',
      Text.rich(
        TextSpan(
          style: const TextStyle(color: _text, fontSize: 12.5, height: 1.55),
          children: [
            const TextSpan(text: '© ${MaxDeskInfo.year} '),
            const TextSpan(
                text: MaxDeskInfo.owner,
                style: TextStyle(fontWeight: FontWeight.w700)),
            const TextSpan(
                text: ' (${MaxDeskInfo.author}). Bảo lưu mọi quyền.\n'
                    'Phần mềm được phát triển và giữ bản quyền bởi ${MaxDeskInfo.owner}. '
                    'Nghiêm cấm sao chép, chỉnh sửa hoặc phân phối lại tên, biểu tượng và giao diện MaxDesk '
                    'khi chưa có sự đồng ý bằng văn bản của tác giả.\n'),
            TextSpan(
                text: 'Phần lõi kết nối dựa trên mã nguồn mở RustDesk (AGPL-3.0).',
                style: TextStyle(color: _muted.withOpacity(0.9), fontSize: 11.5)),
          ],
        ),
      ),
    ),
    const SizedBox(height: 14),
    _sec(
      'Liên hệ',
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [
          Icon(Icons.person_rounded, size: 16, color: _blue),
          SizedBox(width: 8),
          Text('Tác giả', style: TextStyle(color: _muted, fontSize: 13)),
          SizedBox(width: 8),
          Text(MaxDeskInfo.owner,
              style: TextStyle(
                  color: _text, fontSize: 13, fontWeight: FontWeight.w700)),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          for (final c in MaxDeskInfo.contacts)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(right: 10),
                child: _ContactTile(c),
              ),
            ),
        ]),
      ]),
    ),
  ]);
}

class _ContactTile extends StatefulWidget {
  final _Contact c;
  const _ContactTile(this.c);
  @override
  State<_ContactTile> createState() => _ContactTileState();
}

class _ContactTileState extends State<_ContactTile>
    with SingleTickerProviderStateMixin {
  bool _hover = false;
  late final AnimationController _pulse =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2200))
        ..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: () => launchUrl(Uri.parse(c.href)),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          transform: Matrix4.translationValues(0, _hover ? -3 : 0, 0),
          padding: const EdgeInsets.fromLTRB(6, 10, 6, 8),
          decoration: BoxDecoration(
            color: const Color(0xFF141C38),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _hover ? c.color : const Color(0xFF232B4A)),
            boxShadow: _hover
                ? [BoxShadow(color: c.color.withOpacity(0.35), blurRadius: 22, offset: const Offset(0, 8))]
                : const [],
          ),
          child: Column(children: [
            AnimatedBuilder(
              animation: _pulse,
              builder: (_, child) => Transform.scale(
                scale: _hover ? 1.08 : 1.0,
                child: Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: c.color,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                          color: c.color.withOpacity(0.25 + 0.35 * _pulse.value),
                          blurRadius: 6 + 10 * _pulse.value)
                    ],
                  ),
                  child: child,
                ),
              ),
              child: c.icon != null
                  ? Icon(c.icon, color: Colors.white, size: 21)
                  : Text(c.text ?? '',
                      style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontFamily: (c.text ?? '').length == 1 ? 'Arial' : null,
                          fontSize: (c.text ?? '').length == 1 ? 24 : 13)),
            ),
            const SizedBox(height: 7),
            Text(c.label,
                style: const TextStyle(
                    color: _text, fontSize: 12, fontWeight: FontWeight.w600)),
          ]),
        ),
      ),
    );
  }
}

Widget _aboutRight(BuildContext context) {
  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: const LinearGradient(colors: [Color(0x24F59E0B), Color(0x1FEC4899)]),
        border: Border.all(color: const Color(0x59F59E0B)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [
          Text('☕', style: TextStyle(fontSize: 22)),
          SizedBox(width: 8),
          Text(MaxDeskInfo.coffeeTitle,
              style: TextStyle(
                  color: _text, fontSize: 15, fontWeight: FontWeight.w700)),
        ]),
        const SizedBox(height: 8),
        const Text(MaxDeskInfo.coffeeText,
            style: TextStyle(color: _text, fontSize: 13, height: 1.6)),
        const SizedBox(height: 14),
        Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          Column(children: [
            Container(
              width: 140,
              height: 140,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: const [
                  BoxShadow(color: Color(0x40000000), blurRadius: 18, offset: Offset(0, 6))
                ],
              ),
              child: Image.asset('assets/maxdesk/vietqr-bidv.png', fit: BoxFit.contain),
            ),
            const SizedBox(height: 6),
            const Text('Quét bằng app ngân hàng bất kỳ',
                style: TextStyle(color: _muted, fontSize: 11)),
          ]),
          const SizedBox(width: 16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _info('Ngân hàng', MaxDeskInfo.bank),
              const SizedBox(height: 10),
              const Text('Số tài khoản', style: TextStyle(color: _muted, fontSize: 11)),
              Row(children: [
                const Flexible(
                  child: Text(MaxDeskInfo.account,
                      style: TextStyle(
                          color: _text,
                          fontSize: 18,
                          letterSpacing: 0.5,
                          fontWeight: FontWeight.w700)),
                ),
                IconButton(
                  tooltip: 'Sao chép số tài khoản',
                  iconSize: 16,
                  icon: const Icon(Icons.copy_rounded, color: _muted),
                  onPressed: () {
                    Clipboard.setData(const ClipboardData(text: MaxDeskInfo.account));
                    showToast('Đã sao chép số tài khoản');
                  },
                ),
              ]),
              const SizedBox(height: 6),
              _info('Chủ tài khoản', MaxDeskInfo.holder),
            ]),
          ),
        ]),
      ]),
    ),
    const SizedBox(height: 14),
    Row(mainAxisAlignment: MainAxisAlignment.end, children: [
      OutlinedButton.icon(
        icon: const Icon(Icons.refresh_rounded, size: 16),
        label: const Text('Kiểm tra cập nhật'),
        onPressed: () async {
          final u = await MaxDeskAdmin.instance.checkUpdate();
          showToast(u == null
              ? 'Bạn đang dùng bản mới nhất'
              : 'Có bản mới ${u.version} — xem ở trang chủ');
        },
      ),
      const SizedBox(width: 10),
      ElevatedButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Đóng'),
      ),
    ]),
  ]);
}

Widget _info(String label, String value) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: _muted, fontSize: 11)),
        Text(value,
            style: const TextStyle(
                color: _text, fontSize: 14, fontWeight: FontWeight.w700)),
      ],
    );
