# NEXUS RC — ESP32 Wi-Fi Remote Control

<p align="center">
  <strong>RC-Esp</strong><br>
  An ESP32-based Wi-Fi Remote Control System with a Flutter Android Application.
</p>

<p align="center">
  <img src="assets/RC.jpe" alt="JANGKREKRC" width="700">
</p>

<p align="center">
  <a href="https://github.com/nuhhsfn/RC-Esp">Repository</a> |
  <a href="https://github.com/nuhhsfn/RC-Esp/tree/main">Source Code</a> |
  <a href="https://github.com/nuhhsfn/RC-Esp/releases">Download APK</a>
</p>

---

## About The Project

NEXUS RC is an ESP32-based Wi-Fi Remote Control System designed to control an RC vehicle using an Android smartphone.

The project combines ESP32 firmware with a Flutter mobile application to provide an interactive remote-control experience.

NEXUS RC features two operating modes:

- **Racing Mode** — Directional control for RC vehicles.
- **Bus Simulator Mode** — Driving controls with throttle, steering, brake, and gear selection.

The ESP32 creates its own Wi-Fi access point, allowing the mobile application to communicate directly with the controller.

## Features

### Racing Mode

- Forward and backward movement.
- Left and right steering.
- Diagonal movement.
- Stop command.
- Adjustable driving speed.

### Simulator Mode

- Throttle control.
- Steering control.
- Brake control.
- Multiple gear selections.
- Reverse, neutral, and forward gears.

### Wireless Communication

- ESP32 Wi-Fi Access Point.
- UDP-based control communication.
- HTTP vehicle status monitoring.
- Connection status monitoring.
- Automatic motor failsafe.

### Flutter Application

- Modern Android interface.
- Racing and Bus Simulator modes.
- Real-time controller connection status.
- Dedicated vehicle control interface.

## Hardware Requirements

| Component | Description |
|---|---|
| Microcontroller | ESP32 DevKit V1 / ESP32-WROOM-32 |
| Motor Driver | L298N |
| Motors | DC Motors |
| Controller | Android Smartphone |
| Power Supply | Suitable external motor power source |

## ESP32 Pin Configuration

| ESP32 GPIO | L298N Pin |
|---|---|
| GPIO 25 | ENA |
| GPIO 26 | IN1 |
| GPIO 27 | IN2 |
| GPIO 18 | ENB |
| GPIO 32 | IN3 |
| GPIO 33 | IN4 |

**Important:** Connect ESP32 GND and L298N GND together. Use an appropriate external power supply for the motors.

## Communication Configuration

| Parameter | Value |
|---|---|
| Wi-Fi SSID | `jangkrek RC` |
| Wi-Fi Password | `haha 123` |
| ESP32 IP Address | `192.168.4.1` |
| UDP Port | `4210` |
| HTTP Endpoint | `/status` |
| Failsafe Timeout | `700 ms` |

The ESP32 operates as a Wi-Fi Access Point. The smartphone connects directly to this network.

## System Architecture

```text
       ANDROID SMARTPHONE
      +------------------+
      |   NEXUS RC APP   |
      |      Flutter     |
      +--------+---------+
               |
          Wi-Fi Network
               |
      +--------v---------+
      |      ESP32       |
      |  Wi-Fi Controller|
      |                  |
      | UDP Control      |
      | HTTP Status      |
      +--------+---------+
               |
      +--------v---------+
      |      L298N       |
      |   Motor Driver   |
      +--------+---------+
               |
          DC MOTORS
```

## Control Protocol

### Racing Mode

Control packets use the following format:

```text
C,<COMMAND>
```

Supported commands:

| Command | Action |
|---|---|
| `F` | Forward |
| `B` | Backward |
| `L` | Left |
| `R` | Right |
| `FL` | Forward Left |
| `FR` | Forward Right |
| `BL` | Backward Left |
| `BR` | Backward Right |
| `X` | Stop |
| `STOP` | Stop |

### Bus Simulator Mode

Control packets use:

```text
D,<THROTTLE>,<STEERING>,<BRAKE>,<GEAR>
```

Parameter descriptions:

| Parameter | Range | Description |
|---|---|---|
| THROTTLE | 0–255 | Motor throttle |
| STEERING | -100 to 100 | Steering direction |
| BRAKE | 0–255 | Brake input |
| GEAR | -1 to 3 | Gear selection |

Gear configuration:

| Gear | Description |
|---|---|
| -1 | Reverse |
| 0 | Neutral |
| 1 | Forward |
| 2 | Forward |
| 3 | Forward |

## Project Structure

```text
RC-Esp/
│
├── ESP32 - frimware/
│   ├── include/
│   ├── lib/
│   ├── src/
│   │   └── main.cpp
│   ├── test/
│   ├── platformio.ini
│   └── .gitignore
│
├── flutter - app/
│   ├── android/
│   ├── ios/
│   ├── lib/
│   │   └── main.dart
│   ├── test/
│   ├── pubspec.yaml
│   ├── pubspec.lock
│   └── .gitignore
│
├── assets/
│
├── README.md
├── LICENSE
└── .gitignore
```

## Installation and Setup

### ESP32 Firmware

Requirements:

- Visual Studio Code
- PlatformIO IDE
- ESP32 development board

Steps:

1. Clone this repository.
2. Open the `ESP32 - frimware` folder in VS Code.
3. Open PlatformIO.
4. Connect the ESP32 board.
5. Build and upload the firmware.

### Flutter Application

Requirements:

- Flutter SDK
- Dart SDK
- Android SDK
- Android device

Steps:

1. Open the `flutter - app` folder.
2. Install dependencies:

```bash
flutter pub get
```

3. Connect an Android device.
4. Run the application:

```bash
flutter run
```

### Build Release APK

Run:

```bash
flutter build apk --release
```

APK output:

```text
build/app/outputs/flutter-apk/app-release.apk
```

## Download

Download the latest Android APK from GitHub Releases:

**[Download NEXUS RC](https://github.com/nuhhsfn/RC-Esp/releases)**

## How To Use

1. Power on the ESP32 controller.
2. Enable Wi-Fi on your Android smartphone.
3. Connect to the `NEXUS-RC` network.
4. Open the NEXUS RC application.
5. Select the desired control mode.
6. Start controlling your RC vehicle.

## Troubleshooting

| Problem | Suggested Check |
|---|---|
| ESP32 not detected | Check the USB connection and board selection. |
| App cannot connect | Check the Wi-Fi network and ESP32 IP address. |
| Motors do not move | Check motor driver wiring and external motor power. |
| Connection interrupted | Check Wi-Fi stability and controller status. |
| Motor stops unexpectedly | Check communication and failsafe behavior. |

## Safety

- Test the system with the vehicle wheels raised during initial checks.
- Check wiring before powering the controller.
- Use an appropriate motor power supply.
- Keep the vehicle away from people and obstacles.
- The firmware includes an automatic failsafe stop when control packets are interrupted.

## Future Development

- Additional driving modes.
- Improved vehicle telemetry.
- Customizable control sensitivity.
- Enhanced user interface.
- Additional vehicle configurations.

## Developer

**Project:** NEXUS RC  
**Repository:** RC-Esp  
**Platform:** ESP32 + Flutter  
**Firmware:** PlatformIO  
**Mobile Application:** Flutter / Dart

GitHub: https://github.com/nuhhsfn

## License

This project is licensed under the MIT License. See the [LICENSE](LICENSE) file for details.

---

<p align="center">
  <strong>JANGKREK RC</strong><br>
  Built with ESP32, Flutter, and creativity.
</p>