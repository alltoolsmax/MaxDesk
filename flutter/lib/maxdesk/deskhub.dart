// MaxDesk DeskHub – quản lý nhiều máy cùng lúc (ý tưởng từ DeskHub của CrossDesk):
// nhóm máy, trạng thái online, chọn nhiều máy để mở điều khiển / truyền file hàng loạt.
// Bản 1 chưa có xem trực tiếp màn hình nhiều máy trong một lưới.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_hbb/common.dart';
import 'package:flutter_hbb/common/formatter/id_formatter.dart';
import 'package:flutter_hbb/models/peer_model.dart';
import 'package:flutter_hbb/models/platform_model.dart';

const String _kHubKey = 'maxdesk-deskhub';
const String _kAll = '__all__';
const String _kOnlineEvent = 'callback_query_onlines';
const String _kHandlerName = 'maxdesk-deskhub';

const _bg = Color(0xFF0B1020);
const _panel = Color(0xFF0F1530);
const _card = Color(0xFF141C38);
const _line = Color(0xFF232B4A);
const _text = Color(0xFFE6EBF5);
const _muted = Color(0xFFA3ADC9);
const _blue = Color(0xFF5B8CFF);
const _purple = Color(0xFF8B5CF6);
const _green = Color(0xFF22C55E);

class _HubGroup {
  String name;
  List<String> ids;
  _HubGroup(this.name, this.ids);
  Map<String, dynamic> toJson() => {'name': name, 'ids': ids};
  static _HubGroup fromJson(Map<String, dynamic> m) => _HubGroup(
      '${m['name'] ?? 'Nhóm'}',
      ((m['ids'] as List?) ?? []).map((e) => '$e').toList());
}

/// Nút mở DeskHub trên trang chủ.
class MaxDeskHubButton extends StatelessWidget {
  const MaxDeskHubButton({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 6, 12, 4),
      height: 38,
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        gradient: const LinearGradient(colors: [_blue, _purple, Color(0xFFEC4899)]),
        boxShadow: const [BoxShadow(color: Color(0x665B6CFF), blurRadius: 14)],
      ),
      child: TextButton.icon(
        icon: const Icon(Icons.grid_view_rounded, color: Colors.white, size: 18),
        label: const Text('DeskHub',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
        onPressed: () => Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => const DeskHubPage())),
      ),
    );
  }
}

class DeskHubPage extends StatefulWidget {
  const DeskHubPage({Key? key}) : super(key: key);

  @override
  State<DeskHubPage> createState() => _DeskHubPageState();
}

