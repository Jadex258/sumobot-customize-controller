import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:flutter_joystick/flutter_joystick.dart';
import 'package:provider/provider.dart';
import 'package:sumobot_app/providers/bluetooth_provider.dart';
import 'package:sumobot_app/providers/settings_provider.dart';
import 'package:sumobot_app/pages/settings_page.dart';

class JoystickControlPage extends StatefulWidget {
  const JoystickControlPage({super.key});

  @override
  State<JoystickControlPage> createState() => _JoystickControlPageState();
}

class _JoystickControlPageState extends State<JoystickControlPage> {
  String _lastCommand = 'S';
  DateTime _lastSendTime = DateTime.now();
  final int _throttleLimitMs = 150;

  double _baseSpeed = 255;
  final Set<String> _activePads = {};

  late BluetoothProvider _bluetoothProvider;
  bool _isIntentionalDisconnect = false;

  StreamSubscription<BluetoothConnectionState>? _connectionSubscription;

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeRight,
      DeviceOrientation.landscapeLeft,
    ]);

    _bluetoothProvider = context.read<BluetoothProvider>();

    if (_bluetoothProvider.connectedDevice != null) {
      _connectionSubscription = _bluetoothProvider.connectedDevice!.connectionState.listen((BluetoothConnectionState state) {
        if (state == BluetoothConnectionState.disconnected && mounted && !_isIntentionalDisconnect) {
          _handleUnexpectedDisconnect();
        }
      });
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final settings = context.read<SettingsProvider>();

        if (!settings.enableSpeedControls) {
          _bluetoothProvider.sendCommand('V255');
        } else {
          _bluetoothProvider.sendCommand('V${_baseSpeed.toInt()}');
        }
      }
    });
  }

  void _handleUnexpectedDisconnect() {
    _isIntentionalDisconnect = true;

    _bluetoothProvider.disconnect();

    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    }

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('ERR: CONNECTION LOST. SUMOBOT OFFLINE', style: TextStyle(fontFamily: 'PressStart2P', fontSize: 10)),
        backgroundColor: Colors.redAccent,
        duration: Duration(seconds: 3),
      ),
    );
  }

  @override
  void dispose() {
    _connectionSubscription?.cancel();

    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    super.dispose();
  }

  Future<bool> _showExitConfirmation(BuildContext context) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.black,
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: Color(0xFFFF5F1F), width: 2),
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Text('QUIT MISSION?', style: TextStyle(color: Color(0xFFFF5F1F), fontSize: 18), textAlign: TextAlign.center),
        content: const Text('DISCONNECTING FROM SUMOBOT...', style: TextStyle(color: Colors.white, fontSize: 10, height: 1.5), textAlign: TextAlign.center),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('CANCEL', style: TextStyle(color: Colors.white54, fontSize: 12))),
          ElevatedButton(onPressed: () => Navigator.pop(context, true), style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFF5F1F)), child: const Text('EXIT', style: TextStyle(fontSize: 12))),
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
    }
    else if (y < -0.4 && x < -0.4) {newCommand = 'FL';}
    else if (y < -0.4 && x > 0.4) {newCommand = 'FR';}
    else if (y > 0.4 && x < -0.4) {newCommand = 'BL';}
    else if (y > 0.4 && x > 0.4) {newCommand = 'BR';}
    else if (y.abs() > x.abs()) {
      newCommand = (y < 0) ? 'F' : 'B';
    } else {
      newCommand = (x < 0) ? 'L' : 'R';
    }

    bool isCommandChanged = newCommand != _lastCommand;
    bool isTimePassed = DateTime.now().difference(_lastSendTime).inMilliseconds > _throttleLimitMs;

    if (isCommandChanged && (isTimePassed || newCommand == 'S')) {
      setState(() { _lastCommand = newCommand; });
      _lastSendTime = DateTime.now();
      provider.sendCommand(newCommand);
    }
  }

  void _updateMovementState(String key, bool isPressed, BluetoothProvider provider) {
    setState(() {
      if (isPressed) {
        _activePads.add(key);
      } else {
        _activePads.remove(key);
      }

      String newCommand = 'S';

      if (_activePads.contains('F') && _activePads.contains('L')) {newCommand = 'FL';}
      else if (_activePads.contains('F') && _activePads.contains('R')) {newCommand = 'FR';}
      else if (_activePads.contains('B') && _activePads.contains('L')) {newCommand = 'BL';}
      else if (_activePads.contains('B') && _activePads.contains('R')) {newCommand = 'BR';}
      else if (_activePads.contains('F')) {newCommand = 'F';}
      else if (_activePads.contains('B')) {newCommand = 'B';}
      else if (_activePads.contains('L')) {newCommand = 'L';}
      else if (_activePads.contains('R')) {newCommand = 'R';}
      else {newCommand = 'S';}

      if (_lastCommand != newCommand) {
        _lastCommand = newCommand;
        provider.sendCommand(newCommand);
      }
    });
  }

  String _getVerboseMove(String cmd) {
    switch (cmd) {
      case 'F': return 'FORWARD';
      case 'B': return 'BACKWARD';
      case 'L': return 'LEFT';
      case 'R': return 'RIGHT';
      case 'FL': return 'FWD LEFT';
      case 'FR': return 'FWD RIGHT';
      case 'BL': return 'BACK LEFT';
      case 'BR': return 'BACK RIGHT';
      case 'S': return 'STANDBY';
      case '1': return '180 SPIN';
      case 'X': return 'RAMMING!';
      case 'C': return 'DANCE';
      default: return 'ACTIVE';
    }
  }

  Widget _buildTouchPadButton(String cmd, IconData icon, BluetoothProvider provider) {
    bool isPressed = _activePads.contains(cmd);

    return Listener(
      onPointerDown: (_) => _updateMovementState(cmd, true, provider),
      onPointerUp: (_) => _updateMovementState(cmd, false, provider),
      onPointerCancel: (_) => _updateMovementState(cmd, false, provider),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 50),
        width: 75, height: 75,
        decoration: BoxDecoration(
          color: isPressed ? const Color(0xFFFF5F1F) : const Color(0xFF1A1A1A),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFFF5F1F), width: isPressed ? 4 : 2),
          boxShadow: isPressed ? [const BoxShadow(color: Color(0xFFFF5F1F), blurRadius: 20, spreadRadius: 5)] : [],
        ),
        child: Icon(icon, size: 40, color: isPressed ? Colors.black : const Color(0xFFFF5F1F)),
      ),
    );
  }

  Widget _buildMovementZone(BluetoothProvider provider, SettingsProvider settings) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: settings.useJoystick
          ? Joystick(
        listener: (details) => _handleJoystickUpdate(details, provider),
        base: Container(
          width: 160, height: 160,
          decoration: BoxDecoration(
            shape: BoxShape.circle, color: const Color(0xFF1A1A1A),
            border: Border.all(color: const Color(0xFFFF5F1F), width: 2),
            boxShadow: [BoxShadow(color: const Color(0xFFFF5F1F).withValues(alpha: .2), blurRadius: 30, spreadRadius: 5)],
          ),
        ),
        stick: Container(
          width: 50, height: 50,
          decoration: const BoxDecoration(
            shape: BoxShape.circle, color: Color(0xFFFF5F1F),
            boxShadow: [BoxShadow(color: Color(0xFFFF5F1F), blurRadius: 20, spreadRadius: 5)],
          ),
        ),
      )
          : Padding(
        padding: const EdgeInsets.only(top: 60.0),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildTouchPadButton('L', Icons.arrow_back_ios_new, provider),
            const SizedBox(width: 25),
            _buildTouchPadButton('R', Icons.arrow_forward_ios, provider),
          ],
        ),
      ),
    );
  }

  Widget _buildCenterPanel(SettingsProvider settings, BluetoothProvider provider) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'MOVE: ${_getVerboseMove(_lastCommand)}',
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Color(0xFFFF5F1F), fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 2,
            shadows: [Shadow(color: Color(0xFFFF5F1F), blurRadius: 20)],
          ),
        ),
        const SizedBox(height: 10),
        Text(settings.useJoystick ? 'Drag to Move' : 'Press Pads to Move', style: const TextStyle(color: Colors.white54, fontSize: 8)),
        const SizedBox(height: 30),

        if (settings.enableSpeedControls) ...[
          const Text('BASE SPEED', style: TextStyle(color: Colors.white, fontSize: 10)),
          Slider(
            value: _baseSpeed,
            min: 0,
            max: 255,
            activeColor: const Color(0xFFFF5F1F),
            inactiveColor: Colors.white24,
            onChanged: (val) => setState(() => _baseSpeed = val),
            onChangeEnd: (val) => provider.sendCommand('V${val.toInt()}'),
          ),
          Text('${_baseSpeed.toInt()} PWM', style: const TextStyle(color: Color(0xFFFF5F1F), fontSize: 10)),
        ]
      ],
    );
  }

  Widget _buildActionZone(SettingsProvider settings, BluetoothProvider provider) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (settings.enableMacros) ...[
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildSingleMacroButton('180°', '1', provider),
                const SizedBox(height: 15),
                _buildSingleMacroButton('RAM', 'X', provider),
                const SizedBox(height: 15),
                _buildSingleMacroButton('🕺', 'C', provider, fontSize: 20),
              ],
            ),
            if (!settings.useJoystick) const SizedBox(width: 30),
          ],

          if (!settings.useJoystick)
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildTouchPadButton('F', Icons.keyboard_double_arrow_up, provider),
                const SizedBox(height: 15),
                _buildTouchPadButton('B', Icons.keyboard_double_arrow_down, provider),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildSingleMacroButton(String label, String cmd, BluetoothProvider provider, {int fontSize = 8}) {
    return GestureDetector(
      onTap: () {
        provider.sendCommand(cmd);
        setState(() => _lastCommand = cmd);
        Future.delayed(const Duration(seconds: 1), () {
          if (mounted) {
            setState(() {
              if (_activePads.isEmpty) {
                _lastCommand = 'S';
                provider.sendCommand('S');
              }
            });
          }
        });
      },
      child: Container(
        width: 50, height: 50,
        decoration: BoxDecoration(
          color: const Color(0xFF121212),
          border: Border.all(color: Colors.white54, width: 2),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Center(child: Text(label, style: TextStyle(color: Colors.white, fontSize: fontSize.toDouble()))),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.read<BluetoothProvider>();
    final settings = context.watch<SettingsProvider>();

    List<Widget> landscapeLayout = [
      Expanded(flex: 3, child: Center(child: _buildMovementZone(provider, settings))),
      Expanded(flex: 4, child: Center(child: _buildCenterPanel(settings, provider))),
      Expanded(flex: 3, child: Center(child: _buildActionZone(settings, provider))),
    ];

    if (settings.isLeftHanded) {
      landscapeLayout = [
        landscapeLayout[2],
        landscapeLayout[1],
        landscapeLayout[0],
      ];
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final shouldPop = await _showExitConfirmation(context);
        if (shouldPop && context.mounted) {
          _isIntentionalDisconnect = true;
          provider.disconnect();
          Navigator.pop(context);
        }
      },
      child: SafeArea(
        child: Scaffold(
          appBar: AppBar(
            title: Consumer<BluetoothProvider>(
              builder: (context, provider, child) => Text(
                provider.connectedDevice?.platformName ?? "UNKNOWN BOT",
                style: const TextStyle(fontFamily: 'PressStart2P', fontSize: 14, letterSpacing: 1),
              ),
            ),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: Color(0xFFFF5F1F)),
              onPressed: () async {
                if (await _showExitConfirmation(context) && context.mounted) {
                  _isIntentionalDisconnect = true;
                  provider.disconnect();
                  Navigator.pop(context);
                }
              },
            ),
            actions: [
              IconButton(
                icon: Icon(
                  settings.isLeftHanded ? Icons.swipe_left : Icons.swipe_right,
                  color: Colors.white,
                ),
                tooltip: 'Swap Controls',
                onPressed: () {
                  settings.toggleLeftHanded(!settings.isLeftHanded);
                  setState(() {
                    _activePads.clear();
                    _lastCommand = 'S';
                  });
                  provider.sendCommand('S');
                },
              ),
              IconButton(
                icon: Icon(
                    settings.useJoystick ? Icons.gamepad_outlined : Icons.sports_esports,
                    color: Colors.white
                ),
                tooltip: 'Toggle Joystick/HUD',
                onPressed: () {
                  settings.toggleJoystick(!settings.useJoystick);
                  setState(() {
                    _activePads.clear();
                    _lastCommand = 'S';
                  });
                  provider.sendCommand('S');
                },
              ),
              IconButton(
                icon: const Icon(Icons.settings, color: Colors.white),
                onPressed: () => Navigator.push(context, CupertinoPageRoute(builder: (_) => const SettingsPage())),
              ),
              const SizedBox(width: 10),
            ],
          ),
          body: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: landscapeLayout,
            ),
          ),
        ),
      ),
    );
  }
}