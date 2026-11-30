import 'dart:async';
import 'dart:convert' show jsonDecode, utf8;
import 'dart:ffi' show Abi;
import 'dart:io';

import 'package:crypto/crypto.dart' as crypto;
import 'package:flutter/foundation.dart';
import 'package:flutter_hbb/models/platform_model.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

const String kMaxDeskServer = '__MAXDESK_SERVER__'; // set when building
const String kMaxDeskProduct = 'maxdesk';

class MaxUpdateInfo {
  final String version;
  final String url;
  final String sha256;
  final int size;
  final String notes;
  final bool mandatory;
  MaxUpdateInfo(this.version, this.url, this.sha256, this.size, this.notes,
      this.mandatory);
}

class MaxDeskAdmin {
  MaxDeskAdmin._();
  static final MaxDeskAdmin instance = MaxDeskAdmin._();

  /// Bản cập nhật mới (null = không có). Trang chủ hiện thẻ "Cập nhật" khi có giá trị.
  final Rx<MaxUpdateInfo?> update = Rx<MaxUpdateInfo?>(null);

  /// Tiến độ tải: -1 = chưa tải; 0..1 = đang tải.
  final RxDouble progress = (-1.0).obs;
  final RxString status = ''.obs;

  Timer? _pingTimer;
  Timer? _updateTimer;
  String? _machine;
  bool _started = false;

  String get _os => Platform.isMacOS ? 'mac' : (Platform.isWindows ? 'win' : 'linux');
  String get _arch {
    final a = Abi.current();
    return (a == Abi.macosArm64 || a == Abi.windowsArm64 || a == Abi.linuxArm64)
        ? 'arm64'
        : 'x64';
  }

  Future<String> _machineId() async {
    if (_machine != null) return _machine!;
    var raw = '';
    try {
      raw = await bind.mainGetMyId();
    } catch (_) {}
    if (raw.isEmpty) raw = Platform.localHostname;
    final h = crypto.sha256
        .convert(utf8.encode('mrhuynh|$kMaxDeskProduct|$raw'))
        .toString();
    _machine = h.substring(0, 40);
    return _machine!;
  }

  Future<String> _version() async {
    try {
      return await bind.mainGetVersion();
    } catch (_) {
      return '0.0.0';
    }
  }

  /// Gọi 1 lần khi mở cửa sổ chính.
  void start() {
    if (_started || !(Platform.isWindows || Platform.isMacOS)) return;
    _started = true;
    // đợi ID được tạo xong rồi mới báo
    Future.delayed(const Duration(seconds: 8), () {
      ping();
      checkUpdate();
    });
    _pingTimer = Timer.periodic(const Duration(minutes: 30), (_) => ping());
    _updateTimer =
        Timer.periodic(const Duration(hours: 6), (_) => checkUpdate());
  }

  void dispose() {
    _pingTimer?.cancel();
    _updateTimer?.cancel();
  }

  Future<void> ping() async {
    try {
      final q = Uri(queryParameters: {
        'os': _os,
        'v': await _version(),
        'm': await _machineId(),
      }).query;
      await http
          .get(Uri.parse('$kMaxDeskServer/v1/app/ping?$q'))
          .timeout(const Duration(seconds: 8));
    } catch (e) {
      debugPrint('MaxDesk ping: $e');
    }
  }

  static int _cmpVer(String a, String b) {
    List<int> p(String s) => s
        .replaceFirst(RegExp(r'^v'), '')
        .split(RegExp(r'[.\-]'))
        .map((x) => int.tryParse(x) ?? 0)
        .toList();
    final pa = p(a), pb = p(b);
    for (var i = 0; i < (pa.length > pb.length ? pa.length : pb.length); i++) {
      final d = (i < pa.length ? pa[i] : 0) - (i < pb.length ? pb[i] : 0);
      if (d != 0) return d > 0 ? 1 : -1;
    }
    return 0;
  }

