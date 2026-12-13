
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);

  await SystemChrome.setEnabledSystemUIMode(
    SystemUiMode.immersiveSticky,
  );

  runApp(const NexusRCApp());
}

const Color orange = Color(0xFFF28C18);
const Color dark = Color(0xFF111216);
const Color background = Color(0xFFF1F1F1);

class NexusRCApp extends StatelessWidget {
  const NexusRCApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'NEXUS RC',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: background,
        fontFamily: 'Roboto',
      ),
      home: const NexusHomePage(),
    );
  }
}

class NexusHomePage extends StatefulWidget {
  const NexusHomePage({super.key});

  @override
  State<NexusHomePage> createState() => _NexusHomePageState();
}

class _NexusHomePageState extends State<NexusHomePage> {
  static const MethodChannel networkChannel =
      MethodChannel('nexus_rc/network');

  static const String espIp = '192.168.4.1';
  static const int udpPort = 4210;

  RawDatagramSocket? socket;
  Timer? controlTimer;
  Timer? statusTimer;

  bool connected = false;
  bool connecting = false;
  bool statusAvailable = false;

  String mode = 'RACING';
  String racingCommand = 'X';
  String commandStatus = 'DISCONNECTED';

  int throttle = 0;
  int steering = 0;
  int brake = 0;
  int gear = 0;

  int motorA = 0;
  int motorB = 0;
  int speed = 0;

