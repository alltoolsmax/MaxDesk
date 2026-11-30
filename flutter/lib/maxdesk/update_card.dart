import 'package:flutter/material.dart';
import 'package:flutter_hbb/maxdesk/admin_server.dart';
import 'package:get/get.dart';

/// Thẻ "Có bản mới" trên trang chủ – tông màu Auto Flow.
class MaxDeskUpdateCard extends StatelessWidget {
  const MaxDeskUpdateCard({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final admin = MaxDeskAdmin.instance;
    return Obx(() {
      final info = admin.update.value;
      if (info == null) return const SizedBox.shrink();
      final p = admin.progress.value;
      final st = admin.status.value;
      return Container(
        margin: const EdgeInsets.fromLTRB(12, 10, 12, 4),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFF141C38),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFF5B8CFF)),
          boxShadow: const [
            BoxShadow(color: Color(0x66000000), blurRadius: 18, offset: Offset(0, 6))
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Có bản mới ${info.version}',
                style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFE6EBF5))),
            if (info.notes.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(info.notes,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: Color(0xFFB5BEDF))),
              ),
            const SizedBox(height: 8),
            if (p >= 0 && p < 1)
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: p,
                  minHeight: 6,
                  backgroundColor: const Color(0xFF232B4A),
                  valueColor: const AlwaysStoppedAnimation(Color(0xFF8B5CF6)),
                ),
              )
            else
              SizedBox(
                width: double.infinity,
                height: 34,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(9),
                    gradient: const LinearGradient(
                        colors: [Color(0xFF5B8CFF), Color(0xFF8B5CF6)]),
                  ),
                  child: TextButton(
                    onPressed: p >= 0 ? null : admin.downloadAndInstall,
                    child: const Text('Cập nhật & khởi động lại',
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 12.5)),
                  ),
                ),
              ),
            if (st.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(st,
                    style: const TextStyle(fontSize: 11.5, color: Color(0xFFA3ADC9))),
              ),
          ],
        ),
      );
    });
  }
}
