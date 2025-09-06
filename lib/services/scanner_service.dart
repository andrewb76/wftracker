import 'dart:async';
import 'package:flutter/services.dart';
import 'package:wifi_scan/wifi_scan.dart';
import 'dart:developer' as developer;

class WifiScannerService {
  // Контроллеры для потоков
  final StreamController<String> _statusController = StreamController<String>.broadcast();
  final StreamController<List<WiFiAccessPoint>> _dataController = StreamController<List<WiFiAccessPoint>>.broadcast();
  
  // Потоки для подписки
  Stream<String> get statusStream => _statusController.stream;
  Stream<List<WiFiAccessPoint>> get dataStream => _dataController.stream;
  
  // Состояние сервиса
  bool _isScanning = false;
  bool _enableScanning = false;
  Timer? _scanTimer;
  
  // Запуск сканирования
  void start() {
    if (_enableScanning) return;
    
    _enableScanning = true;
    _statusController.add('working');
    _startPeriodicScan();
  }
  
  // Остановка сканирования
  void stop() {
    _enableScanning = false;
    _stopPeriodicScan();
    _statusController.add('idle');
  }
  
  // Периодическое сканирование
  void _startPeriodicScan() {
    const scanInterval = Duration(seconds: 5);
    _scanTimer = Timer.periodic(scanInterval, (Timer t) {
      if (_enableScanning) {
        _startScan();
      } else {
        t.cancel();
      }
    });
    
    // Немедленно запускаем первое сканирование
    _startScan();
  }
  
  // Остановка таймера
  void _stopPeriodicScan() {
    _scanTimer?.cancel();
    _scanTimer = null;
  }
  
  // Процесс сканирования
  Future<void> _startScan() async {
    if (!_enableScanning) return;
    if (_isScanning) return;
    
    _isScanning = true;
    
    try {
      final canScan = await WiFiScan.instance.canStartScan(askPermissions: true);
      
      if (canScan == CanStartScan.yes) {
        final scanStarted = await WiFiScan.instance.startScan();
        developer.log('Сканирование запущено: $scanStarted');
        
        if (scanStarted) {
          await Future.delayed(const Duration(seconds: 2));
          final results = await WiFiScan.instance.getScannedResults();
          developer.log('Получено результатов: ${results.length}');
          
          // Отправляем данные через поток
          _dataController.add(results);
          
          // Логируем точки доступа
          for (var ap in results) {
            developer.log(
              'Точка доступа: ${ap.ssid}, BSSID: ${ap.bssid}, Сигнал: ${ap.level} dBm'
            );
          }
        }
      } else {
        developer.log('Сканирование невозможно: $canScan');
        _statusController.add('error: $canScan');
      }
    } on MissingPluginException catch (e) {
      developer.log("Ошибка MissingPluginException: $e");
      _statusController.add('error: MissingPluginException');
    } catch (e) {
      developer.log("Неожиданная ошибка: $e");
      _statusController.add('error: $e');
    } finally {
      _isScanning = false;
    }
  }
  
  // Освобождение ресурсов
  void dispose() {
    stop();
    _statusController.close();
    _dataController.close();
  }
}