# JANGKREK RC — ESP32 Wi-Fi Remote Control

<p align="center">
  <strong>NEXUS RC</strong><br>
  ESP32-Based Wi-Fi Remote Control System with Flutter Android Application
</p>

<p align="center">
  <img src="assets/RC.jpe" alt="NEXUS RC Project" width="700">
</p>

<p align="center">
  <a href="https://github.com/nuhhsfn/RC-Esp">Repository</a> |
  <a href="https://github.com/nuhhsfn/RC-Esp/tree/main">Source Code</a> |
  <a href="https://github.com/nuhhsfn/RC-Esp/releases">Download APK</a>
</p>

---

## About The Project

NEXUS RC is an ESP32-based Wi-Fi remote control system designed to control an RC vehicle using an Android smartphone.

The project combines ESP32 firmware developed using PlatformIO and a Flutter Android application.

The ESP32 operates as a Wi-Fi Access Point, allowing the smartphone application to communicate directly with the controller without requiring an external router or internet connection.

## Features

### Racing Mode
- Forward and backward control.
- Left and right steering.
- Diagonal movement.
- Stop command.

### Bus Simulator Mode
- Throttle control.
- Steering control.
- Brake control.
- Reverse, neutral, and forward gears.

### Wireless Communication
- ESP32 Wi-Fi Access Point.
- UDP control communication.
- HTTP status monitoring.
- Automatic failsafe system.

## Hardware Requirements

| Component | Description |
|---|---|
| Microcontroller | ESP32 DevKit V1 |
| Motor Driver | L298N |
| Motors | DC Motors |
| Controller | Android Smartphone |

## ESP32 Pin Configuration

| ESP32 GPIO | L298N |
|---|---|
| GPIO 25 | ENA |
| GPIO 26 | IN1 |
| GPIO 27 | IN2 |
| GPIO 18 | ENB |
| GPIO 32 | IN3 |
| GPIO 33 | IN4 |

## Wi-Fi Configuration

| Parameter | Value |
|---|---|
| SSID | `jangkrek RC` |
| Password | `haha 123` |
| ESP32 IP | `192.168.4.1` |
| UDP Port | `4210` |
| HTTP Port | `80` |
| Status Endpoint | `/status` |
| Failsafe Timeout | `500 ms` |

These settings must match the ESP32 firmware.

## System Architecture

```text
Android Smartphone
        |
    Wi-Fi AP
        |
       ESP32
        |
      L298N
        |
     DC Motors
```

## Communication Protocol

### Racing Mode

```text
C,<COMMAND>
```

Commands:

| Command | Action |
|---|---|
| F | Forward |
| B | Backward |
| L | Left |
| R | Right |
| FL | Forward Left |
| FR | Forward Right |
| BL | Backward Left |
| BR | Backward Right |
| X | Stop |
| STOP | Stop |

### Bus Simulator Mode

```text
D,<THROTTLE>,<STEERING>,<BRAKE>,<GEAR>
```

| Parameter | Range |
|---|---|
| THROTTLE | 0–255 |
| STEERING | -100 to 100 |
| BRAKE | 0–255 |
| GEAR | -1 to 3 |

### HTTP Status

```text
http://192.168.4.1/status
```

The ESP32 provides vehicle and connection information through this endpoint.

## Project Structure

```text
RC-Esp/
├── ESP32 - frimware/
│   ├── src/
│   │   └── main.cpp
│   └── platformio.ini
│
├── flutter - app/
│   ├── android/
│   ├── lib/
│   │   └── main.dart
│   ├── pubspec.yaml
│   └── pubspec.lock
│
├── assets/
├── README.md
└── LICENSE
```

## Installation

### ESP32 Firmware

1. Install Visual Studio Code.
2. Install PlatformIO IDE.
3. Open the `ESP32 - frimware` folder.
4. Connect the ESP32.
5. Build and upload the firmware.

### Flutter Application

1. Install Flutter SDK.
2. Open the `flutter - app` folder.
3. Install dependencies:

```bash
flutter pub get
```

4. Run the application:

```bash
flutter run
```

## Build APK

Run the following command inside the Flutter project folder:

```bash
flutter clean
flutter pub get
flutter build apk --release
```

APK output:

```text
build/app/outputs/flutter-apk/app-release.apk
```

## Download

Download the Android application from:

[ NEXUS RC Releases](https://github.com/nuhhsfn/RC-Esp/releases)

## How To Use

1. Turn on the ESP32.
2. Connect the Android smartphone to the ESP32 Wi-Fi network.
3. Use SSID `jangkrek RC`.
4. Enter password `haha 123`.
5. Open NEXUS RC.
6. Wait for the connection indicator.
7. Select Racing Mode or Bus Simulator Mode.

## Troubleshooting

| Problem | Suggested Check |
|---|---|
| Wi-Fi unavailable | Check ESP32 power and startup. |
| Application cannot connect | Check Wi-Fi and IP configuration. |
| Motors do not move | Check L298N wiring and motor power. |
| Status unavailable | Check the HTTP status endpoint. |
| Unexpected motor stop | Check connection and failsafe behavior. |

## Safety

- Raise the vehicle wheels during initial motor testing.
- Check wiring before powering the system.
- Use a suitable external motor power supply.
- Turn off power before changing wiring.

## Future Development

- Additional driving modes.
- Improved vehicle telemetry.
- Configurable motor speed.
- Enhanced connection monitoring.
- Improved application interface.

## Developer

**Project:** NEXUS RC  
**Repository:** RC-Esp  
**Firmware:** PlatformIO  
**Mobile Application:** Flutter  

GitHub: https://github.com/nuhhsfn

## License

This project is licensed under the MIT License.

See the [LICENSE](LICENSE) file for details.