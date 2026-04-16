# Sumobot Controller App

A mobile application built with Flutter to control a custom Sumobot using a Bluetooth Low Energy (BLE) connection.

## Overview

This application serves as the primary controller for a BLE-enabled Sumobot. It provides a user interface for discovering nearby devices, pairing with the robot, and navigating the robot using a virtual joystick interface.

## Key Features

* **Device Discovery:** Scans for and lists nearby BLE devices.
* **BLE Connectivity:** Robust connection handling to pair the mobile device with the Sumobot's BLE module.
* **Joystick Control:** A digital joystick for precise, omnidirectional movement control.
* **State Management:** Uses the Provider package to reactively manage Bluetooth states and connectivity.
* **Visual Feedback:** Integrated Lottie animations for scanning and connecting statuses.

## Tech Stack

* **Framework:** Flutter (Dart)
* **Bluetooth:** flutter_blue_plus
* **State Management:** provider
* **Permissions:** permission_handler
* **Controls:** flutter_joystick
* **Animations:** lottie

## Project Structure

* `lib/pages/device_discovery_page.dart`: Handles BLE scanning and device selection.
* `lib/pages/joystick_page.dart`: Provides the controller UI for driving the Sumobot.
* `lib/providers/bluetooth_provider.dart`: Global state manager for BLE connections and data transmission.

## Getting Started

### Prerequisites

Ensure you have the following installed before proceeding:
* Flutter SDK 
* Android Studio or Xcode
* A physical Android or iOS device (Bluetooth is not fully supported on standard emulators)

### Installation

1. Navigate to the project directory and fetch dependencies:
   ```bash
   flutter pub get
   ```

2. Ensure your physical device is connected via USB or wireless debugging, then run the app:
   ```bash
   flutter run
   ```

### Notes on Permissions

This app requires Location and Bluetooth permissions to scan for and connect to BLE devices. Ensure these permissions are granted when prompted on the first launch.

