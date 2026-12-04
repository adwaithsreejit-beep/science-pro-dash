# 🌱 Smart Plant Monitor & Automated Irrigation System

An IoT-enabled automated plant irrigation and real-time diagnostic telemetry system built using **Arduino**, **Bluetooth (HC-05)**, and **Processing (Java)**.

Traditional plant care relies on guesswork, leading to underwatering or root rot. This system continuously monitors calibrated soil moisture, executes a non-blocking dual-phase watering cycle with soak intervals, prevents probe corrosion via pulsed power, and streams live telemetry to both a desktop Processing dashboard and a [Live Web Dashboard](https://adwaithsreejit-beep.github.io/science-pro-dash/).

---

## 📂 Repository Structure

* **`arduino/`** — C++ firmware for the Arduino microcontroller (sensor polling, non-blocking relay state machine, and Bluetooth/Serial telemetry).
* **`processing/`** — Processing (Java) desktop GUI featuring smooth interpolated gauges (`lerp`), ASCII noise filtering, and a 3-second connection watchdog.

---

## ✨ Key Engineering Highlights

* **Dual-Phase Pulse Irrigation:** Delivers an initial **10-second** continuous watering cycle (`C:1`), followed by **7-second** pulsed bursts (`C:2`) separated by **3-second** soak pauses (`C:4`) so water absorbs evenly without runoff.
* **Anti-Electrolysis Pulsed Sensing:** Powers the soil probe via Digital Pin 6 for only **2 milliseconds** per reading, eliminating gas bubble insulation and galvanic corrosion.
* **RO-Water Calibrated:** Benchmarked against clean air (`620`) and Reverse Osmosis (RO) filtered water (`90`) for accurate `0%–100%` moisture mapping.
* **Hardware Fail-Safes:** Includes a 60-second maximum session cutoff, instant target-moisture shutoff (`>= 40%`), and sensor disconnect detection.

---

## 🛠️ Hardware Wiring

| Component | Arduino Pin | Function |
| :--- | :--- | :--- |
| **Soil Moisture Sensor (Signal)** | `A0` | Analog moisture reading |
| **Soil Moisture Sensor (VCC)** | `D6` | Duty-cycled power (2ms pulse) to prevent electrolysis |
| **5V Relay Module (IN)** | `D7` | Active-LOW (`LOW` = Pump ON, `HIGH` = Pump OFF) |
| **HC-05 Bluetooth (TX)** | `D10` | SoftwareSerial RX |
| **HC-05 Bluetooth (RX)** | `D11` | SoftwareSerial TX |

<img src="hardware_setup.jpg" alt="Hardware Setup" width="500" style="border-radius: 12px;">

---

## ⚙️ Telemetry Protocol (`M, V, P, C`)

Every second, the Arduino transmits a structured ASCII packet over USB Serial and Bluetooth (`9600 baud`):
```text
M:42,V:5.00,P:0,C:0
```
* **`M`** — Calibrated Soil Moisture (`0%` – `100%`)
* **`V`** — Estimated System Rail Voltage (`V`)
* **`P`** — Pump Relay State (`1` = Active, `0` = Off)
* **`C`** — Irrigation Cycle State:
  * `0`: Standby / Idle
  * `1`: Initial Continuous Run (`10s`)
  * `2`: Pulsed Watering Burst (`7s`)
  * `4`: Soak / Wait Pause (`3s`)

---

## 🚀 Quick Start

1. **Arduino:** Open the `.ino` file in the Arduino IDE, verify `dryValue` and `wetValue` calibration constants, and upload to your board.
2. **Processing:** Open the `.pde` sketch in Processing, update the COM port index in `setup()` to match your Arduino or HC-05 Bluetooth port, and click **Run**.
3. **Web Dashboard:** View live project details and telemetry at [science-pro-dash](https://adwaithsreejit-beep.github.io/science-pro-dash/).
