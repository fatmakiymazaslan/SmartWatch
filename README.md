# SmartWatchBLE

> **Course Assignment:** Bluetooth Communication with Smartwatches  
> **Author:** Fatma Kıymazaslan (`230029002`) — Computer Engineering, Alanya University  
> **Platform:** iOS / macOS (SwiftUI, CoreBluetooth, Combine)

---

## About the Project

**SmartWatchBLE** is a native SwiftUI application built on Apple's `CoreBluetooth` framework. It scans for nearby Bluetooth Low Energy (BLE) wearables, manages GATT connections, and retrieves live telemetry and service metadata from a connected smartwatch.

Unlike cross-platform wrappers, this project communicates directly with the host Bluetooth radio via `CBCentralManager` and `CBPeripheral`, using reactive `Combine` bindings (`@Published`) to keep the interface responsive during scanning and data transfer.

---

## System Design & Connection Flow

The app follows a **Central–Peripheral** BLE architecture where `SmartWatchBLE` operates as the **Central** and the smartwatch acts as the **Peripheral**.

```text
[App Launch]
     │
     ▼
[Verify Bluetooth Radio (.poweredOn)]
     │
     ▼
[BLE Scan & Signal Filtering (Name or RSSI > -65 dBm)]
     │
     ▼
[User Selects Watch ──► GATT Connect]
     │
     ▼
[Read Live RSSI + Discover All GATT Services & Characteristics]
     │
     ▼
[Render Telemetry Dashboard & Handle Clean Disconnect]
```

### Core Components
* **`BluetoothManager.swift`** — Implements `CBCentralManagerDelegate` and `CBPeripheralDelegate`. Handles radio state checks, peripheral discovery, connection/disconnection callbacks, RSSI polling, and binary characteristic decoding.
* **`ContentView.swift`** — Reactive SwiftUI interface observing `BluetoothManager` via `@StateObject`. Switches automatically between the scanner view and the connected smartwatch dashboard.
* **`SmartWatchBLEApp.swift`** — Application entry point and window configuration.
* **`Info.plist`** — Declares `NSBluetoothAlwaysUsageDescription` for system Bluetooth permissions.

---

## Core Capabilities

* **Smart Peripheral Discovery:** Detects nearby BLE devices, including wearables that broadcast without a local name (e.g., Apple Watch) by filtering strong proximity signals (`RSSI > -65 dBm`).
* **GATT Connection Management:** Establishes connections on demand, displays live status updates, and resets state cleanly on disconnect.
* **Smartwatch Information Retrieval:**
  * **Device Identity:** Peripheral name and unique hardware identifier (`UUID`).
  * **Live Signal Strength:** Real-time `RSSI` measurement in `dBm` with on-demand refresh.
  * **GATT Service Inspector:** Dynamically lists all services exposed by the connected watch.
  * **Standard BLE Characteristics:** Built-in parsers for Battery Level (`2A19`), Manufacturer Name (`2A29`), and Heart Rate Measurement (`2A37`).

---

## Getting Started

### Requirements
* macOS with **Xcode 15 or later**
* A physical **iPhone** or **Apple Silicon Mac** (*My Mac — Designed for iPad*) with Bluetooth enabled *(iOS Simulator does not support Bluetooth hardware)*

### Build & Run
1. Clone the repository:
   ```bash
   git clone [https://github.com/](https://github.com/)<your-username>/SmartWatchBLE.git
   cd SmartWatchBLE
   ```
2. Open `SmartWatchBLE.xcodeproj` in Xcode.
3. Under **Targets → SmartWatchBLE → Signing & Capabilities**, select your Apple Developer **Team**.
4. Confirm `Privacy - Bluetooth Always Usage Description` is set in **Targets → Info**.
5. Choose your physical device or **My Mac (Designed for iPad)** and press **`Cmd + R`** to run.

---

## Verification & Apple Watch Notes

The application was tested against a physical **Apple Watch**.

* **Discovery & Connection:** Successfully located the Apple Watch via BLE scanning and established a stable GATT session.
* **Data Retrieval:** Retrieved the device UUID, live RSSI (`dBm`), and the full list of exposed GATT services without errors.
* **Privacy & OS Restrictions:** Apple restricts standard BLE Battery (`180F`) and Heart Rate (`180D`) characteristics on Apple Watch in favor of HealthKit. The app detects and displays these restrictions cleanly instead of failing, while continuing to read all publicly exposed BLE data.
* **Disconnection:** Verified that tapping **Disconnect** terminates the GATT link and returns to the scanner view cleanly.

---

