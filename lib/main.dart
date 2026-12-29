
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  runApp(const AutoRideApp());
}

class AutoRideApp extends StatelessWidget {
  const AutoRideApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Auto Ride Assistant V2',
      theme: ThemeData(
        brightness: Brightness.dark,
        colorSchemeSeed: Colors.green,
        useMaterial3: true,
      ),
      home: const Dashboard(),
    );
  }
}

class Dashboard extends StatefulWidget {
  const Dashboard({super.key});

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  static const channel = MethodChannel('auto_ride/native');

  bool ola = true;
  bool uber = true;
  bool rapido = true;

  double fare = 50;
  double pickup = 2;
  double drop = 15;

  bool connected = false;
  bool armed = false;
  bool locked = false;
  bool busy = false;

  String status = 'Waiting for notification service';
  Timer? timer;

  @override
  void initState() {
    super.initState();
    refresh(loadSettings: true);
    timer = Timer.periodic(
      const Duration(seconds: 2),
      (_) => refresh(),
    );
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  Future<void> refresh({bool loadSettings = false}) async {
    try {
      final data = await channel.invokeMapMethod<String, dynamic>(
        'getState',
      );

      if (!mounted || data == null) return;

      setState(() {
        connected = data['connected'] == true;
        armed = data['armed'] == true;
        locked = data['locked'] == true;
        status = data['status'] as String? ?? 'Waiting';

        if (loadSettings) {
          ola = data['ola'] == true;
          uber = data['uber'] == true;
          rapido = data['rapido'] == true;
          fare = (data['fare'] as num).toDouble();
          pickup = (data['pickup'] as num).toDouble();
          drop = (data['drop'] as num).toDouble();
        }
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          status = 'Native Android service unavailable';
        });
      }
    }
  }

  Map<String, dynamic> get settings => {
    'ola': ola,
    'uber': uber,
    'rapido': rapido,
    'fare': fare,
    'pickup': pickup,
    'drop': drop,
  };

  Future<void> command(String method) async {
    if (busy) return;

    setState(() => busy = true);

    try {
      await channel.invokeMethod(method, settings);
      await refresh();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> confirmArm() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Enable Auto Accept'),
        content: const Text(
          'Confirm that you have no active booking and that '
          'automatic acceptance is permitted by the enabled '
          'platforms. The assistant will attempt to accept '
          'one matching ride within 15 minutes.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Enable'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await command('arm');
    }
  }

  Future<void> confirmReset() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Release Booking Lock'),
        content: const Text(
          'Verify all driver apps. Continue only if there '
          'is no active or pending booking.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirmed'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await command('resetLock');
    }
  }

  @override
  Widget build(BuildContext context) {
    final editable = !armed && !busy;

    return Scaffold(
      appBar: AppBar(
        title: const Text('AUTO RIDE ASSISTANT V2'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: Icon(
                Icons.circle,
                color: connected
                    ? Colors.green
                    : Colors.orange,
              ),
              title: const Text('Notification Service'),
              subtitle: Text(
                connected ? 'Connected' : 'Disconnected',
              ),
            ),
          ),

          FilledButton(
            onPressed: busy
                ? null
                : () => command('openSettings'),
            child: const Text('ENABLE NOTIFICATION ACCESS'),
          ),

          const SizedBox(height: 16),

          Card(
            child: ListTile(
              leading: Icon(
                Icons.bolt,
                color: armed ? Colors.green : Colors.grey,
              ),
              title: const Text('AUTO ACCEPT'),
              subtitle: Text(
                locked
                    ? 'Booking verification required'
                    : armed
                        ? 'Armed for next matching ride'
                        : 'Disabled',
              ),
            ),
          ),

          FilledButton(
            onPressed: connected &&
                    !armed &&
                    !locked &&
                    !busy
                ? confirmArm
                : null,
            child: const Text('ENABLE AUTO ACCEPT'),
          ),

          OutlinedButton(
            onPressed: busy
                ? null
                : () => command('stop'),
            child: const Text('STOP AUTO ACCEPT'),
          ),

          if (locked)
            OutlinedButton(
              onPressed: busy ? null : confirmReset,
              child: const Text('RELEASE BOOKING LOCK'),
            ),

          const SizedBox(height: 16),

          const Text(
            'RIDE PLATFORMS',
            style: TextStyle(fontSize: 18),
          ),

          SwitchListTile(
            title: const Text('OLA'),
            value: ola,
            onChanged: editable
                ? (v) => setState(() => ola = v)
                : null,
          ),

          SwitchListTile(
            title: const Text('UBER'),
            value: uber,
            onChanged: editable
                ? (v) => setState(() => uber = v)
                : null,
          ),

          SwitchListTile(
            title: const Text('RAPIDO'),
            value: rapido,
            onChanged: editable
                ? (v) => setState(() => rapido = v)
                : null,
          ),

          const SizedBox(height: 16),

          Text('Minimum Fare: ₹${fare.round()}'),

          Slider(
            value: fare,
            min: 20,
            max: 1000,
            onChanged: editable
                ? (v) => setState(() => fare = v.roundToDouble())
                : null,
          ),

          Text('Maximum Pickup: ${pickup.toStringAsFixed(1)} KM'),

          Slider(
            value: pickup,
            min: 0.5,
            max: 20,
            divisions: 39,
            onChanged: editable
                ? (v) => setState(() => pickup = v)
                : null,
          ),

          Text('Maximum Trip: ${drop.toStringAsFixed(1)} KM'),

          Slider(
            value: drop,
            min: 1,
            max: 50,
            divisions: 49,
            onChanged: editable
                ? (v) => setState(() => drop = v)
                : null,
          ),

          FilledButton.tonal(
            onPressed: editable
                ? () => command('save')
                : null,
            child: const Text('SAVE FILTERS'),
          ),

          const SizedBox(height: 20),

          const Text(
            'LATEST RIDE STATUS',
            style: TextStyle(fontSize: 18),
          ),

          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(status),
            ),
          ),
        ],
      ),
    );
  }
}
