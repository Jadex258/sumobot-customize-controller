import 'package:flutter/material.dart';
import 'package:flutter_joystick/flutter_joystick.dart';
import 'package:provider/provider.dart';
import 'package:sumobot_app/providers/bluetooth_provider.dart';

class JoystickControlPage extends StatefulWidget {
  const JoystickControlPage({super.key});

  @override
  State<JoystickControlPage> createState() => _JoystickControlPageState();
}

class _JoystickControlPageState extends State<JoystickControlPage> {
  String _lastCommand = 'S';
  DateTime _lastSendTime = DateTime.now();
  final int _throttleLimitMs = 150;

  bool _useJoystick = true;

  Future<bool> _showExitConfirmation(BuildContext context) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.black,
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: Color(0xFFFF5F1F), width: 2),
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Text(
          'QUIT MISSION?',
          style: TextStyle(color: Color(0xFFFF5F1F), fontSize: 18),
          textAlign: TextAlign.center,
        ),
        content: const Text(
          'DISCONNECTING FROM SUMOBOT...',
          style: TextStyle(color: Colors.white, fontSize: 10, height: 1.5),
          textAlign: TextAlign.center,
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('CANCEL', style: TextStyle(color: Colors.white54, fontSize: 12)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFF5F1F)),
            child: const Text('EXIT', style: TextStyle(fontSize: 12)),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  void _handleJoystickUpdate(StickDragDetails details, BluetoothProvider provider) {
    double x = details.x;
    double y = details.y;
    String newCommand = 'S';

    if (x.abs() < 0.3 && y.abs() < 0.3) {
      newCommand = 'S';
    } else if (y.abs() > x.abs()) {
      if (y < 0) {
        newCommand = 'F';
      } else {
        newCommand = 'B';
      }
    } else {
      if (x < 0) {
        newCommand = 'L';
      } else {
        newCommand = 'R';
      }
    }

    bool isCommandChanged = newCommand != _lastCommand;
    bool isTimePassed = DateTime.now().difference(_lastSendTime).inMilliseconds > _throttleLimitMs;
    bool isEmergencyStop = newCommand == 'S';

    if (isCommandChanged && (isTimePassed || isEmergencyStop)) {
      setState(() { _lastCommand = newCommand; });
      _lastSendTime = DateTime.now();
      provider.sendCommand(newCommand);
    }
  }

  void _sendDirectCommand(String cmd, BluetoothProvider provider) {
    if (_lastCommand != cmd) {
      setState(() { _lastCommand = cmd; });
      provider.sendCommand(cmd);
    }
  }

  String _getVerboseMove(String cmd) {
    switch (cmd) {
      case 'F': return 'FORWARD';
      case 'B': return 'BACKWARD';
      case 'L': return 'LEFT';
      case 'R': return 'RIGHT';
      case 'S': return 'STANDBY';
      default: return 'OFFLINE';
    }
  }


  Widget _buildHUD() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'MOVE: ${_getVerboseMove(_lastCommand)}',
          textAlign: TextAlign.center,
          style: const TextStyle(
              color: Color(0xFFFF5F1F),
              fontSize: 16,
              fontWeight: FontWeight.bold,
              letterSpacing: 2,
              shadows: [
                Shadow(color: Color(0xFFFF5F1F), blurRadius: 20)
              ]
          ),
        ),
        const SizedBox(height: 20),
        Text(
          _useJoystick ? 'Drag to Move.\nRelease to Stop.' : 'Press & Hold to Move.',
          style: const TextStyle(color: Colors.white54, fontSize: 10, height: 1.5),
          textAlign: TextAlign.center,
        )
      ],
    );
  }

  Widget _buildControls(BluetoothProvider provider) {
    if (_useJoystick) {
      return Joystick(
        listener: (details) => _handleJoystickUpdate(details, provider),
        base: Container(
          width: 200,
          height: 200,
          decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF1A1A1A),
              border: Border.all(color: const Color(0xFFFF5F1F), width: 2),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFFF5F1F).withValues(alpha: .2),
                  blurRadius: 40,
                  spreadRadius: 10,
                )
              ]
          ),
        ),
        stick: Container(
          width: 60,
          height: 60,
          decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Color(0xFFFF5F1F),
              boxShadow: [
                BoxShadow(
                  color: Color(0xFFFF5F1F),
                  blurRadius: 20,
                  spreadRadius: 5,
                )
              ]
          ),
        ),
      );
    } else {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildDirectionButton('F', Icons.arrow_drop_up, provider),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDirectionButton('L', Icons.arrow_left, provider),
              const SizedBox(width: 80),
              _buildDirectionButton('R', Icons.arrow_right, provider),
            ],
          ),
          _buildDirectionButton('B', Icons.arrow_drop_down, provider),
        ],
      );
    }
  }

  Widget _buildDirectionButton(String cmd, IconData icon, BluetoothProvider provider) {
    bool isPressed = _lastCommand == cmd;

    return GestureDetector(
      onTapDown: (_) => _sendDirectCommand(cmd, provider),
      onTapUp: (_) => _sendDirectCommand('S', provider),
      onTapCancel: () => _sendDirectCommand('S', provider),
      child: Container(
        margin: const EdgeInsets.all(8),
        width: 70,
        height: 70,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isPressed ? const Color(0xFFFF5F1F) : const Color(0xFF1A1A1A),
          border: Border.all(
              color: const Color(0xFFFF5F1F),
              width: isPressed ? 4 : 2
          ),
          boxShadow: isPressed ? [
            const BoxShadow(color: Color(0xFFFF5F1F), blurRadius: 20, spreadRadius: 5)
          ] : [],
        ),
        child: Icon(
          icon,
          size: 40,
          color: isPressed ? Colors.black : const Color(0xFFFF5F1F),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.read<BluetoothProvider>();

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final shouldPop = await _showExitConfirmation(context);
        if (shouldPop && context.mounted) {
          provider.disconnect();
          Navigator.pop(context);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Consumer<BluetoothProvider>(
            builder: (context, provider, child) {
              final deviceName = provider.connectedDevice?.platformName ?? "UNKNOWN BOT";
              return Text(
                deviceName,
                style: const TextStyle(
                  fontFamily: 'PressStart2P',
                  fontSize: 14,
                  letterSpacing: 1,
                ),
              );
            },
          ),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Color(0xFFFF5F1F)),
            onPressed: () async {
              final shouldPop = await _showExitConfirmation(context);
              if (shouldPop && context.mounted) {
                provider.disconnect();
                Navigator.pop(context);
              }
            },
          ),
          actions: [
            IconButton(
              icon: Icon(
                _useJoystick ? Icons.gamepad_outlined : Icons.sports_esports,
                color: Colors.white,
              ),
              tooltip: 'Toggle Control Mode',
              onPressed: () {
                setState(() {
                  _useJoystick = !_useJoystick;
                  _sendDirectCommand('S', provider);
                });
              },
            ),
            const SizedBox(width: 10),
          ],
        ),
        body: OrientationBuilder(
          builder: (context, orientation) {
            if (orientation == Orientation.portrait) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildHUD(),
                    const SizedBox(height: 60),
                    _buildControls(provider),
                  ],
                ),
              );
            } else {
              return Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Expanded(child: _buildHUD()),
                    Expanded(child: Center(child: _buildControls(provider))),
                  ],
                ),
              );
            }
          },
        ),
      ),
    );
  }
}