  double lastWheelPointerAngle = 0;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      connectToESP();
    });
  }

  @override
  void dispose() {
    controlTimer?.cancel();
    statusTimer?.cancel();
    socket?.close();

    networkChannel.invokeMethod('unbindNetwork').catchError((_) {});

    super.dispose();
  }

  // =====================================================
  // WIFI AND UDP CONNECTION
  // =====================================================

  Future<void> connectToESP() async {
    if (connecting) return;

    setState(() {
      connecting = true;
      connected = false;
      statusAvailable = false;
      commandStatus = 'CONNECTING...';
    });

    controlTimer?.cancel();
    statusTimer?.cancel();
    socket?.close();
    socket = null;

    try {
      await networkChannel.invokeMethod('bindWifi');

      final newSocket = await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        0,
      );

      if (!mounted) {
        newSocket.close();
        return;
      }

      socket = newSocket;

      setState(() {
        connected = true;
        connecting = false;
        commandStatus = 'UDP READY';
      });

      startControlTimer();
      startStatusTimer();

      sendPacket('X');

      debugPrint('[NEXUS] UDP READY');
    } catch (e) {
      debugPrint('[NEXUS] CONNECTION ERROR: $e');

      if (!mounted) return;

      setState(() {
        connected = false;
        connecting = false;
        commandStatus = 'CONNECTION FAILED';
      });
    }
  }

  // =====================================================
  // SEND UDP
  // =====================================================

  void sendPacket(String packet) {
    if (!connected || socket == null) return;

    try {
      final bytes = utf8.encode(packet);

      final sent = socket!.send(
        bytes,
        InternetAddress(espIp),
        udpPort,
      );

      debugPrint(
        '[NEXUS UDP] $packet | $sent/${bytes.length}',
      );

      if (sent != bytes.length && mounted) {
        setState(() {
          commandStatus = 'UDP SEND FAILED';
        });
      }
    } catch (e) {
      debugPrint('[JANGKREK UDP] ERROR: $e');

      if (!mounted) return;

      setState(() {
        commandStatus = 'SEND ERROR';
      });
    }
  }

  // =====================================================
  // CONTROL TIMER
  // =====================================================

  void startControlTimer() {
    controlTimer?.cancel();

    controlTimer = Timer.periodic(
      const Duration(milliseconds: 40),
      (_) {
        if (!connected || socket == null) return;

        if (mode == 'RACING') {
          if (racingCommand == 'X') {
            sendPacket('X');
          } else {
            // Racing menggunakan perintah arah.
            // Firmware ESP32 harus memetakan perintah
            // ini ke PWM maksimum 255.
            sendPacket('C,$racingCommand');
          }
        } else {
          final safeThrottle = gear == 0 ? 0 : throttle;

          sendPacket(
            'D,$safeThrottle,$steering,$brake,$gear',
          );
        }
      },
    );
  }

  // =====================================================
  // ESP32 STATUS
  // =====================================================

  void startStatusTimer() {
    statusTimer?.cancel();

    statusTimer = Timer.periodic(
      const Duration(milliseconds: 700),
      (_) => readStatus(),
    );
  }

  Future<void> readStatus() async {
    if (!connected) return;

    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 2);

    try {
      final request = await client.getUrl(
        Uri.parse('http://$espIp/status'),
      );

      final response = await request.close();

      if (response.statusCode != HttpStatus.ok) {
        throw HttpException('HTTP ${response.statusCode}');
      }

      final body = await response
          .transform(utf8.decoder)
          .join();

      final decoded = jsonDecode(body);

      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Invalid JSON');
      }

      if (!mounted) return;

      setState(() {
        statusAvailable = true;
        motorA = (decoded['motorA'] as num?)?.toInt() ?? 0;
        motorB = (decoded['motorB'] as num?)?.toInt() ?? 0;
        speed = (decoded['speed'] as num?)?.toInt() ?? 0;
        commandStatus =
            decoded['command']?.toString() ?? 'STATUS OK';
      });
    } catch (e) {
      debugPrint('[JANGKREK HTTP] $e');

      if (!mounted) return;

      setState(() {
        statusAvailable = false;
        commandStatus = 'UDP READY / STATUS OFFLINE';
      });
    } finally {
      client.close(force: true);
    }
  }

  // =====================================================
  // MODE
  // =====================================================

  void changeMode(String value) {
    setState(() {
      mode = value;
      racingCommand = 'X';
      throttle = 0;
      steering = 0;
      brake = 0;
      gear = 0;
    });

    sendPacket('X');

    debugPrint('[JANGKREK] MODE: $value');
  }

  // =====================================================
  // RACING CONTROL
  // =====================================================

  void setRacing(String value) {
    if (!connected) return;

    setState(() {
      racingCommand = value;
    });

    debugPrint('[JANGKREK RACING] $value');
  }

  void stopRacing() {
    setState(() {
      racingCommand = 'X';
    });

    sendPacket('X');
  }

  // =====================================================
  // BUS CONTROL
  // =====================================================

  void setThrottle(bool pressed) {
    setState(() {
      if (pressed && gear == 0) {
        throttle = 0;
      } else {
        throttle = pressed ? 255 : 0;
      }

      if (pressed) brake = 0;
    });
  }

  void setBrake(bool pressed) {
    setState(() {
      brake = pressed ? 255 : 0;

      if (pressed) throttle = 0;
    });
  }

  void setSteering(double value) {
    setState(() {
      steering = value
          .round()
          .clamp(-100, 100)
          .toInt();
    });
  }

  void setGear(int value) {
    setState(() {
      gear = value;

      if (value == 0) throttle = 0;
    });
  }

  // =====================================================
  // HEADER
  // =====================================================

  Widget header() {
    return Row(
      children: [
        const Icon(
          Icons.add_box_rounded,
          size: 27,
          color: dark,
        ),
        const SizedBox(width: 7),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'NEXUS RC',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1,
                ),
              ),
              Text(
                'REMOTE VEHICLE CONTROL',
                style: TextStyle(
                  fontSize: 8,
                  color: Colors.black45,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 6,
          ),
          decoration: BoxDecoration(
            color: connected
                ? const Color(0xFFE4F4E8)
                : const Color(0xFFFFE7E7),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.circle,
                size: 7,
                color: connected ? Colors.green : Colors.red,
              ),
              const SizedBox(width: 5),
              Text(
                connected ? 'UDP READY' : 'DISCONNECTED',
                style: const TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: connecting ? null : connectToESP,
          icon: const Icon(Icons.refresh, size: 19),
        ),
      ],
    );
  }

  // =====================================================
  // MODE SELECTOR
  // =====================================================

  Widget modeSelector() {
    return Row(
      children: [
        modeTile('RACING MODE', 'RACING'),
        const SizedBox(width: 7),
        modeTile('SIMULATOR MODE', 'SIMULATOR'),
      ],
    );
  }

  Widget modeTile(String title, String value) {
    final active = mode == value;

    return Expanded(
      child: GestureDetector(
        onTap: () => changeMode(value),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 8,
          ),
          decoration: BoxDecoration(
            color: active ? dark : Colors.white,
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              color: active ? orange : Colors.black12,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  style: TextStyle(
                    color: active ? Colors.white : dark,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              if (active)
                const Icon(
                  Icons.check_circle,
                  color: orange,
                  size: 15,
                ),
            ],
          ),
        ),
      ),
    );
  }

  // =====================================================
  // DASHBOARD
  // =====================================================

  Widget dashboard() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: dark,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'LIVE PERFORMANCE',
            style: TextStyle(
              color: Colors.white54,
              fontSize: 9,
              fontWeight: FontWeight.bold,
            ),
          ),
          Expanded(
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '$speed',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 42,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text(
                        'GEAR',
                        style: TextStyle(
                          color: Colors.white54,
                          fontSize: 9,
                        ),
                      ),
                      Text(
                        gear == -1
                            ? 'R'
                            : gear == 0
                                ? 'N'
                                : '$gear',
                        style: const TextStyle(
                          color: orange,
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(color: Colors.white24),
          Row(
            children: [
              Expanded(child: motorIndicator('MOTOR A', motorA)),
              const SizedBox(width: 8),
              Expanded(child: motorIndicator('MOTOR B', motorB)),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            statusAvailable
                ? commandStatus
                : 'UDP CONTROL / STATUS UNAVAILABLE',
            style: const TextStyle(
              color: Colors.white54,
              fontSize: 9,
            ),
          ),
        ],
      ),
    );
  }

  Widget motorIndicator(String title, int value) {
    final double amount =
        value.abs().clamp(0, 255).toDouble();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Colors.white60,
            fontSize: 9,
          ),
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: LinearProgressIndicator(
            value: amount / 255.0,
            minHeight: 6,
            backgroundColor: Colors.white12,
            color: orange,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          '$value',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 9,
          ),
        ),
      ],
    );
  }

  // =====================================================
  // RACING BUTTONS
  // =====================================================

  Widget directionButton(
    String command,
    IconData icon,
  ) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: GestureDetector(
          onTapDown: (_) => setRacing(command),
          onTapUp: (_) => stopRacing(),
          onTapCancel: stopRacing,
          child: Container(
            decoration: BoxDecoration(
              color: racingCommand == command ? orange : dark,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(
              child: Icon(
                icon,
                color: Colors.white,
                size: 26,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget racingControls() {
    return Row(
      children: [
        Expanded(
          flex: 3,
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                const Text(
                  'DIGITAL DIRECTION • FULL COMMAND',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 9,
                  ),
                ),
                const SizedBox(height: 4),
                Expanded(
                  child: Column(
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            const Spacer(),
                            directionButton(
                              'F',
                              Icons.keyboard_arrow_up,
                            ),
                            const Spacer(),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Row(
                          children: [
                            directionButton(
                              'L',
                              Icons.keyboard_arrow_left,
                            ),
                            directionButton(
                              'B',
                              Icons.keyboard_arrow_down,
                            ),
                            directionButton(
                              'R',
                              Icons.keyboard_arrow_right,
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Row(
                          children: [
                            directionButton('FL', Icons.north_west),
                            directionButton('FR', Icons.north_east),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Row(
                          children: [
                            directionButton('BL', Icons.south_west),
                            directionButton('BR', Icons.south_east),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 4,
          child: dashboard(),
        ),
      ],
    );
  }

  // =====================================================
  // REALISTIC STEERING WHEEL
  // =====================================================

  Widget steeringWheel() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest.shortestSide;

        if (size <= 0) {
          return const SizedBox.shrink();
        }

        final center = Offset(size / 2, size / 2);

        return Center(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,

            onPanStart: (details) {
              final dx = details.localPosition.dx - center.dx;
              final dy = details.localPosition.dy - center.dy;

              lastWheelPointerAngle = math.atan2(dy, dx);
            },

            onPanUpdate: (details) {
              final dx = details.localPosition.dx - center.dx;
              final dy = details.localPosition.dy - center.dy;

              final currentAngle = math.atan2(dy, dx);

              double delta =
                  currentAngle - lastWheelPointerAngle;

              while (delta > math.pi) {
                delta -= 2 * math.pi;
              }

              while (delta < -math.pi) {
                delta += 2 * math.pi;
              }

              lastWheelPointerAngle = currentAngle;

              final newSteering = (
                steering + delta * (100 / (1.5 * math.pi))
              ).clamp(-100.0, 100.0).toDouble();

              setSteering(newSteering);
            },

            onPanEnd: (_) => setSteering(0),
            onPanCancel: () => setSteering(0),

            child: SizedBox(
              width: size,
              height: size,
              child: AnimatedRotation(
                turns: steering / 100 * 0.375,
                duration: const Duration(milliseconds: 70),
                curve: Curves.linear,
                child: CustomPaint(
                  painter: NexusSteeringPainter(),
                  child: Center(
                    child: Container(
                      width: size * 0.27,
                      height: size * 0.27,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFF202126),
                        border: Border.all(
                          color: orange,
                          width: 3,
                        ),
                      ),
                      child: const Center(
                        child: FittedBox(
                          child: Text(
                            'NEXUS',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.5,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // =====================================================
  // BUS GEAR SELECTOR
  // =====================================================

  Widget gearButton(int value, String label) {
    final active = gear == value;

    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: GestureDetector(
          onTap: () => setGear(value),
          child: Container(
            decoration: BoxDecoration(
              color: active ? orange : const Color(0xFFECECEC),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: Text(
                label,
                style: TextStyle(
                  color: active ? Colors.white : dark,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // =====================================================
  // GAS AND BRAKE
  // =====================================================

  Widget pedalButton({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onDown,
    required VoidCallback onUp,
  }) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: GestureDetector(
          onTapDown: (_) => onDown(),
          onTapUp: (_) => onUp(),
          onTapCancel: onUp,
          child: Container(
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(13),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    icon,
                    color: Colors.white,
                    size: 27,
                  ),
                  const SizedBox(height: 5),
                  Text(
                    label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // =====================================================
  // BUS SIMULATOR LAYOUT
  // =====================================================

  Widget busControls() {
    return Row(
      children: [
        Expanded(
          flex: 3,
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                const Text(
                  'REALISTIC STEERING',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 9,
                  ),
                ),
                const SizedBox(height: 5),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: steeringWheel(),
                  ),
                ),
                Text(
                  'STEERING: $steering',
                  style: const TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 4,
          child: Column(
            children: [
              Expanded(child: dashboard()),
              const SizedBox(height: 6),
              SizedBox(
                height: 42,
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      gearButton(-1, 'R'),
                      gearButton(0, 'N'),
                      gearButton(1, '1'),
                      gearButton(2, '2'),
                      gearButton(3, '3'),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 2,
          child: Column(
            children: [
              pedalButton(
                label: 'GAS',
                icon: Icons.arrow_upward,
                color: const Color(0xFF237A4B),
                onDown: () => setThrottle(true),
                onUp: () => setThrottle(false),
              ),
              pedalButton(
                label: 'BRAKE',
                icon: Icons.stop_circle_outlined,
                color: const Color(0xFFB82E2E),
                onDown: () => setBrake(true),
                onUp: () => setBrake(false),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // =====================================================
  // MAIN RESPONSIVE UI
  // =====================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final height = constraints.maxHeight;
            final width = constraints.maxWidth;

            final horizontalPadding =
                (width * 0.012).clamp(5.0, 14.0).toDouble();

            final verticalPadding =
                (height * 0.018).clamp(3.0, 9.0).toDouble();

            final headerHeight =
                (height * 0.13).clamp(35.0, 52.0).toDouble();

            final selectorHeight =
                (height * 0.12).clamp(35.0, 48.0).toDouble();

            final footerHeight =
                (height * 0.045).clamp(12.0, 18.0).toDouble();

            return Padding(
              padding: EdgeInsets.symmetric(
                horizontal: horizontalPadding,
                vertical: verticalPadding,
              ),
              child: Column(
                children: [
                  SizedBox(
                    height: headerHeight,
                    child: header(),
                  ),
                  SizedBox(height: verticalPadding),
                  SizedBox(
                    height: selectorHeight,
                    child: modeSelector(),
                  ),
                  SizedBox(height: verticalPadding),
                  Expanded(
                    child: mode == 'RACING'
                        ? racingControls()
                        : busControls(),
                  ),
                  SizedBox(height: verticalPadding * 0.5),
                  SizedBox(
                    height: footerHeight,
                    child: const Center(
                      child: Text(
                        'NEXUS CONTROL SYSTEM • ESP32 • UDP 4210',
                        style: TextStyle(
                          fontSize: 8,
                          color: Colors.black45,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

// =========================================================
// STEERING WHEEL DRAWING
// =========================================================

class NexusSteeringPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(
      size.width / 2,
      size.height / 2,
    );

    final radius = size.width * 0.43;

    final outerPaint = Paint()
      ..color = const Color(0xFF17181C)
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.095
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, outerPaint);

    final accentPaint = Paint()
      ..color = orange
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.018;

    canvas.drawCircle(center, radius, accentPaint);

    final spokePaint = Paint()
      ..color = const Color(0xFF292B31)
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.075
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      center,
      Offset(
        center.dx - radius * 0.78,
        center.dy + radius * 0.45,
      ),
      spokePaint,
    );

    canvas.drawLine(
      center,
      Offset(
        center.dx + radius * 0.78,
        center.dy + radius * 0.45,
      ),
      spokePaint,
    );

    canvas.drawLine(
      center,
      Offset(
        center.dx,
        center.dy + radius * 0.82,
      ),
      spokePaint,
    );

    final detailPaint = Paint()
      ..color = orange
      ..strokeWidth = size.width * 0.025
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(
        center.dx - radius * 0.72,
        center.dy + radius * 0.42,
      ),
      Offset(
        center.dx - radius * 0.45,
        center.dy + radius * 0.27,
      ),
      detailPaint,
    );

    canvas.drawLine(
      Offset(
        center.dx + radius * 0.72,
        center.dy + radius * 0.42,
      ),
      Offset(
        center.dx + radius * 0.45,
        center.dy + radius * 0.27,
      ),
      detailPaint,
    );

    final hubPaint = Paint()
      ..color = const Color(0xFF111216)
      ..style = PaintingStyle.fill;

    canvas.drawCircle(
      center,
      size.width * 0.16,
      hubPaint,
    );
  }

  @override
  bool shouldRepaint(
    covariant NexusSteeringPainter oldDelegate,
  ) {
    return false;
  }
}
