import 'dart:async';
import 'dart:math';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:light/light.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

const pin = '1234';

void main() => runApp(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.indigo),
      home: const ModeSaku(),
    ));

enum Status { mati, persiapan, aktif, peringatan, alarm }

class ModeSaku extends StatefulWidget {
  const ModeSaku({super.key});
  @override
  State<ModeSaku> createState() => _ModeSakuState();
}

class _ModeSakuState extends State<ModeSaku> {
  Status status = Status.mati;
  final player = AudioPlayer();
  final input = TextEditingController();
  StreamSubscription? cahaya, gerak;
  Timer? timer;
  bool tertutup = false;
  DateTime? terakhirGerak;
  String pesan = 'Tekan Aktifkan, lalu masukkan HP ke saku.';

  void aktifkan() {
    WakelockPlus.enable();
    tertutup = false;
    terakhirGerak = null;
    cahaya = Light().lightSensorStream.listen((lux) {
      tertutup = lux < 5; // gelap = di dalam saku
      cek();
    });
    gerak = userAccelerometerEventStream().listen((e) {
      if (sqrt(e.x * e.x + e.y * e.y + e.z * e.z) > 2.5) {
        terakhirGerak = DateTime.now();
        cek();
      }
    });
    ubah(Status.persiapan, 'Masukkan HP ke saku (7 detik)...');
    timer = Timer(const Duration(seconds: 7), () {
      if (tertutup) {
        ubah(Status.aktif, 'Mode saku aktif.');
      } else {
        matikan('Sensor belum tertutup. Coba lagi.');
      }
    });
  }

  void cek() {
    if (status != Status.aktif || tertutup || terakhirGerak == null) return;
    if (DateTime.now().difference(terakhirGerak!).inMilliseconds > 1500) return;
    ubah(Status.peringatan, 'Masukkan PIN dalam 3 detik!');
    timer = Timer(const Duration(seconds: 3), bunyikan);
  }

  Future<void> bunyikan() async {
    ubah(Status.alarm, 'ALARM! Masukkan PIN.');
    await player.setReleaseMode(ReleaseMode.loop);
    if (status != Status.alarm) return;
    await player.play(AssetSource('alarm.wav'), volume: 1);
  }

  void matikan(String teks) {
    timer?.cancel();
    cahaya?.cancel();
    gerak?.cancel();
    player.stop();
    WakelockPlus.disable();
    input.clear();
    ubah(Status.mati, teks);
  }

  void ubah(Status s, String teks) => setState(() {
        status = s;
        pesan = teks;
      });

  @override
  void dispose() {
    timer?.cancel();
    cahaya?.cancel();
    gerak?.cancel();
    player.dispose();
    input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (warna, ikon) = switch (status) {
      Status.mati => (Colors.blueGrey, Icons.shield_outlined),
      Status.persiapan => (Colors.orange, Icons.hourglass_top),
      Status.aktif => (Colors.green, Icons.verified_user),
      _ => (Colors.red, Icons.notifications_active),
    };

    return PopScope(
      canPop: status == Status.mati,
      child: Scaffold(
        backgroundColor: const Color(0xFF12141C),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(32),
              child: Column(children: [
                const Text('ALARM SAKU',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 4)),
                const SizedBox(height: 48),
                CircleAvatar(
                  radius: 90,
                  backgroundColor: warna,
                  child: Icon(ikon, size: 90, color: Colors.white),
                ),
                const SizedBox(height: 32),
                Text(pesan,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 20)),
                const SizedBox(height: 40),
                if (status == Status.mati)
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: FilledButton(
                        onPressed: aktifkan,
                        child: const Text('AKTIFKAN',
                            style: TextStyle(fontSize: 18))),
                  )
                else
                  TextField(
                    controller: input,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    maxLength: 4,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 28),
                    decoration: const InputDecoration(
                        filled: true,
                        fillColor: Colors.white12,
                        hintText: 'PIN',
                        hintStyle: TextStyle(color: Colors.white38),
                        counterText: ''),
                    onChanged: (v) {
                      if (v == pin) matikan('Mode saku dimatikan.');
                    },
                  ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}