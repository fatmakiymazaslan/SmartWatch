import SwiftUI
import CoreBluetooth

struct ContentView: View {
    @StateObject private var bleManager = BluetoothManager()
    @State private var selectedTab: Int = 0 // 0: GATT Servisleri, 1: Aktivite Günlüğü
    
    // Dark Midnight & Cyan Renk Paleti
    private let bgDark = Color(red: 0.06, green: 0.09, blue: 0.16)       // #0F172A
    private let cardBg = Color(red: 0.12, green: 0.16, blue: 0.23)       // #1E293B
    private let accentCyan = Color(red: 0.02, green: 0.71, blue: 0.83)   // #06B6D4
    private let accentGreen = Color(red: 0.06, green: 0.73, blue: 0.51)  // #10B981
    private let accentRose = Color(red: 0.96, green: 0.25, blue: 0.37)   // #F43F5E
    
    var body: some View {
        ZStack {
            bgDark.ignoresSafeArea()
            
            VStack(spacing: 16) {
                // ÜST BAŞLIK ÇUBUĞU (HEADER)
                headerBar
                
                // ANA GENİŞ EKRAN (SOL: TARAMA, SAĞ: TELEMETRİ & LOG)
                HStack(alignment: .top, spacing: 18) {
                    scannerSidebar
                        .frame(width: 300)
                    
                    rightDashboardPanel
                        .frame(maxWidth: .infinity)
                }
                .frame(maxHeight: .infinity)
                
                // ALT BİLGİ ÇUBUĞU (FOOTER)
                footerBar
            }
            .padding(20)
        }
        .preferredColorScheme(.dark)
    }
    
