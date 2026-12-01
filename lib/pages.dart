import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import 'api.dart';
import 'location_gate.dart';
import 'sweet_alert.dart';

const _navy = Color(0xFF1A237E);

/// نافذة تغيير عنوان السيرفر (بتتحفظ في الموبايل)
Future<void> showServerDialog(BuildContext context) async {
  final c = TextEditingController(text: Api.baseUrl);
  final saved = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('عنوان السيرفر'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: c,
            textDirection: TextDirection.ltr,
            keyboardType: TextInputType.url,
            decoration: const InputDecoration(
                border: OutlineInputBorder(),
                hintText: 'http://192.168.1.7:3000'),
          ),
          const SizedBox(height: 8),
          const Text('اكتب الـ IP بتاع السيرفر (البورت 3000 بيتضاف لوحده)',
              style: TextStyle(fontSize: 12, color: Colors.black54)),
        ],
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء')),
        FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حفظ')),
      ],
    ),
  );
  if (saved == true) await Api.setBaseUrl(c.text);
}

// ======================= تسجيل الدخول =======================
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _user = TextEditingController();
  final _pass = TextEditingController();
  bool _busy = false;
  String? _error;

  Future<void> _login() async {
    if (_user.text.trim().isEmpty || _pass.text.isEmpty) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    // الموقع بيتبعت عشان أول ربط للجهاز لازم يتم جوه الجامعة
    Position? pos;
    try {
      pos = await getFreshFix();
    } catch (_) {}
    final r = await Api.login(_user.text, _pass.text, pos);
    if (!mounted) return;
    if (r.ok) {
      Navigator.of(context)
          .pushReplacement(MaterialPageRoute(builder: (_) => const HomePage()));
      return;
    }
    setState(() {
      _busy = false;
      _error = switch (r.error) {
        'bad_credentials' => 'اسم المستخدم أو كلمة المرور غلط',
        'device_mismatch' =>
          'الحساب ده مربوط بموبايل تاني. كلّم الإدارة لفك الربط.',
        'gps_required' =>
          'مش قادر أحدد موقعك. أول تسجيل دخول لازم يتم جوه الجامعة والـ GPS شغال.',
        'outside_campus' =>
          'أول تسجيل دخول (ربط الموبايل) لازم يتم وإنت جوه الجامعة. إنت بعيد ${r.data['distance_m']} م.',
        'mock_location' =>
          'تم اكتشاف موقع وهمي. أوقف أي تطبيق بيغيّر الموقع وحاول تاني.',
        'poor_accuracy' =>
          'إشارة الـ GPS ضعيفة. اخرج لمكان مفتوح وحاول تاني.',
        'device_already_bound' =>
          'الموبايل ده مربوط بحساب دكتور تاني. كل موبايل لدكتور واحد بس.',
        'network' =>
          'مفيش اتصال بالسيرفر. اتأكد من الإنترنت، أو غيّر عنوان السيرفر من ⚙️',
        _ => 'حصل خطأ (${r.status})',
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [

        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Column(
              children: [
                Image.asset('assets/university_logo.png',
                    width: 120, height: 120, filterQuality: FilterQuality.high),
                const SizedBox(height: 14),
                const Text('جامعة الصالحية الجديدة',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: _navy)),
                const SizedBox(height: 6),
                const Text('Sign in', style: TextStyle(color: Colors.black54)),
                const SizedBox(height: 24),
                TextField(
                  controller: _user,
                  textDirection: TextDirection.ltr,
                  decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      labelText: 'اسم المستخدم',
                      prefixIcon: Icon(Icons.person)),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _pass,
                  obscureText: true,
                  textDirection: TextDirection.ltr,
                  onSubmitted: (_) => _login(),
                  decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      labelText: 'كلمة المرور',
                      prefixIcon: Icon(Icons.lock)),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.red)),
                ],
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton(
                    onPressed: _busy ? null : _login,
                    child: _busy
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : const Text('Sign in'),
                  ),
                ),
              ],
            ),
          ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(bottom: 14, top: 6),
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: Text('Copyright © : FCI_SGU Development Team',
                    style: TextStyle(
                        color: Colors.black45,
                        fontSize: 13,
                        letterSpacing: 0.5)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ======================= الرئيسية: Check In / Check Out =======================
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  StreamSubscription<List<ConnectivityResult>>? _connSub;
  Timer? _timer;

  bool _inRange = false; // جوه نطاق الجامعة (السيرفر هو اللي بيحسبها من الـ GPS)
  bool _serverOk = true;
  bool _refreshing = false;
  String? _gpsIssue; // service_off | no_permission | unavailable | mock_location | poor_accuracy
  int? _distance; // متر من أقرب نقطة في الجامعة
  bool _busy = false;
  String? _checkIn; // ISO (UTC)
  String? _checkOut;
  int _daysMonth = 0;
  int _daysTotal = 0;
  String? _day;

  String get _todayKey => DateTime.now().toIso8601String().substring(0, 10);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _connSub = Connectivity().onConnectivityChanged.listen((_) => _refresh());
    _timer = Timer.periodic(const Duration(seconds: 20), (_) => _refresh());
    _refresh();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _connSub?.cancel();
    _timer?.cancel();
    super.dispose();
  }

  String _fmt(String? iso) {
    if (iso == null) return '--:--';
    final t = DateTime.parse(iso).toLocal();
    return '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
  }

  /// يحدّث حالة النهارده من السيرفر + يفحص موقع الدكتور بالـ GPS
  Future<void> _refresh() async {
    if (_busy || _refreshing) return;
    _refreshing = true;
    try {
      if (_day != _todayKey) {
        _day = _todayKey;
        _checkIn = null;
        _checkOut = null;
      }
      final t = await Api.today();
      if (!mounted) return;
      if (t.status == 0) {
        setState(() {
          _serverOk = false;
          _inRange = false;
        });
        return;
      }
      if (t.status == 401 || t.error == 'device_mismatch') {
        await _logout();
        return;
      }
      setState(() {
        _serverOk = true;
        if (t.ok) {
          _checkIn = t.data['check_in'] as String?;
          _checkOut = t.data['check_out'] as String?;
          _daysMonth = (t.data['days_month'] as num?)?.toInt() ?? _daysMonth;
          _daysTotal = (t.data['days_total'] as num?)?.toInt() ?? _daysTotal;
        }
      });
      await _checkLocation();
    } finally {
      _refreshing = false;
    }
  }

  /// بيجيب إحداثيات الموبايل ويسأل السيرفر: جوه نطاق الجامعة ولا لأ؟
  Future<void> _checkLocation() async {
    try {
      final pos = await getFreshFix();
      final r = await Api.locationCheck(pos);
      if (!mounted) return;
      if (r.status == 401 || r.error == 'device_mismatch') {
        await _logout();
        return;
      }
      if (r.status == 0) {
        setState(() {
          _serverOk = false;
          _inRange = false;
        });
        return;
      }
      final err = r.data['error'] as String?;
      setState(() {
        _inRange = r.data['inside'] == true;
        _distance = (r.data['distance_m'] as num?)?.toInt();
        _gpsIssue = (err == null || err == 'outside_campus') ? null : err;
      });
    } on GpsException catch (e) {
      if (!mounted) return;
      setState(() {
        _inRange = false;
        _gpsIssue = e.code;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _inRange = false;
        _gpsIssue = 'unavailable';
      });
    }
  }

  String _gpsText(String? code) => switch (code) {
        'service_off' => 'الـ GPS مقفول. افتحه عشان تقدر تسجّل.',
        'no_permission' => 'صلاحية الموقع مرفوضة. اسمح للتطبيق باستخدام الموقع.',
        'mock_location' =>
          'تم اكتشاف موقع وهمي (Mock Location). أوقف أي تطبيق بيغيّر الموقع.',
        'poor_accuracy' => 'إشارة الـ GPS ضعيفة. اخرج لمكان مفتوح وحاول تاني.',
        _ => 'مش قادر أحدد موقعك. اتأكد إن الـ GPS شغال وحاول تاني.',
      };

  String _errText(ApiResult r) => switch (r.error) {
        'outside_campus' =>
          'أنت خارج نطاق الجامعة (بعيد ${r.data['distance_m']} م). لازم تكون جوه الجامعة عشان تسجّل.',
        'mock_location' => _gpsText('mock_location'),
        'poor_accuracy' =>
          'إشارة الـ GPS ضعيفة (دقة ${r.data['accuracy']} م). اخرج لمكان مفتوح وحاول تاني.',
        'gps_required' => _gpsText('unavailable'),
        'no_check_in' => 'سجّل الحضور (Check In) الأول.',
        'already_registered' => 'حضورك متسجل بالفعل النهارده.',
        'already_checked_out' => 'الانصراف متسجل بالفعل النهارده.',
        'network' => 'تعذر الاتصال بالسيرفر.',
        _ => 'حصل خطأ (${r.status})',
      };

  /// موقع جديد قبل التسجيل؛ لو الـ GPS فيه مشكلة بيعرض رسالة ويرجّع null
  Future<Position?> _fixOrWarn() async {
    try {
      return await getFreshFix();
    } on GpsException catch (e) {
      if (mounted) {
        await sweetResult(context,
            type: SweetType.error, title: 'Oops!', text: _gpsText(e.code));
      }
      return null;
    }
  }

  Future<void> _act(bool isIn) async {
    final ok = await sweetConfirm(
      context,
      title: 'Are you sure?',
      text: isIn
          ? 'هل تريد تسجيل الحضور (Check In) الآن؟'
          : 'هل تريد تسجيل الانصراف (Check Out) الآن؟',
      confirmText: isIn ? 'Yes, check in!' : 'Yes, check out!',
      color: isIn ? const Color(0xFF2E7D32) : const Color(0xFFEF6C00),
    );
    if (ok != true || !mounted) return;

    setState(() => _busy = true);
    final pos = await _fixOrWarn();
    if (pos == null) {
      if (mounted) setState(() => _busy = false);
      return;
    }
    final r = isIn ? await Api.checkIn(pos) : await Api.checkOut(pos);
    if (!mounted) return;
    setState(() => _busy = false);

    if (r.status == 401 || r.error == 'device_mismatch') {
      await _logout();
      return;
    }
    if (r.status == 201) {
      final iso = (isIn ? r.data['check_in'] : r.data['check_out']) as String;
      await _refresh();
      if (!mounted) return;
      await sweetResult(
        context,
        type: SweetType.success,
        title: 'Done!',
        text: isIn
            ? 'تم تسجيل الحضور الساعة ${_fmt(iso)}'
            : 'تم تسجيل الانصراف الساعة ${_fmt(iso)}',
      );
      return;
    }
    // 409 = متسجل قبل كده → تحذير، وغير كده خطأ
    await _refresh();
    if (!mounted) return;
    await sweetResult(
      context,
      type: r.status == 409 ? SweetType.warning : SweetType.error,
      title: r.status == 409 ? 'Already done' : 'Oops!',
      text: _errText(r),
    );
  }

  Future<void> _logout() async {
    await Api.logout();
    if (!mounted) return;
    Navigator.of(context)
        .pushReplacement(MaterialPageRoute(builder: (_) => const LoginPage()));
  }

  (IconData, Color, String) _statusChip() {
    if (!_serverOk) {
      return (Icons.cloud_off, Colors.grey, 'تعذر الاتصال بالسيرفر - اتأكد من الإنترنت');
    }
    switch (_gpsIssue) {
      case 'service_off':
        return (Icons.location_off, Colors.red, 'الـ GPS مقفول');
      case 'no_permission':
        return (Icons.location_off, Colors.red, 'صلاحية الموقع مرفوضة');
      case 'mock_location':
        return (Icons.gps_off, Colors.red, 'تم اكتشاف موقع وهمي - أوقف تطبيقات تغيير الموقع');
      case 'poor_accuracy':
        return (Icons.gps_not_fixed, Colors.orange, 'إشارة الـ GPS ضعيفة - اخرج لمكان مفتوح');
      case 'unavailable':
        return (Icons.gps_not_fixed, Colors.orange, 'جارٍ تحديد موقعك...');
    }
    if (_inRange) {
      return (Icons.location_on, Colors.green,
          'داخل نطاق الجامعة${_distance != null ? ' ($_distance م)' : ''}');
    }
    return (Icons.location_off, Colors.grey,
        'خارج نطاق الجامعة${_distance != null ? ' - بعيد $_distance م' : ''}');
  }

  @override
  Widget build(BuildContext context) {
    final canIn = _inRange && !_busy && _checkIn == null;
    final canOut = _inRange && !_busy && _checkIn != null && _checkOut == null;
    final (chipIcon, chipColor, chipText) = _statusChip();
    return Scaffold(
      appBar: AppBar(
        title: const Text(kAppName,
            style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1)),
        actions: [

          IconButton(
              tooltip: 'تسجيل خروج',
              onPressed: _logout,
              icon: const Icon(Icons.logout)),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text('أهلاً ${Api.name ?? ''}',
                style:
                    const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Chip(
                avatar: Icon(chipIcon, size: 18, color: chipColor),
                label: Text(chipText),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: _ActionTile(
                    label: 'Check In',
                    icon: Icons.login,
                    color: const Color(0xFF2E7D32),
                    enabled: canIn,
                    onTap: () => _act(true),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _ActionTile(
                    label: 'Check Out',
                    icon: Icons.logout,
                    color: const Color(0xFFEF6C00),
                    enabled: canOut,
                    onTap: () => _act(false),
                  ),
                ),
              ],
            ),
            if (_busy)
              const Padding(
                padding: EdgeInsets.only(top: 16),
                child: Center(child: CircularProgressIndicator()),
              ),
            const SizedBox(height: 22),
            Card(
              elevation: 0,
              color: _navy.withOpacity(0.06),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    const Text('النهارده',
                        style: TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 16)),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _Stat('Check In', _fmt(_checkIn)),
                        _Stat('Check Out', _fmt(_checkOut)),
                      ],
                    ),
                    const Divider(height: 28),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _Stat('أيام الشهر ده', '$_daysMonth'),
                        _Stat('إجمالي الأيام', '$_daysTotal'),
                      ],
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

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.label,
    required this.icon,
    required this.color,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = enabled ? color : Colors.grey.shade400;
    return Material(
      color: c,
      borderRadius: BorderRadius.circular(20),
      elevation: enabled ? 4 : 0,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: enabled ? onTap : null,
        child: SizedBox(
          height: 150,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 54, color: Colors.white),
              const SizedBox(height: 10),
              Text(label,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.title, this.value);
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Text(value,
              textDirection: TextDirection.ltr,
              style: const TextStyle(
                  fontSize: 24, fontWeight: FontWeight.w800, color: _navy)),
          const SizedBox(height: 4),
          Text(title,
              style: const TextStyle(fontSize: 13, color: Colors.black54)),
        ],
      );
}
