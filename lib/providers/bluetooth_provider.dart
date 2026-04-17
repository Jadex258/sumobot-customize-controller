import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

class BluetoothProvider extends ChangeNotifier {
  bool isReady = false;
  bool isScanning = false;

  List<ScanResult> scanResults = [];
  BluetoothDevice? connectedDevice;
  BluetoothCharacteristic? rxCharacteristic;

  final String serviceUuid = "6e400001-b5a3-f393-e0a9-e50e24dcca9e";
  final String rxCharacteristicUuid = "6e400002-b5a3-f393-e0a9-e50e24dcca9e";

  StreamSubscription<List<ScanResult>>? _scanSubscription;

  void setReady(bool ready) {
    isReady = ready;
    notifyListeners();
  }

  void startScan() async {
    if (isScanning) return;

    scanResults.clear();
    isScanning = true;
    notifyListeners();

    _scanSubscription = FlutterBluePlus.scanResults.listen((results) {
      scanResults = results;
      notifyListeners();
    });

    await FlutterBluePlus.startScan(timeout: const Duration(seconds: 10));

    await Future.delayed(const Duration(seconds: 10));
    isScanning = false;
    notifyListeners();
  }

  Future<void> stopScan() async {
    await FlutterBluePlus.stopScan();
    isScanning = false;
    notifyListeners();
  }

  Future<void> connectToDevice(BluetoothDevice device) async {
    try {
      await stopScan();
      await device.connect(license: License.free);
      connectedDevice = device;
      notifyListeners();
      await _discoverServices(device);
    } catch (e) {
      debugPrint("Connection failed: \$e");
    }
  }

  Future<void> sendCommand(String command) async {
    if (rxCharacteristic == null) {
      debugPrint("Cannot send command: No RX characteristic found.");
      return;
    }

    try {
      List<int> bytes = command.codeUnits;

      await rxCharacteristic?.write(bytes, withoutResponse: false);
      debugPrint("Sent to ESP32: $command");
    } catch (e) {
      debugPrint("Failed to send command: $e");
    }
  }

  void disconnect() async {
    if (connectedDevice != null) {
      await connectedDevice?.disconnect();
      connectedDevice = null;
      rxCharacteristic = null;
      notifyListeners();
    }
  }

  Future<void> _discoverServices(BluetoothDevice device) async {
    List<BluetoothService> services = await device.discoverServices();

    for (var service in services) {
      if (service.uuid.toString().toLowerCase() == serviceUuid) {

        for (var characteristic in service.characteristics) {
          if (characteristic.uuid.toString().toLowerCase() == rxCharacteristicUuid) {
            rxCharacteristic = characteristic;
            debugPrint("TARGET LOCKED: Found RX Characteristic!");
            notifyListeners();
            return;
          }
        }
      }
    }
  }

  @override
  void dispose() {
    _scanSubscription?.cancel();
    super.dispose();
  }
}