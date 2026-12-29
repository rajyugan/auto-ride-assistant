
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

void main() {
  runApp(const MaterialApp(
    debugShowCheckedModeBanner: false,
    home: RideScanner(),
  ));
}

class RideScanner extends StatefulWidget {
  const RideScanner({super.key});

  @override
  State<RideScanner> createState() => _RideScannerState();
}

class _RideScannerState extends State<RideScanner> {

  List<Map<String, double>> orders = [];
  bool busy = false;
  String status = 'Select a ride screenshot';

  List<Map<String, double>> parseOrders(String text) {

    final farePattern = RegExp(
      r'^\s*(?:₹|Rs\.?|INR)\s*(\d+(?:\.\d+)?)\s*$',
      caseSensitive: false,
    );

    final kmPattern = RegExp(
      r'^\s*[•●↓]?\s*(\d+(?:\.\d+)?)\s*km\s*$',
      caseSensitive: false,
    );

    final result = <Map<String, double>>[];

    double? fare;
    final distances = <double>[];

    void finishOrder() {
      final amount = fare;

      if (amount != null && distances.length == 2) {
        result.add({
          'fare': amount,
          'pickup': distances[0],
          'trip': distances[1],
        });
      }

      fare = null;
      distances.clear();
    }

    for (final line in text.split('\n')) {

      final fareMatch = farePattern.firstMatch(line);

      if (fareMatch != null) {
        finishOrder();
        fare = double.tryParse(fareMatch.group(1)!);
        continue;
      }

      final kmMatch = kmPattern.firstMatch(line);

      if (fare != null && kmMatch != null) {
        final km = double.tryParse(kmMatch.group(1)!);

        if (km != null) {
          distances.add(km);
        }
      }
    }

    finishOrder();

    return result;
  }

  Future<void> scanImage() async {

    setState(() {
      busy = true;
      status = 'Selecting screenshot...';
    });

    TextRecognizer? recognizer;

    try {
      final image = await ImagePicker().pickImage(
        source: ImageSource.gallery,
      );

      if (image == null) {
        if (mounted) {
          setState(() => status = 'Selection cancelled');
        }
        return;
      }

      recognizer = TextRecognizer(
        script: TextRecognitionScript.latin,
      );

      final input = InputImage.fromFilePath(image.path);
      final result = await recognizer.processImage(input);

      final lines = result.blocks
          .expand((block) => block.lines)
          .toList();

      lines.sort((a, b) {
        final vertical = a.boundingBox.top.compareTo(
          b.boundingBox.top,
        );

        return vertical != 0
            ? vertical
            : a.boundingBox.left.compareTo(
                b.boundingBox.left,
              );
      });

      final text = lines.map((line) => line.text).join('\n');
      final detected = parseOrders(text);

      if (!mounted) return;

      setState(() {
        orders = detected;
        status = detected.isEmpty
            ? 'Unable to identify complete ride details'
            : '${detected.length} candidate orders detected';
      });

    } catch (_) {

      if (mounted) {
        setState(() {
          status = 'Screenshot recognition failed';
        });
      }

    } finally {

      if (recognizer != null) {
        await recognizer.close();
      }

      if (mounted) {
        setState(() => busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      backgroundColor: const Color(0xFF101820),

      appBar: AppBar(
        title: const Text('V3 - Ride Screen Scanner'),
      ),

      body: ListView(
        padding: const EdgeInsets.all(16),

        children: [

          FilledButton(
            onPressed: busy ? null : scanImage,
            child: const Text('SELECT SCREENSHOT'),
          ),

          const SizedBox(height: 12),

          OutlinedButton(
            onPressed: busy ? null : () {
              setState(() {
                orders = parseOrders(
                  '₹240\n0.1 km\n14 km\n'
                  '₹170\n2.1 km\n14 km',
                );
                status = 'Sample test completed';
              });
            },
            child: const Text('TEST SAMPLE ORDERS'),
          ),

          const SizedBox(height: 20),

          Text(
            status,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
            ),
          ),

          const SizedBox(height: 16),

          for (final order in orders)
            Card(
              child: ListTile(
                title: Text('Fare: ₹${order['fare']}'),
                subtitle: Text(
                  "Pickup: ${order['pickup']} km\n"
                  "Trip: ${order['trip']} km",
                ),
                trailing: Text(
                  order['fare']! >= 50 &&
                  order['pickup']! <= 2 &&
                  order['trip']! <= 15
                    ? 'MATCH'
                    : 'NO MATCH',
                  style: TextStyle(
                    color: order['fare']! >= 50 &&
                           order['pickup']! <= 2 &&
                           order['trip']! <= 15
                        ? Colors.green
                        : Colors.red,
                  ),
                ),
              ),
            ),

          const Text(
            'Verify detected details against screenshot.',
            style: TextStyle(color: Colors.white70),
          ),
        ],
      ),
    );
  }
}
