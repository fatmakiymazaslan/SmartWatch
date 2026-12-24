import Foundation
import CoreBluetooth
import Combine

class BluetoothManager: NSObject, ObservableObject, CBCentralManagerDelegate, CBPeripheralDelegate {
    private var centralManager: CBCentralManager!
    
    @Published var discoveredPeripherals: [CBPeripheral] = []
    @Published var connectedPeripheral: CBPeripheral?
    @Published var connectionStatus: String = "Bluetooth bekleniyor..."
    @Published var isScanning: Bool = false
    
    // Saatten çekilecek bilgiler
    @Published var batteryLevel: String = "Kısıtlı / --"
    @Published var manufacturerName: String = "Apple Inc."
    @Published var heartRate: String = "HealthKit Korumalı"
    @Published var rssiValue: Int? = nil
    @Published var discoveredServices: [String] = []
    @Published var activityLogs: [String] = []
    
    private let batteryLevelCharUUID = CBUUID(string: "2A19")
    private let manufacturerCharUUID = CBUUID(string: "2A29")
    private let heartRateCharUUID = CBUUID(string: "2A37")
    
    override init() {
        super.init()
        addLog("Uygulama başlatıldı. CoreBluetooth hazırlanıyor...")
        centralManager = CBCentralManager(delegate: self, queue: nil)
    }
    
    private func addLog(_ message: String) {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        let timestamp = formatter.string(from: Date())
        DispatchQueue.main.async {
            self.activityLogs.insert("[\(timestamp)] \(message)", at: 0)
        }
    }
    
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        if central.state == .poweredOn {
            connectionStatus = "Taramaya Hazır"
            addLog("Bluetooth donanımı aktif (.poweredOn).")
            startScanning()
        } else {
            connectionStatus = "Bluetooth Kapalı"
            isScanning = false
            addLog("Uyarı: Bluetooth kapalı veya erişilemiyor.")
        }
    }
    
    func startScanning() {
        guard centralManager.state == .poweredOn else { return }
        discoveredPeripherals.removeAll()
        isScanning = true
        connectionStatus = "Cihazlar Taranıyor..."
        addLog("Yakındaki BLE cihazları taranıyor...")
        centralManager.scanForPeripherals(withServices: nil, options: nil)
    }
    
    func stopScanning() {
        centralManager.stopScan()
        isScanning = false
        addLog("Tarama durduruldu.")
    }
    
    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral, advertisementData: [String : Any], rssi RSSI: NSNumber) {
        let advName = advertisementData[CBAdvertisementDataLocalNameKey] as? String
        let name = peripheral.name ?? advName
        
        if (name != nil && !name!.isEmpty) || RSSI.intValue > -65 {
            if !discoveredPeripherals.contains(where: { $0.identifier == peripheral.identifier }) {
                DispatchQueue.main.async {
                    self.discoveredPeripherals.append(peripheral)
                }
            }
        }
    }
    
    func connect(to peripheral: CBPeripheral) {
        stopScanning()
        let deviceName = peripheral.name ?? "Akıllı Saat"
        connectionStatus = "\(deviceName) bağlanıyor..."
        addLog("'\(deviceName)' cihazına GATT bağlantısı başlatılıyor...")
        peripheral.delegate = self
        centralManager.connect(peripheral, options: nil)
    }
    
    func disconnect() {
        if let peripheral = connectedPeripheral {
            addLog("Bağlantı sonlandırılıyor...")
            centralManager.cancelPeripheralConnection(peripheral)
        }
    }
    
    func refreshRSSI() {
        guard let peripheral = connectedPeripheral else { return }
        addLog("Sinyal gücü (RSSI) yenileniyor...")
        peripheral.readRSSI()
    }
    
    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        let deviceName = peripheral.name ?? "Akıllı Saat"
        DispatchQueue.main.async {
            self.connectedPeripheral = peripheral
            self.connectionStatus = "Bağlandı: \(deviceName)"
            self.discoveredServices.removeAll()
        }
        addLog("Bağlantı başarılı: \(deviceName) (\(peripheral.identifier.uuidString.prefix(8))...)")
        peripheral.readRSSI()
        peripheral.discoverServices(nil)
    }
    
    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        DispatchQueue.main.async {
            self.connectedPeripheral = nil
            self.connectionStatus = "Bağlantı Kesildi"
            self.rssiValue = nil
            self.discoveredServices.removeAll()
        }
        addLog("Cihaz bağlantısı kesildi.")
    }
    
    func peripheral(_ peripheral: CBPeripheral, didReadRSSI RSSI: NSNumber, error: Error?) {
        DispatchQueue.main.async {
            self.rssiValue = RSSI.intValue
        }
        addLog("Sinyal gücü okundu: \(RSSI) dBm")
    }
    
    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        guard let services = peripheral.services else { return }
        DispatchQueue.main.async {
            self.discoveredServices = services.map { service in
                "\(service.uuid.description) — UUID: \(service.uuid.uuidString)"
            }
        }
        addLog("\(services.count) adet GATT servisi keşfedildi.")
        for service in services {
            peripheral.discoverCharacteristics(nil, for: service)
        }
    }
    
    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        guard let characteristics = service.characteristics else { return }
        for characteristic in characteristics {
            if characteristic.properties.contains(.read) {
                peripheral.readValue(for: characteristic)
            }
            if characteristic.uuid == heartRateCharUUID {
                peripheral.setNotifyValue(true, for: characteristic)
            }
        }
    }
    
    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        guard let data = characteristic.value else { return }
        switch characteristic.uuid {
        case batteryLevelCharUUID:
            let level = data.first ?? 0
            DispatchQueue.main.async { self.batteryLevel = "%\(level)" }
            addLog("Pil seviyesi güncellendi: %\(level)")
        case manufacturerCharUUID:
            let name = String(data: data, encoding: .utf8) ?? "Bilinmiyor"
            DispatchQueue.main.async { self.manufacturerName = name }
            addLog("Üretici bilgisi okundu: \(name)")
        case heartRateCharUUID:
            let bytes = [UInt8](data)
            if bytes.count >= 2 {
                DispatchQueue.main.async { self.heartRate = "\(bytes[1]) BPM" }
                addLog("Canlı nabız verisi: \(bytes[1]) BPM")
            }
        default:
            break
        }
    }
}
