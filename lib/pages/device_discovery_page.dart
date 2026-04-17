import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:lottie/lottie.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:sumobot_app/providers/bluetooth_provider.dart';
import 'joystick_page.dart';

class DeviceDiscoveryPage extends StatelessWidget {
  const DeviceDiscoveryPage({super.key});

  IconData _getDeviceIcon(String name) {
    final cleanName = name.toLowerCase();

    if (cleanName.contains('sumobot')) return Icons.smart_toy;
    if (cleanName.contains('watch')) return Icons.watch;
    if (cleanName.contains('tv')) return Icons.tv;
    if (cleanName.contains('headphone') || cleanName.contains('audio')) return Icons.headphones;
    if (cleanName.contains('phone')) return Icons.smartphone;
    if (cleanName.contains('laptop') || cleanName.contains('pc')) return Icons.laptop;
    if (cleanName.contains('keyboard')) return Icons.keyboard;

    return Icons.bluetooth;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Find your SumoBot', style: TextStyle(fontFamily: 'PressStart2P', fontSize: 10)),
        actions: [
          Consumer<BluetoothProvider>(
            builder: (context, provider, child) {
              return IconButton(
                icon: Icon(
                  provider.isScanning ? Icons.stop_circle_outlined : Icons.radar_outlined,
                  color: const Color(0xFFFF5F1F),
                  size: 30,
                ),
                onPressed: provider.isScanning
                    ? provider.stopScan
                    : () async {
                  if (Platform.isAndroid) {
                    Map<Permission, PermissionStatus> statuses = await [
                      Permission.bluetoothScan,
                      Permission.bluetoothConnect,
                      Permission.locationWhenInUse,
                    ].request();

                    if (statuses[Permission.bluetoothScan]?.isDenied == true ||
                        statuses[Permission.bluetoothConnect]?.isDenied == true) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).hideCurrentSnackBar();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('ERR: BLUETOOTH PERMISSION DENIED', style: TextStyle(fontFamily: 'PressStart2P', fontSize: 10)),
                            backgroundColor: Colors.redAccent,
                            duration: Duration(seconds: 3),
                          ),
                        );
                      }
                      return;
                    }

                    ServiceStatus locationStatus = await Permission.locationWhenInUse.serviceStatus;
                    if (locationStatus == ServiceStatus.disabled) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).hideCurrentSnackBar();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('ERR: GPS/LOCATION IS OFFLINE, PLEASE TURN ON', style: TextStyle(fontFamily: 'PressStart2P', fontSize: 10)),
                            backgroundColor: Colors.redAccent,
                            duration: Duration(seconds: 3),
                          ),
                        );
                      }
                      return;
                    }
                  }

                  final state = await FlutterBluePlus.adapterState.firstWhere(
                        (s) => s != BluetoothAdapterState.unknown,
                    orElse: () => BluetoothAdapterState.unknown,
                  );

                  if (state != BluetoothAdapterState.on) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).hideCurrentSnackBar();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('ERR: BLUETOOTH RADIO IS OFFLINE', style: TextStyle(fontFamily: 'PressStart2P', fontSize: 10)),
                          backgroundColor: Colors.redAccent,
                          duration: Duration(seconds: 3),
                        ),
                      );
                    }

                    if (Platform.isAndroid) {
                      try {
                        await FlutterBluePlus.turnOn();
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).hideCurrentSnackBar();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('ERR: PERMISSION DENIED. ENABLE MANUALLY IN SETTINGS.', style: TextStyle(fontFamily: 'PressStart2P', fontSize: 10)),
                              backgroundColor: Colors.redAccent,
                              duration: Duration(seconds: 3),
                            ),
                          );
                        }
                      }
                    }
                    return;
                  }

                  // Everything is good, start scanning!
                  provider.startScan();
                },
              );
            },
          )
        ],
      ),
      body: Consumer<BluetoothProvider>(
        builder: (context, provider, child) {
          if (provider.isScanning && provider.scanResults.isEmpty) {
            return Center(
              child: Lottie.asset('assets/animations/scanning.json', width: 250, height: 250),
            );
          }

          if (provider.scanResults.isEmpty) {
            return Padding(
              padding: const EdgeInsets.all(16.0),
              child: const Center(
                child: Text(
                  "Tap the Radar Icon to find SumoBot",
                  style: TextStyle(color: Colors.white54, fontSize: 12, letterSpacing: 1.5),
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          return ListView.builder(
            itemCount: provider.scanResults.length,
            itemBuilder: (context, index) {
              final result = provider.scanResults[index];
              final deviceName = result.device.platformName.isNotEmpty
                  ? result.device.platformName
                  : "Unknown Device";

              final isSumoBot = deviceName.toLowerCase().contains("p-erd");

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                color: const Color(0xFF1A1A1A),
                shape: RoundedRectangleBorder(
                  side: BorderSide(
                    color: isSumoBot ? const Color(0xFFFF5F1F) : Colors.transparent,
                    width: isSumoBot ? 2 : 0,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ListTile(
                  leading: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isSumoBot ? const Color(0xFFFF5F1F).withValues(alpha: 0.1) : Colors.transparent,
                    ),
                    child: Icon(
                      _getDeviceIcon(deviceName),
                      color: isSumoBot ? const Color(0xFFFF5F1F) : Colors.white30,
                      size: 22,
                    ),
                  ),
                  title: Text(
                    deviceName,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isSumoBot ? Colors.white : Colors.white54,
                      fontWeight: isSumoBot ? FontWeight.bold : FontWeight.normal,
                      fontSize: 12,
                    ),
                  ),
                  subtitle: Text(
                    result.device.remoteId.toString(),
                    style: const TextStyle(color: Colors.white30, fontSize: 10),
                  ),
                  trailing: isSumoBot
                      ? const Text(
                      "CONNECT",
                      style: TextStyle(color: Color(0xFFFF5F1F), fontWeight: FontWeight.bold)
                  )
                      : null,
                  onTap: () async {
                    ScaffoldMessenger.of(context).hideCurrentSnackBar();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Connecting to $deviceName...', style: TextStyle(fontSize: 12),),
                        backgroundColor: const Color(0xFFFF5F1F),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                    await provider.connectToDevice(result.device);
                    if (provider.rxCharacteristic == null) {
                      provider.disconnect();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).hideCurrentSnackBar();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('ERR: NOT A SUMO BOT', style: TextStyle(fontFamily: 'PressStart2P', fontSize: 12)),
                            backgroundColor: Colors.redAccent,
                          ),
                        );
                      }
                      return;
                    }
                    await provider.sendCommand("P-ERD");
                    await Future.delayed(const Duration(milliseconds: 200));
                    if (context.mounted) {
                      Navigator.push(
                        context,
                        CupertinoPageRoute(builder: (_) => const JoystickControlPage()),
                      );
                    }
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}