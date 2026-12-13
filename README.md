# RC-Esp | NEXUS RC

**ESP32 Wi-Fi Remote Control System with Flutter Android Application**

NEXUS RC is an ESP32-based wireless remote control system designed to control an RC vehicle using an Android smartphone.

The project integrates ESP32 firmware with a Flutter-based Android application, allowing users to control vehicle movement through a local Wi-Fi connection.

NEXUS RC provides two control modes: Racing Mode and Bus Simulator Mode, offering different driving experiences through a single mobile application.

---

## Table of Contents

- [Project Overview](#project-overview)
- [Features](#features)
- [System Architecture](#system-architecture)
- [Hardware Requirements](#hardware-requirements)
- [Pin Configuration](#pin-configuration)
- [Communication System](#communication-system)
- [Project Structure](#project-structure)
- [Getting Started](#getting-started)
- [ESP32 Firmware Installation](#esp32-firmware-installation)
- [Flutter Application Installation](#flutter-application-installation)
- [How to Use](#how-to-use)
- [Download APK](#download-apk)
- [Troubleshooting](#troubleshooting)
- [Safety Information](#safety-information)
- [Future Development](#future-development)
- [License](#license)

---

## Project Overview

RC-Esp is a wireless remote control platform built around the ESP32 microcontroller.

The ESP32 acts as a Wi-Fi Access Point, allowing an Android smartphone to connect directly to the vehicle without requiring an external Wi-Fi router.

The Flutter application sends movement commands to the ESP32, while the firmware processes these commands and controls the DC motors through an L298N motor driver.

### Project Information

| Information | Details |
|---|---|
| Project Name | NEXUS RC |
| Repository | RC-Esp |
| Version | 1.0.0 |
| Microcontroller | ESP32-WROOM-32 |
| Motor Driver | L298N |
| Mobile Platform | Android |
| Mobile Framework | Flutter |
| Programming Language | C++ / Dart |
| Firmware Framework | Arduino |
| Firmware Development | PlatformIO |
| Communication | Wi-Fi, UDP, HTTP |

---

## Features

### 1. Racing Mode

Racing Mode provides directional control for an RC vehicle.

Features include:

- Forward movement
- Backward movement
- Left steering
- Right steering
- Forward-left movement
- Forward-right movement
- Backward-left movement
- Backward-right movement
- Stop command
- Speed control

### 2. Bus Simulator Mode

Bus Simulator Mode provides a driving interface inspired by bus simulation games.

Features include:

- Throttle control
- Steering control
- Brake control
- Gear selection
- Forward and reverse movement
- Neutral gear
- Variable motor speed
- Differential motor control

### 3. Wi-Fi Connectivity

- ESP32 operates as a Wi-Fi Access Point.
- Direct smartphone-to-ESP32 connection.
- UDP communication for control commands.
- HTTP endpoint for connection status.
- No external Wi-Fi router required for the local connection.

### 4. Connection Monitoring

The application communicates with the ESP32 to retrieve system status.

Available status information includes:

- ESP32 connection status
- PWM readiness
- Motor A value
- Motor B value
- Throttle value
- Steering value
- Brake value
- Current gear
- Current command

### 5. Safety Failsafe

The firmware includes a communication timeout mechanism.

When control commands are no longer received within the configured timeout, the motor outputs are stopped.

---

## System Architecture

The project consists of three main components:

1. Flutter Android Application
2. ESP32 Controller
3. L298N Motor Driver and DC Motors

### System Communication

```text
+---------------------------+
|      Android Phone        |
|                           |
|      NEXUS RC App         |
|        Flutter            |
+-------------+-------------+
              |
              | Wi-Fi
              |
              | UDP Commands
              | HTTP Status
              |
+-------------v-------------+
|          ESP32            |
|                           |
|      Command Processing   |
|      PWM Motor Control    |
|      Failsafe System       |
+-------------+-------------+
              |
              | GPIO / PWM
              |
+-------------v-------------+
|          L298N            |
|       Motor Driver        |
+-------------+-------------+
              |
        +-----+-----+
        |           |
        v           v
     Motor A     Motor B
```

---

## Hardware Requirements

| Component | Quantity |
|---|---:|
| ESP32 DevKit V1 | 1 |
| L298N Motor Driver | 1 |
| DC Motors | 2 |
| RC Vehicle Chassis | 1 |
| Motor Power Supply | 1 |
| Android Smartphone | 1 |

Additional wiring and mounting materials may be required.

---

## Pin Configuration

The following configuration is used by the ESP32 firmware.

| L298N Pin | ESP32 GPIO |
|---|---:|
| ENA | GPIO 25 |
| IN1 | GPIO 26 |
| IN2 | GPIO 27 |
| ENB | GPIO 18 |
| IN3 | GPIO 32 |
| IN4 | GPIO 33 |

### Motor Connections

| L298N Output | Connection |
|---|---|
| OUT1 | Motor A |
| OUT2 | Motor A |
| OUT3 | Motor B |
| OUT4 | Motor B |

**Important:** ESP32 GND and L298N GND must share a common ground.

Do not power the motors directly from the ESP32 3.3V output.

---

## Communication System

NEXUS RC uses a local Wi-Fi network created by the ESP32.

### Wi-Fi Configuration

| Configuration | Value |
|---|---|
| SSID | NEXUS-RC |
| Password | nexus123 (default demonstration configuration) |
| ESP32 IP Address | 192.168.4.1 |
| UDP Port | 4210 |
| HTTP Endpoint | /status |

Change the default Wi-Fi password before distributing a public firmware build.

### Racing Mode Protocol

Racing Mode uses command packets with the following format:

```text
C,<COMMAND>
```

Supported commands:

| Command | Function |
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

### Bus Simulator Protocol

Bus Simulator Mode uses the following packet format:

```text
D,<THROTTLE>,<STEERING>,<BRAKE>,<GEAR>
```

Parameter descriptions:

| Parameter | Range | Description |
|---|---|---|
| Throttle | 0–255 | Motor acceleration |
| Steering | -100 to 100 | Steering direction |
| Brake | 0–255 | Brake input |
| Gear | -1 to 3 | Gear selection |

Gear configuration:

| Gear | Function |
|---|---|
| -1 | Reverse |
| 0 | Neutral |
| 1 | Forward |
| 2 | Forward |
| 3 | Forward |

### HTTP Status

The ESP32 provides an HTTP status endpoint:

```text
http://192.168.4.1/status
```

The endpoint provides information about the controller and motor status.

---

## Project Structure

```text
RC-Esp/
│
├── ESP32-Firmware/
│   ├── src/
│   │   └── main.cpp
│   ├── include/
│   ├── lib/
│   ├── test/
│   ├── platformio.ini
│   └── .gitignore
│
├── Flutter-App/
│   ├── android/
│   ├── ios/
│   ├── lib/
│   ├── test/
│   ├── assets/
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

### Directory Description

| Directory | Description |
|---|---|
| ESP32-Firmware | ESP32 firmware project |
| ESP32-Firmware/src | Firmware source code |
| Flutter-App | Flutter mobile application |
| Flutter-App/lib | Dart application source code |
| Flutter-App/android | Android platform configuration |
| Flutter-App/assets | Application assets |
| assets | Repository documentation assets |

---

## Getting Started

### Requirements

Install the following development tools:

- Visual Studio Code
- PlatformIO IDE Extension
- Flutter SDK
- Dart SDK
- Android SDK
- Git

### Clone Repository

```bash
git clone https://github.com/nuhhsfn/RC-Esp.git
```

Navigate to the project directory:

```bash
cd RC-Esp
```

---

## ESP32 Firmware Installation

### 1. Open Firmware Project

Open the following directory in Visual Studio Code:

```text
ESP32-Firmware/
```

### 2. Configure PlatformIO

Make sure PlatformIO is installed.

Check that the project configuration file exists:

```text
platformio.ini
```

### 3. Build Firmware

Use the PlatformIO Build command.

### 4. Upload Firmware

Connect the ESP32 board through USB and use the PlatformIO Upload command.

---

## Flutter Application Installation

### 1. Open Flutter Project

Open:

```text
Flutter-App/
```

### 2. Install Dependencies

Run:

```bash
flutter pub get
```

### 3. Run Application

Connect an Android smartphone and execute:

```bash
flutter run
```

### 4. Build Release APK

To generate a release APK:

```bash
flutter clean
flutter pub get
flutter build apk --release
```

APK output:

```text
build/app/outputs/flutter-apk/app-release.apk
```

---

## How to Use

### Step 1: Power On

Power the ESP32 and motor driver using their appropriate power supplies.

### Step 2: Connect to Wi-Fi

Open Android Wi-Fi settings.

Connect to:

```text
NEXUS-RC
```

### Step 3: Open Application

Launch the NEXUS RC application.

### Step 4: Connect

Wait for the application to establish communication with the ESP32.

### Step 5: Select Control Mode

Choose one of the available modes:

- Racing Mode
- Bus Simulator Mode

### Step 6: Control Vehicle

Use the available controls to operate the vehicle.

---

## Download APK

Prebuilt Android application packages are distributed through GitHub Releases.

**Download the latest version:**

https://github.com/nuhhsfn/RC-Esp/releases

### Installation

1. Download the APK release.
2. Transfer it to an Android device if necessary.
3. Open the APK file.
4. Allow installation from that source when Android requests permission.
5. Complete the installation.
6. Open NEXUS RC.

---

## Troubleshooting

### ESP32 Wi-Fi Not Appearing

- Check the ESP32 power supply.
- Verify that firmware upload completed successfully.
- Restart the ESP32.

### Application Cannot Connect

- Check that the phone is connected to the NEXUS-RC Wi-Fi network.
- Verify the ESP32 IP address.
- Check the UDP port configuration.
- Check Android Wi-Fi network permissions.

### Motors Do Not Move

- Check the motor-driver wiring.
- Check the motor power supply.
- Verify the GPIO configuration.
- Check the ESP32 and L298N common ground.

### Flutter Dependencies Error

Run:

```bash
flutter clean
flutter pub get
```

---

## Safety Information

- Check all electrical connections before powering the system.
- Use a suitable power supply for the motors.
- Keep ESP32 and motor-driver grounds connected.
- Raise the vehicle wheels during initial testing.
- Keep hands away from moving mechanical parts.
- Verify the failsafe function before normal operation.
- Disconnect power before changing wiring.

---

## Future Development

Potential future improvements:

- Additional driving modes.
- Improved connection stability.
- Customizable vehicle controls.
- Additional vehicle telemetry.
- Improved user interface.
- More configuration options.

---

## License

This project is licensed under the MIT License.

See the [LICENSE](LICENSE) file for details.

---

## Author & Project

**Project:** RC-Esp / NEXUS RC  
**Platform:** ESP32 and Flutter  
**Repository:** https://github.com/nuhhsfn/RC-Esp

Developed as an ESP32-based wireless RC control project.