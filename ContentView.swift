import SwiftUI
import CoreBluetooth

struct ContentView: View {
    @StateObject private var bleManager = BluetoothManager()
    
    var body: some View {
        NavigationView {
            VStack(spacing: 16) {
                Text(bleManager.connectionStatus)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .padding(.top)
                
                if let connected = bleManager.connectedPeripheral {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 12) {
                            Text(connected.name ?? "Apple Watch")
                                .font(.title2).bold()
                            
                            Text("UUID: \(connected.identifier.uuidString)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            
                            Divider()
                            
                            HStack {
                                Label("Sinyal Gücü (RSSI)", systemImage: "antenna.radiowaves.left.and.right")
                                Spacer()
                                Text(bleManager.rssiValue).bold()
                            }
                            HStack {
                                Label("Üretici", systemImage: "applewatch")
                                Spacer()
                                Text(bleManager.manufacturerName).bold()
                            }
                            HStack {
                                Label("Pil Seviyesi", systemImage: "battery.100")
                                Spacer()
                                Text(bleManager.batteryLevel).bold()
                            }
                            HStack {
                                Label("Nabız", systemImage: "heart.fill")
                                    .foregroundColor(.red)
                                Spacer()
                                Text(bleManager.heartRate).bold()
                            }
                            
                            Divider()
                            
                            Text("Keşfedilen GATT Servisleri (\(bleManager.discoveredServices.count))")
                                .font(.headline)
                            
                            if bleManager.discoveredServices.isEmpty {
                                Text("Servisler taranıyor...")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            } else {
                                ForEach(bleManager.discoveredServices, id: \.self) { service in
                                    Text("• \(service)")
                                        .font(.caption)
                                        .padding(.vertical, 2)
                                }
                            }
                        }
                        .padding()
                        .background(Color(.systemGray6))
                        .cornerRadius(12)
                        .padding(.horizontal)
                    }
                    
                    HStack(spacing: 12) {
                        Button("Sinyali Yenile") {
                            bleManager.refreshRSSI()
                        }
                        .buttonStyle(.bordered)
                        
                        Button("Bağlantıyı Kes") {
                            bleManager.disconnect()
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.red)
                    }
                    .padding(.bottom)
                    
                } else {
                    List(bleManager.discoveredPeripherals, id: \.identifier) { peripheral in
                        HStack {
                            Text(peripheral.name ?? "Bilinmeyen Cihaz")
                            Spacer()
                            Button("Bağlan") {
                                bleManager.connect(to: peripheral)
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                    
                    Button("Tekrar Tara") {
                        bleManager.startScanning()
                    }
                    .buttonStyle(.borderedProminent)
                    .padding(.bottom)
                }
            }
            .navigationTitle("SmartWatch BLE")
        }
    }
}
