import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

const _navy = Color(0xFF1A237E);

/// خطأ GPS بكود بسيط يتحوّل لرسالة للمستخدم
class GpsException implements Exception {
  final String code; // service_off | no_permission | unavailable
  const GpsException(this.code);
}

/// بيجيب موقع حالي جديد (مش مخزّن). بيرمي GpsException لو الـ GPS مقفول/مفيش صلاحية.
Future<Position> getFreshFix() async {
  if (!await Geolocator.isLocationServiceEnabled()) {
    throw const GpsException('service_off');
  }
  final perm = await Geolocator.checkPermission();
  if (perm == LocationPermission.denied ||
      perm == LocationPermission.deniedForever ||
      perm == LocationPermission.unableToDetermine) {
    throw const GpsException('no_permission');
  }
  try {
    return await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 20),
      ),
    );
  } catch (_) {
    throw const GpsException('unavailable');
  }
}

enum _Gate { checking, ok, serviceOff, denied, deniedForever }

/// بوابة إجبارية: لو الـ GPS مقفول أو صلاحية الموقع مرفوضة، بتغطي التطبيق كله
/// بشاشة مفيهاش مخرج غير إنك تفتح الـ GPS وتدّي الصلاحية. بتتفحص أول ما التطبيق يفتح،
/// وكل ما يرجع من الخلفية، ولو الـ GPS اتقفل والتطبيق شغال.
class LocationGate extends StatefulWidget {
  const LocationGate({super.key, required this.child});
  final Widget child;

  @override
  State<LocationGate> createState() => _LocationGateState();
}

class _LocationGateState extends State<LocationGate>
    with WidgetsBindingObserver {
  _Gate _state = _Gate.checking;
  StreamSubscription<ServiceStatus>? _sub;
  bool _autoOpened = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _sub = Geolocator.getServiceStatusStream().listen((_) => _check());
    _check(ask: true);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sub?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check();
  }

  Future<void> _check({bool ask = false}) async {
    if (_busy) return;
    _busy = true;
    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied && ask) {
        perm = await Geolocator.requestPermission();
      }
      _Gate next;
      if (perm == LocationPermission.deniedForever) {
        next = _Gate.deniedForever;
      } else if (perm == LocationPermission.denied ||
          perm == LocationPermission.unableToDetermine) {
        next = _Gate.denied;
      } else if (!await Geolocator.isLocationServiceEnabled()) {
        next = _Gate.serviceOff;
      } else {
        next = _Gate.ok;
      }
      if (!mounted) return;
      setState(() => _state = next);
      // أول مرة نلاقي الـ GPS مقفول: افتح إعدادات الموقع بنفسنا
      if (next == _Gate.serviceOff && !_autoOpened) {
        _autoOpened = true;
        await Geolocator.openLocationSettings();
      }
    } finally {
      _busy = false;
    }
  }

  Future<void> _onPressed() async {
    switch (_state) {
      case _Gate.serviceOff:
        await Geolocator.openLocationSettings();
      case _Gate.denied:
        await _check(ask: true);
      case _Gate.deniedForever:
        await Geolocator.openAppSettings();
      default:
        await _check(ask: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final blocked = _state == _Gate.serviceOff ||
        _state == _Gate.denied ||
        _state == _Gate.deniedForever;
    // التطبيق (الـ Navigator) يفضل شغال تحت، والبوابة بتغطيه لما محتاجة
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (blocked) Positioned.fill(child: _GateScreen(state: _state, onPressed: _onPressed)),
      ],
    );
  }
}

class _GateScreen extends StatelessWidget {
  const _GateScreen({required this.state, required this.onPressed});
  final _Gate state;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final (title, text, button) = switch (state) {
      _Gate.serviceOff => (
          'افتح الـ GPS',
          'التطبيق محتاج خدمة الموقع (GPS) شغالة عشان يتأكد إنك جوه الجامعة وقت تسجيل الحضور والانصراف.',
          'فتح إعدادات الموقع'
        ),
      _Gate.denied => (
          'صلاحية الموقع مطلوبة',
          'لازم تسمح للتطبيق باستخدام موقعك عشان تقدر تسجّل الحضور.',
          'السماح بالموقع'
        ),
      _ => (
          'صلاحية الموقع مرفوضة',
          'اتمنعت صلاحية الموقع. افتح إعدادات التطبيق → الأذونات → الموقع، وخليها "السماح أثناء استخدام التطبيق".',
          'فتح إعدادات التطبيق'
        ),
    };
    return Material(
      color: Colors.white,
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.location_off, size: 88, color: _navy),
                const SizedBox(height: 20),
                Text(title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: _navy)),
                const SizedBox(height: 12),
                Text(text,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 15, color: Colors.black87)),
                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: FilledButton.icon(
                    onPressed: onPressed,
                    icon: const Icon(Icons.my_location),
                    label: Text(button),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