  Future<MaxUpdateInfo?> checkUpdate() async {
    try {
      final cur = await _version();
      final q = Uri(queryParameters: {
        'os': _os,
        'arch': _arch,
        'v': cur,
        'iid': await _machineId(),
        't': DateTime.now().millisecondsSinceEpoch.toString(),
      }).query;
      final res = await http
          .get(Uri.parse('$kMaxDeskServer/v1/app/version?$q'))
          .timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return null;
      final m = jsonDecodeSafe(res.body);
      if (m == null || m['ok'] == false) return null;
      final latest = '${m['version'] ?? '0.0.0'}';
      final url = '${m['url'] ?? ''}';
      if (url.isEmpty || !url.startsWith('https://') || _cmpVer(latest, cur) <= 0) {
        update.value = null;
        return null;
      }
      final info = MaxUpdateInfo(
        latest,
        url,
        '${m['sha256'] ?? ''}'.toLowerCase(),
        (m['size'] is num) ? (m['size'] as num).toInt() : 0,
        '${m['notes'] ?? ''}',
        m['mandatory'] == true,
      );
      update.value = info;
      if (info.mandatory && progress.value < 0) {
        unawaited(downloadAndInstall());
      }
      return info;
    } catch (e) {
      debugPrint('MaxDesk update check: $e');
      return null;
    }
  }

  /// Tải bộ cài → kiểm SHA-256 → Windows: cài im lặng rồi thoát; macOS: mở file .dmg để kéo vào Applications.
  Future<void> downloadAndInstall() async {
    final info = update.value;
    if (info == null || progress.value >= 0) return;
    // Bản Windows chạy dạng portable (chưa cài) thì không tự thay được → mở link tải.
    if (Platform.isWindows && !bind.mainIsInstalled()) {
      await launchUrl(Uri.parse(info.url));
      return;
    }
    progress.value = 0;
    status.value = 'Đang tải bản ${info.version}...';
    try {
      final dir = await getTemporaryDirectory();
      var name = Uri.parse(info.url).pathSegments.isNotEmpty
          ? Uri.parse(info.url).pathSegments.last
          : '';
      final ext = Platform.isMacOS ? '.dmg' : '.exe';
      if (!name.toLowerCase().endsWith(ext)) name = 'MaxDesk-update$ext';
      final file = File('${dir.path}${Platform.pathSeparator}$name');
      final client = http.Client();
      final resp = await client.send(http.Request('GET', Uri.parse(info.url)));
      if (resp.statusCode != 200) {
        throw 'máy chủ trả lỗi ${resp.statusCode}';
      }
      final total = resp.contentLength ?? info.size;
      final sink = file.openWrite();
      var got = 0;
      final hashSink = _HashSink();
      final hasher = crypto.sha256.startChunkedConversion(hashSink);
      await for (final c in resp.stream) {
        sink.add(c);
        hasher.add(c);
        got += c.length;
        if (total > 0) progress.value = got / total;
      }
      hasher.close();
      await sink.close();
      client.close();
      if (info.sha256.isNotEmpty && hashSink.value != info.sha256) {
        try {
          await file.delete();
        } catch (_) {}
        throw 'sai mã SHA-256, đã hủy để bảo đảm an toàn';
      }
      progress.value = 1;
      if (Platform.isWindows) {
        status.value = 'Đang cài bản ${info.version}...';
        await Process.start(file.path, ['--silent-install'],
            mode: ProcessStartMode.detached);
        Future.delayed(const Duration(seconds: 1), () => exit(0));
      } else if (Platform.isMacOS) {
        status.value =
            'Kéo MaxDesk vào thư mục Applications để hoàn tất cập nhật.';
        await Process.run('open', [file.path]);
      }
    } catch (e) {
      progress.value = -1;
      status.value = 'Cập nhật lỗi: $e';
    }
  }
}

class _HashSink implements Sink<crypto.Digest> {
  String value = '';
  @override
  void add(crypto.Digest data) => value = data.toString();
  @override
  void close() {}
}

Map<String, dynamic>? jsonDecodeSafe(String s) {
  try {
    final v = jsonDecode(s);
    return v is Map<String, dynamic> ? v : null;
  } catch (_) {
    return null;
  }
}
