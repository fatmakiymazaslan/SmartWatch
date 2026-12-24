import Foundation
import CoreBluetooth
import Combine

class BluetoothManager: NSObject, ObservableObject, CBCentralManagerDelegate, CBPeripheralDelegate {
    private var centralManager: CBCentralManager!
    
    @Published var discoveredPeripherals: [CBPeripheral] = []
    @Published var connectedPeripheral: CBPeripheral?
    @Published var connectionStatus: String = "Bluetooth bekleniyor..."
    
    // Saatten çekilecek bilgiler
    @Published var batteryLevel: String = "Desteklenmiyor"
    @Published var manufacturerName: String = "Apple Inc."
    @Published var heartRate: String = "Kısıtlı (HealthKit)"
    @Published var rssiValue: String = "--"
    @Published var discoveredServices: [String] = []
    
    private let batteryLevelCharUUID = CBUUID(string: "2A19")
    private let manufacturerCharUUID = CBUUID(string: "2A29")
    private let heartRateCharUUID = CBUUID(string: "2A37")
    
    override init() {
        super.init()
        centralManager = CBCentralManager(delegate: self, queue: nil)
    }
    
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        if central.state == .poweredOn {
            connectionStatus = "Taramaya hazır"
            startScanning()
        } else {
            connectionStatus = "Bluetooth kapalı veya kullanılamıyor"
        }
    }
    
    func startScanning() {
        discoveredPeripherals.removeAll()
        connectionStatus = "Cihazlar taranıyor..."
        centralManager.scanForPeripherals(withServices: nil, options: nil)
    }
    
    func stopScanning() {
        centralManager.stopScan()
    }
    
    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral, advertisementData: [String : Any], rssi RSSI: NSNumber) {
        let advName = advertisementData[CBAdvertisementDataLocalNameKey] as? String
        let name = peripheral.name ?? advName
        
        if (name != nil && !name!.isEmpty) || RSSI.intValue > -65 {
            if !discoveredPeripherals.contains(where: { $0.identifier == peripheral.identifier }) {
                discoveredPeripherals.append(peripheral)
            }
        }
    }
    
    func connect(to peripheral: CBPeripheral) {
        stopScanning()
        connectionStatus = "\(peripheral.name ?? "Cihaz") bağlanıyor..."
        peripheral.delegate = self
        centralManager.connect(peripheral, options: nil)
    }
    
    func disconnect() {
        if let peripheral = connectedPeripheral {
            centralManager.cancelPeripheralConnection(peripheral)
        }
    }
    
    func refreshRSSI() {
        connectedPeripheral?.readRSSI()
    }
    
    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        connectedPeripheral = peripheral
        connectionStatus = "Bağlandı: \(peripheral.name ?? "Akıllı Saat")"
        discoveredServices.removeAll()
        
        // Sinyal gücünü (RSSI) oku
        peripheral.readRSSI()
        // nil vererek saatin sunduğu TÜM GATT servislerini keşfet
        peripheral.discoverServices(nil)
    }
    
    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        connectedPeripheral = nil
        connectionStatus = "Bağlantı kesildi"
        rssiValue = "--"
        discoveredServices.removeAll()
    }
    
    // Sinyal gücü (RSSI) okunduğunda çalışır
    func peripheral(_ peripheral: CBPeripheral, didReadRSSI RSSI: NSNumber, error: Error?) {
        DispatchQueue.main.async {
            self.rssiValue = "\(RSSI) dBm"
        }
    }
    
    // Saatin tüm servisleri bulunduğunda listeye ekle
    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        guard let services = peripheral.services else { return }
        DispatchQueue.main.async {
            self.discoveredServices = services.map { service in
                "\(service.uuid.description) (\(service.uuid.uuidString))"
            }
        }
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
        case manufacturerCharUUID:
            let name = String(data: data, encoding: .utf8) ?? "Bilinmiyor"
            DispatchQueue.main.async { self.manufacturerName = name }
        case heartRateCharUUID:
            let bytes = [UInt8](data)
            if bytes.count >= 2 {
                DispatchQueue.main.async { self.heartRate = "\(bytes[1]) BPM" }
            }
        default:
            break
        }
    }
}
