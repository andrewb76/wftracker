import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wifi_scan/wifi_scan.dart';
import '../services/scanner_service.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(title: const Text('Wi-Fi Scanner')),
        body: const WiFiScanScreen(),
      ),
    );
  }
}

class WiFiScanScreen extends StatefulWidget {
  const WiFiScanScreen({super.key});

  @override
  State<WiFiScanScreen> createState() => _WiFiScanScreenState();
}

class _WiFiScanScreenState extends State<WiFiScanScreen> {
  final WifiScannerService _scannerService = WifiScannerService();
  String _status = 'idle';
  List<WiFiAccessPoint> _accessPoints = [];

  @override
  void initState() {
    super.initState();
    
    // Подписываемся на поток статуса
    _scannerService.statusStream.listen((status) {
      setState(() {
        _status = status;
      });
    });
    
    // Подписываемся на поток данных
    _scannerService.dataStream.listen((data) {
      setState(() {
        _accessPoints = data;
      });
    });
  }

  @override
  void dispose() {
    _scannerService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Виджет статуса
            StatusWidget(status: _status),
            
            const SizedBox(height: 20),
            
            // Виджет данных
            AccessPointsList(accessPoints: _accessPoints),
            
            const SizedBox(height: 20),
            
            // Кнопки управления
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton(
                  onPressed: () => _scannerService.start(),
                  child: const Text('Start'),
                ),
                const SizedBox(width: 20),
                ElevatedButton(
                  onPressed: () => _scannerService.stop(),
                  child: const Text('Stop'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// Виджет для отображения статуса
class StatusWidget extends StatelessWidget {
  final String status;
  
  const StatusWidget({super.key, required this.status});
  
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: status == 'working' ? Colors.green[100] : 
               status.contains('error') ? Colors.red[100] : Colors.grey[100],
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        'Статус: $status',
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
    );
  }
}

// Виджет для отображения списка точек доступа
class AccessPointsList extends StatelessWidget {
  final List<WiFiAccessPoint> accessPoints;
  
  const AccessPointsList({super.key, required this.accessPoints});
  
  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: ListView.builder(
        itemCount: accessPoints.length,
        itemBuilder: (context, index) {
          final ap = accessPoints[index];
          return ListTile(
            title: Text(ap.ssid.isNotEmpty ? ap.ssid : '[Скрытая сеть]'),
            subtitle: Text('BSSID: ${ap.bssid}\nFr.: ${ap.frequency}'),
            trailing: Text('${ap.level} dBm'),
            leading: const Icon(Icons.wifi),
          );
        },
      ),
    );
  }
}