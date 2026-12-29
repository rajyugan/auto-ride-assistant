
import 'package:flutter/material.dart';

void main() {
  runApp(const AutoRideApp());
}

class AutoRideApp extends StatelessWidget {
  const AutoRideApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Auto Ride Assistant',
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
  bool ola = true;
  bool uber = true;
  bool rapido = true;
  bool voice = true;

  double fare = 100;
  double distance = 5;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AUTO RIDE ASSISTANT'),
        backgroundColor: Colors.green.shade900,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Driver Dashboard',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 15),

          const Card(
            child: ListTile(
              leading: Icon(
                Icons.circle,
                color: Colors.orange,
              ),
              title: Text('Notification Service'),
              subtitle: Text('Integration pending'),
            ),
          ),

          const SizedBox(height: 15),

          const Text(
            'RIDE PLATFORMS',
            style: TextStyle(fontSize: 18),
          ),

          Card(
            child: SwitchListTile(
              title: const Text('OLA'),
              value: ola,
              onChanged: (v) {
                setState(() => ola = v);
              },
            ),
          ),

          Card(
            child: SwitchListTile(
              title: const Text('UBER'),
              value: uber,
              onChanged: (v) {
                setState(() => uber = v);
              },
            ),
          ),

          Card(
            child: SwitchListTile(
              title: const Text('RAPIDO'),
              value: rapido,
              onChanged: (v) {
                setState(() => rapido = v);
              },
            ),
          ),

          const SizedBox(height: 20),

          const Text(
            'RIDE FILTER SETTINGS',
            style: TextStyle(fontSize: 18),
          ),

          Text('Minimum Fare: ₹${fare.round()}'),

          Slider(
            value: fare,
            min: 20,
            max: 1000,
            divisions: 98,
            onChanged: (v) {
              setState(() => fare = v);
            },
          ),

          Text(
            'Maximum Pickup: '
            '${distance.toStringAsFixed(1)} KM',
          ),

          Slider(
            value: distance,
            min: 1,
            max: 20,
            divisions: 38,
            onChanged: (v) {
              setState(() => distance = v);
            },
          ),

          Card(
            child: SwitchListTile(
              title: const Text('Voice Alerts'),
              value: voice,
              onChanged: (v) {
                setState(() => voice = v);
              },
            ),
          ),

          const SizedBox(height: 20),

          const Text(
            'INCOMING RIDE REQUESTS',
            style: TextStyle(fontSize: 18),
          ),

          const Card(
            child: Padding(
              padding: EdgeInsets.all(25),
              child: Column(
                children: [
                  Icon(
                    Icons.notifications_none,
                    size: 45,
                  ),
                  SizedBox(height: 10),
                  Text('Waiting for ride requests'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
