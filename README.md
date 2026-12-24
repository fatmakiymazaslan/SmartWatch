## SmartWatchBLE - Bluetooth Communication with Smartwatches

An iOS/macOS application built with **SwiftUI** and **CoreBluetooth** that discovers nearby Bluetooth Low Energy (BLE) smartwatches, establishes a GATT connection, and retrieves device information in real time.

## 1. Application Architecture & Plan

The application follows the standard **Bluetooth Low Energy (BLE)** client-server architecture:

* **Central (Client):** The `SmartWatchBLE` app, which scans for peripherals, initiates connections, and reads data.
* **Peripheral (Server):** The smartwatch (tested with Apple Watch), which advertises its presence and exposes GATT services.

### Connection Lifecycle
1. **State Verification:** `CBCentralManager` verifies that Bluetooth hardware is powered on (`poweredOn`).
2. **Scanning:** Scans for nearby BLE peripherals and filters devices by advertised name or strong RSSI signal (`> -65 dBm`).
3. **Connecting:** Establishes a GATT connection when the user selects a smartwatch from the list.
4. **Service & Characteristic Discovery:** Discovers available GATT services (`discoverServices(nil)`) and their readable/notifiable characteristics.
5. **Data Retrieval & Management:** Reads live signal strength (RSSI), device metadata, and active services, while handling disconnections gracefully.

## 2. Features

* **BLE Device Scanner:** Lists nearby Bluetooth peripherals with a manual rescan option.
* **Connection Management:** Connect, monitor live connection status, and disconnect cleanly.
* **Smartwatch Data Retrieval:**
  * Device Name & Unique Identifier (UUID)
  * Real-time Signal Strength (RSSI in dBm) with manual refresh
  * Discovered GATT Services list
  * Support for standard Battery (`180F`), Device Info (`180A`), and Heart Rate (`180D`) characteristics

## 3. Testing & Observations

* **Test Environment:** Built in Xcode and tested on macOS (Designed for iPad) using Apple's `CoreBluetooth` framework.
* **Device Tested:** Apple Watch.
* **Results:** The application successfully discovered the Apple Watch, established a stable BLE connection, retrieved its UUID, live RSSI signal strength, and listed its exposed GATT services.
* **Note on Apple Watch Privacy:** Due to Apple's OS-level security policies, standard BLE Battery and Heart Rate characteristics are restricted on Apple Watch and require HealthKit. The app gracefully handles this by displaying the restriction status while retrieving all accessible BLE metadata and GATT services.

## 4. Setup & Running the Project

1. Clone this repository and open `SmartWatchBLE.xcodeproj` in **Xcode**.
2. Ensure `NSBluetoothAlwaysUsageDescription` is set in `Info.plist`.
3. Select your development team under **Signing & Capabilities**.
4. Run the app on a physical iOS device or **My Mac (Designed for iPad)** (Bluetooth is not supported on the iOS Simulator).

## 5. Project Structure

* `BluetoothManager.swift` — Handles `CBCentralManagerDelegate` and `CBPeripheralDelegate` logic (scanning, connecting, GATT discovery, and data parsing).
* `ContentView.swift` — SwiftUI interface displaying the device scanner and connected smartwatch dashboard.