class _DeskHubPageState extends State<DeskHubPage> {
  List<_HubGroup> _groups = [];
  String _current = _kAll;
  final Set<String> _selected = {};
  final Map<String, bool> _online = {};
  String _search = '';
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _load();
    platformFFI.registerEventHandler(_kOnlineEvent, _kHandlerName, (evt) async {
      final on = '${evt['onlines'] ?? ''}'.split(',').where((e) => e.isNotEmpty);
      final off = '${evt['offlines'] ?? ''}'.split(',').where((e) => e.isNotEmpty);
      if (!mounted) return;
      setState(() {
        for (final id in on) {
          _online[id] = true;
        }
        for (final id in off) {
          _online[id] = false;
        }
      });
    });
    _query();
    _timer = Timer.periodic(const Duration(seconds: 15), (_) => _query());
  }

  @override
  void dispose() {
    _timer?.cancel();
    platformFFI.unregisterEventHandler(_kOnlineEvent, _kHandlerName);
    super.dispose();
  }

  // ---------- dữ liệu ----------
  void _load() {
    try {
      final raw = bind.mainGetLocalOption(key: _kHubKey);
      if (raw.isNotEmpty) {
        final m = jsonDecode(raw) as Map<String, dynamic>;
        _groups = ((m['groups'] as List?) ?? [])
            .map((e) => _HubGroup.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {
      _groups = [];
    }
  }

  Future<void> _save() async {
    await bind.mainSetLocalOption(
        key: _kHubKey,
        value: jsonEncode({'groups': _groups.map((g) => g.toJson()).toList()}));
  }

  /// Máy đã biết: gần đây + yêu thích (để lấy tên, hệ điều hành).
  Map<String, Peer> get _known {
    final out = <String, Peer>{};
    for (final p in gFFI.recentPeersModel.peers) {
      out[p.id] = p;
    }
    for (final p in gFFI.favoritePeersModel.peers) {
      out.putIfAbsent(p.id, () => p);
    }
    return out;
  }

  List<String> get _ids {
    List<String> ids;
    if (_current == _kAll) {
      final s = <String>{..._known.keys};
      for (final g in _groups) {
        s.addAll(g.ids);
      }
      ids = s.toList();
    } else {
      ids = _groups
              .firstWhere((g) => g.name == _current,
                  orElse: () => _HubGroup('', []))
              .ids
              .toList();
    }
    if (_search.isNotEmpty) {
      final q = _search.toLowerCase();
      final k = _known;
      ids = ids.where((id) {
        final p = k[id];
        return id.toLowerCase().contains(q) ||
            (p != null &&
                ('${p.alias} ${p.hostname} ${p.username}').toLowerCase().contains(q));
      }).toList();
    }
    return ids;
  }

  void _query() {
    final ids = _ids;
    if (ids.isEmpty) return;
    bind.queryOnlines(ids: ids.where((e) => !e.contains('.') && !e.contains(':')).toList());
  }

  // ---------- thao tác ----------
  Future<void> _openMany({required bool file}) async {
    final ids = _selected.toList();
    for (final id in ids) {
      await connect(context, id, isFileTransfer: file);
      await Future.delayed(const Duration(milliseconds: 400));
    }
  }

  Future<String?> _ask(String title, String hint, {String init = ''}) async {
    final c = TextEditingController(text: init);
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _panel,
        title: Text(title, style: const TextStyle(color: _text, fontSize: 16)),
        content: TextField(
          controller: c,
          autofocus: true,
          decoration: InputDecoration(hintText: hint),
          onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Hủy')),
          ElevatedButton(
              onPressed: () => Navigator.pop(ctx, c.text.trim()),
              child: const Text('Đồng ý')),
        ],
      ),
    );
  }

  Future<void> _addGroup() async {
    final name = await _ask('Tạo nhóm mới', 'Ví dụ: Văn phòng, Nhà, Khách hàng A');
    if (name == null || name.isEmpty || name == _kAll) return;
    if (_groups.any((g) => g.name == name)) return;
    setState(() {
      _groups.add(_HubGroup(name, []));
      _current = name;
    });
    await _save();
  }

  Future<void> _renameOrDelete(_HubGroup g) async {
    final v = await _ask('Đổi tên nhóm (để trống = xóa nhóm)', 'Tên nhóm', init: g.name);
    if (v == null) return;
    setState(() {
      if (v.isEmpty) {
        _groups.remove(g);
        _current = _kAll;
      } else {
        g.name = v;
        _current = v;
      }
    });
    await _save();
  }

  Future<void> _addMachine() async {
    final id = await _ask('Thêm máy', 'ID MaxDesk hoặc IP trong LAN (vd 192.168.1.20)');
    if (id == null || id.isEmpty) return;
    final clean = id.replaceAll(' ', '');
    if (_current == _kAll) {
      if (_groups.isEmpty) _groups.add(_HubGroup('Máy của tôi', []));
      final g = _groups.first;
      if (!g.ids.contains(clean)) g.ids.add(clean);
    } else {
      final g = _groups.firstWhere((x) => x.name == _current);
      if (!g.ids.contains(clean)) g.ids.add(clean);
    }
    setState(() {});
    await _save();
    _query();
  }

  Future<void> _moveSelectedTo() async {
    if (_groups.isEmpty || _selected.isEmpty) return;
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        backgroundColor: _panel,
        title: const Text('Thêm máy đã chọn vào nhóm', style: TextStyle(color: _text, fontSize: 16)),
        children: [
          for (final g in _groups)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, g.name),
              child: Text(g.name, style: const TextStyle(color: _text)),
            ),
        ],
      ),
    );
    if (name == null) return;
    final g = _groups.firstWhere((x) => x.name == name);
    for (final id in _selected) {
      if (!g.ids.contains(id)) g.ids.add(id);
    }
    setState(() {});
    await _save();
  }

  Future<void> _removeSelectedFromGroup() async {
    if (_current == _kAll) return;
    final g = _groups.firstWhere((x) => x.name == _current);
    g.ids.removeWhere(_selected.contains);
    setState(() => _selected.clear());
    await _save();
  }

  // ---------- giao diện ----------
  @override
  Widget build(BuildContext context) {
    final ids = _ids;
    final known = _known;
    return Scaffold(
      backgroundColor: _bg,
      body: Row(children: [
        _sidebar(),
        const VerticalDivider(width: 1, color: _line),
        Expanded(
          child: Column(children: [
            _toolbar(ids),
            const Divider(height: 1, color: _line),
            Expanded(
              child: ids.isEmpty
                  ? _empty()
                  : GridView.builder(
                      padding: const EdgeInsets.all(16),
                      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                        maxCrossAxisExtent: 250,
                        mainAxisExtent: 170,
                        crossAxisSpacing: 14,
                        mainAxisSpacing: 14,
                      ),
                      itemCount: ids.length,
                      itemBuilder: (_, i) => _tile(ids[i], known[ids[i]]),
                    ),
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _sidebar() {
    Widget item(String key, String label, int count, {_HubGroup? g}) {
      final active = _current == key;
      return InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => setState(() {
          _current = key;
          _selected.clear();
          _query();
        }),
        onLongPress: g == null ? null : () => _renameOrDelete(g),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 2),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: active ? const Color(0xFF1B2447) : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: active ? _blue : Colors.transparent),
          ),
          child: Row(children: [
            Icon(g == null ? Icons.devices_rounded : Icons.folder_rounded,
                size: 16, color: active ? _blue : _muted),
            const SizedBox(width: 8),
            Expanded(
                child: Text(label,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: active ? _text : _muted, fontSize: 13))),
            Text('$count', style: const TextStyle(color: _muted, fontSize: 12)),
            if (g != null)
              InkWell(
                onTap: () => _renameOrDelete(g),
                child: const Padding(
                  padding: EdgeInsets.only(left: 6),
                  child: Icon(Icons.edit_rounded, size: 14, color: _muted),
                ),
              ),
          ]),
        ),
      );
    }

    final allCount = {..._known.keys, for (final g in _groups) ...g.ids}.length;
    return Container(
      width: 220,
      color: _panel,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          IconButton(
            tooltip: 'Quay lại',
            icon: const Icon(Icons.arrow_back_rounded, color: _text),
            onPressed: () => Navigator.of(context).pop(),
          ),
          ShaderMask(
            shaderCallback: (r) =>
                const LinearGradient(colors: [_blue, _purple, Color(0xFFEC4899)])
                    .createShader(r),
            child: const Text('DeskHub',
                style: TextStyle(
                    fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white)),
          ),
        ]),
        const SizedBox(height: 12),
        item(_kAll, 'Tất cả máy', allCount),
        const Padding(
          padding: EdgeInsets.fromLTRB(4, 14, 4, 6),
          child: Text('NHÓM', style: TextStyle(color: _muted, fontSize: 11, letterSpacing: 1)),
        ),
        Expanded(
          child: ListView(children: [
            for (final g in _groups) item(g.name, g.name, g.ids.length, g: g),
          ]),
        ),
        OutlinedButton.icon(
          onPressed: _addGroup,
          icon: const Icon(Icons.add_rounded, size: 16),
          label: const Text('Tạo nhóm'),
        ),
      ]),
    );
  }

  Widget _toolbar(List<String> ids) {
    final n = _selected.length;
    return Container(
      color: _panel,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(children: [
        SizedBox(
          width: 240,
          child: TextField(
            decoration: const InputDecoration(
              hintText: 'Tìm theo tên, ID...',
              prefixIcon: Icon(Icons.search_rounded, size: 18),
              contentPadding: EdgeInsets.symmetric(vertical: 8, horizontal: 10),
            ),
            onChanged: (v) => setState(() => _search = v.trim()),
          ),
        ),
        const SizedBox(width: 10),
        TextButton(
          onPressed: ids.isEmpty
              ? null
              : () => setState(() {
                    if (_selected.length == ids.length) {
                      _selected.clear();
                    } else {
                      _selected
                        ..clear()
                        ..addAll(ids);
                    }
                  }),
          child: Text(_selected.length == ids.length && ids.isNotEmpty ? 'Bỏ chọn' : 'Chọn tất cả'),
        ),
        const Spacer(),
        if (n > 0) ...[
          Text('Đã chọn $n', style: const TextStyle(color: _muted, fontSize: 12.5)),
          const SizedBox(width: 10),
          ElevatedButton.icon(
            onPressed: () => _openMany(file: false),
            icon: const Icon(Icons.desktop_windows_rounded, size: 16),
            label: const Text('Điều khiển tất cả'),
          ),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            onPressed: () => _openMany(file: true),
            icon: const Icon(Icons.drive_file_move_rounded, size: 16),
            label: const Text('Gửi file'),
          ),
          const SizedBox(width: 8),
          if (_groups.isNotEmpty)
            OutlinedButton(onPressed: _moveSelectedTo, child: const Text('Vào nhóm...')),
          if (_current != _kAll) ...[
            const SizedBox(width: 8),
            OutlinedButton(
                onPressed: _removeSelectedFromGroup, child: const Text('Bỏ khỏi nhóm')),
          ],
          const SizedBox(width: 8),
        ],
        OutlinedButton.icon(
          onPressed: _addMachine,
          icon: const Icon(Icons.add_rounded, size: 16),
          label: const Text('Thêm máy'),
        ),
      ]),
    );
  }

  Widget _empty() => const Center(
        child: Text(
          'Chưa có máy nào.\nKết nối một máy ở trang chủ, hoặc bấm "Thêm máy".',
          textAlign: TextAlign.center,
          style: TextStyle(color: _muted, height: 1.5),
        ),
      );

  Widget _tile(String id, Peer? p) {
    final selected = _selected.contains(id);
    final isIp = id.contains('.') || id.contains(':');
    final online = _online[id] ?? p?.online ?? false;
    final name = (p == null)
        ? id
        : (p.alias.isNotEmpty ? p.alias : (p.hostname.isNotEmpty ? p.hostname : id));
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => setState(() => selected ? _selected.remove(id) : _selected.add(id)),
      onDoubleTap: () => connect(context, id),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: selected ? _blue : _line, width: selected ? 1.6 : 1),
          boxShadow: selected
              ? const [BoxShadow(color: Color(0x555B8CFF), blurRadius: 16)]
              : const [BoxShadow(color: Color(0x40000000), blurRadius: 10, offset: Offset(0, 4))],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: const Color(0xFF1B2447),
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: (p != null && p.platform.isNotEmpty)
                  ? getPlatformImage(p.platform, size: 22)
                  : Icon(isIp ? Icons.lan_rounded : Icons.computer_rounded,
                      size: 20, color: _muted),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: _text, fontWeight: FontWeight.w700, fontSize: 14)),
                Text(isIp ? id : formatID(id),
                    style: const TextStyle(color: _muted, fontSize: 12)),
              ]),
            ),
            Icon(selected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                size: 18, color: selected ? _blue : _line),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Icon(Icons.circle, size: 8, color: isIp ? _muted : (online ? _green : const Color(0xFF64748B))),
            const SizedBox(width: 6),
            Text(isIp ? 'Mạng LAN' : (online ? 'Đang online' : 'Offline'),
                style: TextStyle(
                    fontSize: 12,
                    color: isIp ? _muted : (online ? const Color(0xFF6EE7A0) : _muted))),
          ]),
          const Spacer(),
          Row(children: [
            Expanded(
              child: SizedBox(
                height: 32,
                child: ElevatedButton(
                  onPressed: () => connect(context, id),
                  style: ElevatedButton.styleFrom(padding: EdgeInsets.zero),
                  child: const Text('Điều khiển', style: TextStyle(fontSize: 12.5)),
                ),
              ),
            ),
            const SizedBox(width: 6),
            Tooltip(
              message: 'Gửi / nhận file',
              child: SizedBox(
                height: 32,
                width: 36,
                child: OutlinedButton(
                  onPressed: () => connect(context, id, isFileTransfer: true),
                  style: OutlinedButton.styleFrom(padding: EdgeInsets.zero),
                  child: const Icon(Icons.folder_open_rounded, size: 16),
                ),
              ),
            ),
            const SizedBox(width: 6),
            Tooltip(
              message: 'Xem camera (gọi thoại trong khung chat)',
              child: SizedBox(
                height: 32,
                width: 36,
                child: OutlinedButton(
                  onPressed: () => connect(context, id, isViewCamera: true),
                  style: OutlinedButton.styleFrom(padding: EdgeInsets.zero),
                  child: const Icon(Icons.videocam_rounded, size: 16),
                ),
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}
