# 📋 Parts List & Bill of Materials (BOM)

Here is the complete hardware component breakdown for the **Smart Plant Monitor & Automated Irrigation System**.

## 🛠️ Electronic Components

| Component | Qty | Description / Purpose | Pin / Connection |
| :--- | :---: | :--- | :--- |
| **Arduino Uno (or Nano/Mega)** | 1 | Microcontroller running the firmware logic and timing. | USB / 5V Rail |
| **HC-05 Bluetooth Module** | 1 | Wireless telemetry transmitter to the Processing dashboard. | RX (`D11`), TX (`D10`), VCC (`5V`), GND |
| **Soil Moisture Sensor** | 1 | Analog capacitive/resistive sensor to measure moisture levels. | Signal (`A0`), Power (`D6`), GND |
| **5V Relay Module (1-Channel)** | 1 | Optoisolated relay switch to control the water pump power. | IN (`D7`), VCC (`5V`), GND |
| **Submersible Mini Water Pump (5V-12V)** | 1 | Pumps water from the reservoir to the plant pot. | Connected to Relay & Power Source |
| **Silicone Tubing / Hoses** | ~1m | Directs water flow from the pump to the plant. | Attached to Pump Outlet |

---

## 🔋 Power & Miscellaneous

| Item | Qty | Notes |
| :--- | :---: | :--- |
| **External Power Supply / Battery Pack** | 1 | Dedicated 5V/9V supply to safely power the water pump separately from the Arduino USB rail. |
| **Breadboard & Jumper Wires** | Varies | Used for prototyping and clean wiring connections between components. |
| **Plant Pot & Water Reservoir** | 1 set | Container for water and the potted plant being monitored. |

---

## ⚡ Quick Wiring Reference Summary

* **Sensor Power (`VCC`):** Connected to Arduino Digital Pin `D6` (duty-cycled with a 2ms pulse to prevent electrolysis corrosion).
* **Sensor Analog Output:** Connected to Arduino Analog Pin `A0`.
* **Relay Control (`IN`):** Connected to Arduino Digital Pin `D7` (Active-LOW: `LOW` = Pump ON, `HIGH` = Pump OFF).
* **Bluetooth UART:** Transmit/Receive routed through SoftwareSerial on Pins `D10` (RX) and `D11` (TX).