    // MARK: - Header Bar
    private var headerBar: some View {
        HStack {
            HStack(spacing: 12) {
                Image(systemName: "applewatch.radiowaves.left.and.right")
                    .font(.system(size: 28))
                    .foregroundColor(accentCyan)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("SmartWatchBLE Hub")
                        .font(.title2).bold()
                        .foregroundColor(.white)
                    Text("CoreBluetooth Low Energy Telemetry & GATT Inspector")
                        .font(.caption)
                        .foregroundColor(.gray)
                }
            }
            
            Spacer()
            
            // Canlı Durum Rozeti
            HStack(spacing: 8) {
                Circle()
                    .fill(bleManager.connectedPeripheral != nil ? accentGreen : accentCyan)
                    .frame(width: 10, height: 10)
                Text(bleManager.connectionStatus)
                    .font(.subheadline).bold()
                    .foregroundColor(.white)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(cardBg)
            .cornerRadius(20)
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .stroke(bleManager.connectedPeripheral != nil ? accentGreen.opacity(0.6) : accentCyan.opacity(0.4), lineWidth: 1)
            )
        }
    }
    
    // MARK: - Sol Panel: Cihaz Tarama (Scanner)
    private var scannerSidebar: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Yakındaki Cihazlar", systemImage: "dot.radiowaves.left.and.right")
                    .font(.headline)
                    .foregroundColor(.white)
                Spacer()
                Text("\(bleManager.discoveredPeripherals.count)")
                    .font(.caption).bold()
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(accentCyan.opacity(0.2))
                    .foregroundColor(accentCyan)
                    .cornerRadius(8)
            }
            
            Divider().background(Color.gray.opacity(0.3))
            
            ScrollView {
                LazyVStack(spacing: 10) {
                    if bleManager.discoveredPeripherals.isEmpty {
                        VStack(spacing: 8) {
                            ProgressView()
                                .tint(accentCyan)
                            Text("BLE cihazları aranıyor...")
                                .font(.caption)
                                .foregroundColor(.gray)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.top, 40)
                    } else {
                        ForEach(bleManager.discoveredPeripherals, id: \.identifier) { peripheral in
                            let isConnected = bleManager.connectedPeripheral?.identifier == peripheral.identifier
                            
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(peripheral.name ?? "Bilinmeyen BLE Cihazı")
                                        .font(.subheadline).bold()
                                        .foregroundColor(.white)
                                        .lineLimit(1)
                                    Text(peripheral.identifier.uuidString.prefix(18) + "...")
                                        .font(.system(.caption2, design: .monospaced))
                                        .foregroundColor(.gray)
                                }
                                Spacer()
                                
                                if isConnected {
                                    Text("Bağlı")
                                        .font(.caption2).bold()
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(accentGreen.opacity(0.2))
                                        .foregroundColor(accentGreen)
                                        .cornerRadius(6)
                                } else {
                                    Button("Bağlan") {
                                        bleManager.connect(to: peripheral)
                                    }
                                    .font(.caption).bold()
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(accentCyan)
                                    .foregroundColor(.black)
                                    .cornerRadius(8)
                                }
                            }
                            .padding(12)
                            .background(isConnected ? accentGreen.opacity(0.12) : bgDark.opacity(0.6))
                            .cornerRadius(10)
                            .overlay(
                                RoundedRectangle(cornerRadius: 10)
                                    .stroke(isConnected ? accentGreen : Color.white.opacity(0.08), lineWidth: 1)
                            )
                        }
                    }
                }
            }
            
            // Alt Kontrol Butonları
            VStack(spacing: 8) {
                Button(action: { bleManager.startScanning() }) {
                    Label("Cihazları Tara", systemImage: "magnifyingglass")
                        .font(.subheadline).bold()
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(accentCyan)
                        .foregroundColor(.black)
                        .cornerRadius(10)
                }
                
                HStack(spacing: 8) {
                    Button(action: { bleManager.refreshRSSI() }) {
                        Label("Yenile", systemImage: "arrow.clockwise")
                            .font(.caption).bold()
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(Color.white.opacity(0.1))
                            .foregroundColor(.white)
                            .cornerRadius(8)
                    }
                    .disabled(bleManager.connectedPeripheral == nil)
                    
                    Button(action: { bleManager.disconnect() }) {
                        Label("Kes", systemImage: "xmark.circle")
                            .font(.caption).bold()
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(accentRose.opacity(bleManager.connectedPeripheral == nil ? 0.2 : 0.85))
                            .foregroundColor(.white)
                            .cornerRadius(8)
                    }
                    .disabled(bleManager.connectedPeripheral == nil)
                }
            }
        }
        .padding(16)
        .background(cardBg)
        .cornerRadius(16)
    }
    
    // MARK: - Sağ Panel: Telemetri Kartları & GATT / Log
    private var rightDashboardPanel: some View {
        VStack(spacing: 16) {
            // 3'lü Telemetri Kartları
            HStack(spacing: 14) {
                metricCard(
                    title: "Sinyal Gücü (RSSI)",
                    value: bleManager.rssiValue != nil ? "\(bleManager.rssiValue!) dBm" : "-- dBm",
                    subtitle: bleManager.connectedPeripheral != nil ? "Canlı BLE Sinyali" : "Bağlantı bekleniyor",
                    icon: "antenna.radiowaves.left.and.right",
                    color: accentCyan
                )
                
                metricCard(
                    title: "Pil Seviyesi (0x2A19)",
                    value: bleManager.connectedPeripheral != nil ? bleManager.batteryLevel : "--",
                    subtitle: "Standart GATT Pil Servisi",
                    icon: "battery.100",
                    color: accentGreen
                )
                
                metricCard(
                    title: "Nabız (0x2A37)",
                    value: bleManager.connectedPeripheral != nil ? bleManager.heartRate : "--",
                    subtitle: "Canlı Bildirim (Notify)",
                    icon: "heart.fill",
                    color: accentRose
                )
            }
            
            // Cihaz Kimlik Kartı
            VStack(alignment: .leading, spacing: 10) {
                Text("Bağlı Cihaz Bilgileri (Device Info)")
                    .font(.subheadline).bold()
                    .foregroundColor(.gray)
                
                HStack(spacing: 24) {
                    infoItem(label: "Cihaz Adı", value: bleManager.connectedPeripheral?.name ?? "Bağlı Cihaz Yok")
                    infoItem(label: "Üretici", value: bleManager.connectedPeripheral != nil ? bleManager.manufacturerName : "--")
                    infoItem(label: "Cihaz UUID", value: bleManager.connectedPeripheral?.identifier.uuidString ?? "--")
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(cardBg)
            .cornerRadius(16)
            
            // Alt Sekmeli Panel (GATT Servisleri / Aktivite Günlüğü)
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Picker("", selection: $selectedTab) {
                        Text("Keşfedilen GATT Servisleri (\(bleManager.discoveredServices.count))").tag(0)
                        Text("Aktivite Günlüğü (\(bleManager.activityLogs.count))").tag(1)
                    }
                    .pickerStyle(.segmented)
                    .frame(maxWidth: 420)
                    
                    Spacer()
                }
                
                ScrollView {
                    VStack(alignment: .leading, spacing: 6) {
                        if selectedTab == 0 {
                            if bleManager.discoveredServices.isEmpty {
                                Text(bleManager.connectedPeripheral == nil ? "GATT servislerini incelemek için soldan bir cihaza bağlanın." : "Servisler taranıyor...")
                                    .font(.caption)
                                    .foregroundColor(.gray)
                                    .padding(.top, 8)
                            } else {
                                ForEach(bleManager.discoveredServices, id: \.self) { service in
                                    HStack(spacing: 8) {
                                        Image(systemName: "cpu")
                                            .foregroundColor(accentCyan)
                                            .font(.caption)
                                        Text(service)
                                            .font(.system(.caption, design: .monospaced))
                                            .foregroundColor(.white.opacity(0.9))
                                    }
                                    .padding(8)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(bgDark.opacity(0.5))
                                    .cornerRadius(8)
                                }
                            }
                        } else {
                            ForEach(bleManager.activityLogs, id: \.self) { log in
                                Text(log)
                                    .font(.system(.caption, design: .monospaced))
                                    .foregroundColor(accentCyan.opacity(0.9))
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                    }
                }
            }
            .padding(16)
            .frame(maxHeight: .infinity)
            .background(cardBg)
            .cornerRadius(16)
        }
    }
    
    // MARK: - Yardımcı Bileşenler
    private func metricCard(title: String, value: String, subtitle: String, icon: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(title)
                    .font(.caption).bold()
                    .foregroundColor(.gray)
                Spacer()
                Image(systemName: icon)
                    .foregroundColor(color)
            }
            
            Text(value)
                .font(.title2).bold()
                .foregroundColor(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            
            Text(subtitle)
                .font(.caption2)
                .foregroundColor(color.opacity(0.85))
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(cardBg)
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(color.opacity(0.25), lineWidth: 1)
        )
    }
    
    private func infoItem(label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.caption2)
                .foregroundColor(.gray)
            Text(value)
                .font(.system(.caption, design: .monospaced)).bold()
                .foregroundColor(.white)
                .lineLimit(1)
        }
    }
    
    private var footerBar: some View {
        HStack {
            Text("CoreBluetooth BLE Monitor")
                .font(.caption2)
                .foregroundColor(.gray)
            Spacer()
            Text("Fatma Kıymazaslan • 230029002 • Computer Engineering, Alanya University")
                .font(.caption2)
                .foregroundColor(.gray)
        }
        .padding(.horizontal, 4)
    }
}
