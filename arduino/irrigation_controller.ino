#include <SoftwareSerial.h>

// HC-05 Bluetooth connected to Pins 10 (RX) and 11 (TX)
SoftwareSerial bluetooth(10, 11);

const int sensorPin = A0;
const int sensorPowerPin = 6; // Powers sensor via digital pin to prevent electrolysis
const int relayPin = 7;       // Relay control pin

const int dryValue = 620;  // Clean air test (~615-630)
const int wetValue = 90;   // Clean RO water test (~90)

unsigned long lastMeasureTime = 0;
unsigned long lastSendTime = 0;
const long sendInterval = 1000;    // Send dashboard telemetry every 1 second

// --- WATERING & SAFETY VARIABLES ---
unsigned long pumpActionStartTime = 0;
bool isWateringBurst = false;      
bool isSoaking = false;            
unsigned long soakStartTime = 0;

const unsigned long PUMP_BURST_DURATION = 7000;  // Run pump for 7 seconds per burst after 1st cycle
const unsigned long SOAK_PAUSE_DURATION = 3000;  // Pause for 3 seconds to soak / wait
const unsigned long MAX_TOTAL_WATERING_TIME = 60000; // Absolute safety cutoff (60 seconds total)
unsigned long totalSessionStart = 0;
bool emergencyStop = false;
bool isFirstCycle = true;         // Tracks if this is the very first cycle of the session

int displayMode = 0;              // 0 = Standby, 1 = 1st Cycle (10s), 2 = Subsequent Bursts (7s), 4 = Waiting/Soaking

int currentMoisture = 100;
bool pumpActive = false; // Reported status for dashboard

void setup() {
  Serial.begin(9600);      
  bluetooth.begin(9600);   
  
  pinMode(sensorPowerPin, OUTPUT);
  digitalWrite(sensorPowerPin, LOW);

  pinMode(relayPin, OUTPUT);
  digitalWrite(relayPin, HIGH); // Active-LOW relay (HIGH = OFF)

  delay(1000); 
  Serial.flush();
  Serial.println("System Ready.");
}

void loop() {
  unsigned long currentMillis = millis();

  // --- WATERING STATE MACHINE ---
  if (isWateringBurst) {
    unsigned long activeDuration = isFirstCycle ? 10000 : PUMP_BURST_DURATION;

    // Check if the current burst/continuous time has elapsed
    if (currentMillis - pumpActionStartTime >= activeDuration) {
      digitalWrite(relayPin, HIGH); // Turn pump OFF
      isWateringBurst = false;
      isSoaking = true;             // Enter soak pause
      soakStartTime = currentMillis;
      pumpActive = false; 
      isFirstCycle = false;         // First cycle phase complete
      
      displayMode = 4;              // Mode 4 = Waiting / Soaking time in between
      Serial.println("-> PUMP OFF: Entering 3-second Wait/Soak time (Mode 4)...");
    }
    // Absolute max safety cutoff across all pulses
    else if (currentMillis - totalSessionStart >= MAX_TOTAL_WATERING_TIME) {
      digitalWrite(relayPin, HIGH);
      isWateringBurst = false;
      isSoaking = false;
      emergencyStop = true; 
      pumpActive = false;
      isFirstCycle = false;
      displayMode = 0;
      Serial.println("-> EMERGENCY STOP: Max watering time reached!");
    }
  } 
  else if (isSoaking) {
    displayMode = 4;                // Ensure mode stays 4 during waiting time
    digitalWrite(relayPin, HIGH);   // Ensure relay stays strictly OFF during the wait time
    
    // Wait out the 3-second soak pause, then allow sensor to re-evaluate
    if (currentMillis - soakStartTime >= SOAK_PAUSE_DURATION) {
      isSoaking = false; 
      Serial.println("-> Wait Time Ended. Re-checking soil moisture...");
    }
  }

  // --- SENSOR POLLING & CONTROL ---
  long currentInterval = isWateringBurst ? 200 : 2000;

  if (!isSoaking && (currentMillis - lastMeasureTime >= currentInterval)) {
    lastMeasureTime = currentMillis;

    // Pulse sensor power for 2ms
    digitalWrite(sensorPowerPin, HIGH);
    delayMicroseconds(2000); 
    int rawValue = analogRead(sensorPin);
    digitalWrite(sensorPowerPin, LOW);

    // Sensor disconnection safety check
    if (rawValue <= 5 || rawValue >= 1020) {
      digitalWrite(relayPin, HIGH);
      isWateringBurst = false;
      isSoaking = false;
      pumpActive = false;
      displayMode = 0;
      currentMoisture = 50;
    } else {
      currentMoisture = map(rawValue, dryValue, wetValue, 0, 100);
      currentMoisture = constrain(currentMoisture, 0, 100);

      // Clear emergency stop if moisture is safe
      if (currentMoisture >= 45) {
        emergencyStop = false;
        isFirstCycle = true; 
        displayMode = 0;
      }

      // INSTANT SHUTOFF: If water level reached target during watering, turn off immediately
      if (isWateringBurst && currentMoisture >= 40) {
        digitalWrite(relayPin, HIGH);
        isWateringBurst = false;
        isSoaking = false;
        pumpActive = false;
        isFirstCycle = false;
        displayMode = 0;
        Serial.println("-> TARGET REACHED: Pump stopped instantly!");
      }

      // If dry and not currently watering or soaking, start watering!
      if (!emergencyStop && !isWateringBurst && !isSoaking) {
        if (currentMoisture < 35) {
          isWateringBurst = true;
          pumpActionStartTime = currentMillis;
          totalSessionStart = currentMillis; 
          digitalWrite(relayPin, LOW);  // Pump ON
          pumpActive = true;
          
          if (isFirstCycle) {
            displayMode = 1;            // Mode 1 = 1st Cycle (10 sec continuous)
            Serial.println("-> STARTING Cycle 1 (10s Continuous)...");
          } else {
            displayMode = 2;            // Mode 2 = 7 sec burst (all subsequent bursts use mode 2)
            Serial.println("-> STARTING 7s Burst (Mode 2)...");
          }
        } else if (currentMoisture >= 40) {
          digitalWrite(relayPin, HIGH); // Ensure pump is off
          pumpActive = false;
          isFirstCycle = true; 
          displayMode = 0;
        }
      }
    }
  }

  // --- TELEMETRY TRANSMISSION ---
  if (currentMillis - lastSendTime >= sendInterval) {
    lastSendTime = currentMillis;

    float pumpVoltage = pumpActive ? 4.85 : 5.00;
    int vInt = (int)pumpVoltage;
    int vDec = (int)((pumpVoltage - vInt) * 100);

    // Broadcasts M (Moisture), V (Voltage), P (Pump Status), and C (Mode indicator)
    char payload[40];
    snprintf(payload, sizeof(payload), "M:%d,V:%d.%02d,P:%d,C:%d", currentMoisture, vInt, vDec, pumpActive ? 1 : 0, displayMode);

    if (Serial.availableForWrite() >= 30) {
      Serial.println(payload);
    }
    bluetooth.println(payload);
  }
}
