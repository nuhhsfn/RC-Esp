# NEXUS RC

**ESP32 Wi-Fi Remote Control System with Flutter Android Application**

NEXUS RC is an ESP32-based wireless remote control project designed to control an RC vehicle using an Android smartphone.

The project combines ESP32 firmware and a Flutter application to provide two control modes: Racing Mode and Bus Simulator Mode.

## Features

- Wi-Fi communication between Android and ESP32.
- Racing Mode for directional vehicle control.
- Bus Simulator Mode with throttle, steering, brake, and gear controls.
- Real-time vehicle commands.
- ESP32 connection status monitoring.
- Automatic motor stop when communication is lost (failsafe).

## Project Architecture

```text
NEXUS RC
│
├── ESP32-Firmware/
│   ├── src/
│   │   └── main.cpp
│   ├── include/
│   ├── lib/
│   ├── test/
│   └── platformio.ini
│
├── Flutter-App/
│   ├── android/
│   ├── ios/
│   ├── lib/
│   ├── test/
│   ├── assets/
│   ├── pubspec.yaml
│   └── pubspec.lock
│
├── README.md
├── LICENSE
└── .gitignore
```

## Hardware Requirements

- ESP32 DevKit V1 (ESP32-WROOM-32).
- L298N motor driver.
- Two DC motors.
- RC vehicle chassis.
- Suitable motor power supply.
- Android smartphone.

## Software Requirements

- Visual Studio Code.
- PlatformIO IDE.
- Flutter SDK.
- Dart SDK.
- Android SDK.
- Git.

## ESP32 Pin Configuration

| Component | ESP32 GPIO |
|---|---:|
| ENA | GPIO 25 |
| IN1 | GPIO 26 |
| IN2 | GPIO 27 |
| ENB | GPIO 18 |
| IN3 | GPIO 32 |
| IN4 | GPIO 33 |

## Communication

NEXUS RC uses a local Wi-Fi connection between the ESP32 and Android application.

| Configuration | Value |
|---|---|
| Wi-Fi SSID | NEXUS-RC |
| ESP32 IP | 192.168.4.1 |
| UDP Port | 4210 |
| HTTP Status | /status |
| Communication | Wi-Fi UDP + HTTP |

The ESP32 provides the wireless access point, while the Flutter application sends control commands and reads connection status.

## Installation

### 1. Clone Repository

```bash
git clone https://github.com/nuhhsfn/RC-Esp.git
```

### 2. ESP32 Firmware

1. Open the `ESP32-Firmware` folder in Visual Studio Code.
2. Install PlatformIO.
3. Open the project.
4. Connect the ESP32 board.
5. Build and upload the firmware.

### 3. Flutter Application

Open the `Flutter-App` directory and run:

```bash
flutter pub get
flutter run
```

## Download APK

Prebuilt Android APK files are published in the GitHub Releases section.

Visit:

https://github.com/nuhhsfn/RC-Esp/releases

Download the latest APK release and install it on an Android device.

## Safety Notes

- Check all motor connections before powering the system.
- Use an appropriate power supply for the motors.
- Connect ESP32 and motor-driver grounds together.
- Keep the vehicle wheels raised during initial testing.
- Test the emergency stop and communication failsafe.

## Project Information

- Project Name: NEXUS RC
- Version: 1.0.0
- Platform: ESP32 + Flutter
- Firmware Framework: Arduino
- Firmware Development: PlatformIO
- Mobile Application: Flutter
- License: MIT

## License

This project is licensed under the MIT License. See the `LICENSE` file for details.