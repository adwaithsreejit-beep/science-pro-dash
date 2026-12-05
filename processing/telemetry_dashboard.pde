import processing.serial.*;
import javax.swing.JOptionPane;

Serial myPort;
String activeConnectionLabel = "DEMO MODE";
String selectedPortName = ""; // Global variable to store chosen port

int moisture = 0;
float displayMoisture = 0.0;
float voltage = 5.00;
int pumpStatus = 0;
String telemetryTape = "Waiting for telemetry...";

// Connection watchdog variables
int lastPacketTime = 0;
int signalStrength = 0; // 0 to 8 bars

color backgroundColor = color(34, 39, 34);
color shellColor = color(221, 216, 184);
color shellHighlight = color(243, 237, 208);
color panelColor = color(158, 66, 34);
color panelHighlight = color(190, 91, 48);
color bezelColor = color(103, 129, 111);
color faceColor = color(238, 229, 193);
color inkColor = color(35, 37, 28);
color mutedInk = color(104, 93, 65);
color needleColor = color(37, 39, 30);
color dryColor = color(194, 67, 48);
color cautionColor = color(215, 171, 49);
color wetColor = color(83, 139, 83);
color lampOn = color(112, 238, 69);
color lampOff = color(89, 70, 43);

PFont uiFont;
PFont displayFont;
PFont tickerFont;

void setup() {
  size(1100, 650);
  smooth(4);
  
  // Throttle frame rate to 10 fps to ease USB/Serial strain and prevent buffer flooding
  frameRate(10);
  
  uiFont = createFont("SansSerif", 16);
  displayFont = createFont("Monospaced", 25);
  tickerFont = createFont("Monospaced", 19);
  textFont(uiFont);

  String[] options = {"USB Connection (COM6)", "Bluetooth Connection (COM8)", "Demo Mode"};
  int choice = JOptionPane.showOptionDialog(
    null,
    "Choose your telemetry source:",
    "Smart Plant Monitor - Connection Setup",
    JOptionPane.DEFAULT_OPTION,
    JOptionPane.QUESTION_MESSAGE,
    null,
    options,
    options[0]
  );

  String targetPort = "";
  if (choice == 0) {
    targetPort = "COM6";
  } else if (choice == 1) {
    targetPort = "COM8";
  }

  if (!targetPort.equals("")) {
    selectedPortName = targetPort; // Save target port globally
    boolean portFound = false;
    println("Available serial ports:");
    println(Serial.list());
    
    for (String portName : Serial.list()) {
      if (portName.equalsIgnoreCase(targetPort)) {
        try {
          myPort = new Serial(this, portName, 9600);
          myPort.bufferUntil('\n');
          portFound = true;
          activeConnectionLabel = targetPort + " OK";
          signalStrength = 8;
          lastPacketTime = millis();
          
          // CRITICAL: Clear out any old queued startup garbage immediately
          myPort.clear();
          
          println("Connected successfully to " + portName);
          break;
        } catch (Exception e) {
          println("Error opening port " + portName);
        }
      }
    }
    if (!portFound) {
      println("Port " + targetPort + " not found. Falling back to Demo mode.");
      activeConnectionLabel = "DEMO (NOT FOUND)";
      signalStrength = 0;
    }
  } else {
    activeConnectionLabel = "DEMO MODE";
    signalStrength = 0;
    println("Running in Demo Mode.");
  }
}

void draw() {
  displayMoisture = lerp(displayMoisture, moisture, 0.15);

  // Connection Watchdog: If connected to a port but no data received for 3 seconds, mark as disconnected
  if (myPort != null && !activeConnectionLabel.equals("DEMO MODE")) {
    if (millis() - lastPacketTime > 3000) {
      activeConnectionLabel = "DISCONNECTED";
      signalStrength = 0; // Drop bars down
    }
  }

  background(backgroundColor);
  drawEnclosure();
  drawHeader();

  drawGaugeCard(82, 105, 445, 372, true);
  drawGaugeCard(573, 105, 445, 372, false);
  drawSideControls();

  drawPumpPanel(573, 489, 214, 75);
  drawLinkPanel(799, 489, 219, 75);
  drawTelemetryStrip(82, 577, 936, 48);
}

void drawEnclosure() {
  noStroke();
  fill(17, 21, 18);
  rect(13, 13, width - 26, height - 26, 34);
  fill(shellColor);
  rect(18, 12, width - 36, height - 24, 34);
  fill(shellHighlight);
  rect(27, 21, width - 54, height - 42, 27);

  drawVent(47, 150);
  drawVent(47, 337);
  drawVent(width - 73, 150);
  drawVent(width - 73, 337);
}

void drawSideControls() {
  fill(color(205, 197, 158));
  ellipse(1047, 448, 55, 55);
  fill(color(95, 88, 63));
  ellipse(1047, 448, 40, 40);
  fill(color(40, 41, 32));
  ellipse(1047, 448, 30, 30);
  stroke(color(204, 190, 140));
  strokeWeight(3);
  line(1047, 448, 1055, 433);
  noStroke();
  fill(color(109, 45, 37));
  ellipse(1047, 493, 20, 20);
}

void drawVent(float x, float y) {
  stroke(color(125, 119, 91));
  strokeWeight(4);
  for (int i = 0; i < 10; i++) {
    line(x, y + i * 14, x + 36, y + i * 14);
  }
  stroke(color(245, 239, 207));
  strokeWeight(1);
  for (int i = 0; i < 10; i++) {
    line(x, y + i * 14 + 3, x + 36, y + i * 14 + 3);
  }
  noStroke();
}

void drawHeader() {
  noStroke();
  fill(color(98, 43, 26));
  rect(153, 27, 794, 57, 17);
  fill(panelColor);
  rect(158, 25, 784, 54, 15);
  fill(color(244, 224, 172));
  textAlign(CENTER, CENTER);
  textSize(28);
  text("SMART PLANT MONITOR - TELEMETRY DASHBOARD", width / 2, 52);
}

void drawGaugeCard(int x, int y, int w, int h, boolean moistureGauge) {
  noStroke();
  fill(color(123, 115, 84));
  rect(x + 2, y + 5, w, h, 23);
  fill(shellHighlight);
  rect(x, y, w, h, 23);
  fill(panelColor);
  rect(x + 8, y + 8, w - 16, h - 16, 20);
  fill(panelHighlight);
  rect(x + 13, y + 13, w - 26, h - 26, 17);

  drawScrew(x + 24, y + 24);
  drawScrew(x + w - 24, y + 24);
  drawScrew(x + 24, y + h - 24);
  drawScrew(x + w - 24, y + h - 24);

  float cx = x + w / 2;
  float cy = y + 188;
  float outerD = 335;

  noStroke();
  fill(color(75, 92, 75));
  ellipse(cx, cy, outerD + 12, outerD + 12);
  fill(bezelColor);
  ellipse(cx, cy, outerD, outerD);
  fill(color(161, 170, 139));
  ellipse(cx, cy, outerD - 13, outerD - 13);
  fill(faceColor);
  ellipse(cx, cy, outerD - 28, outerD - 28);

  float maxValue = moistureGauge ? 100 : 10;
  drawScale(cx, cy, maxValue, moistureGauge);

  float currentValue = moistureGauge ? displayMoisture : voltage;
  drawNeedle(cx, cy + 6, currentValue, maxValue);
  drawHub(cx, cy + 6);

  fill(inkColor);
  textAlign(CENTER, CENTER);
  textSize(15);
  if (moistureGauge) {
    text("SOIL MOISTURE", cx, cy + 70);
  } else {
    text("SYSTEM VOLTAGE (V)", cx, cy + 70);
  }

  drawDigitalReadout(cx, y + 310, moistureGauge);
}

void drawScale(float cx, float cy, float maxValue, boolean moistureGauge) {
  float arcRadius = 142;
  strokeCap(ROUND);
  noFill();

  if (moistureGauge) {
    drawColoredArc(cx, cy, arcRadius, 0, 35, maxValue, dryColor);
    drawColoredArc(cx, cy, arcRadius, 35, 60, maxValue, cautionColor);
    drawColoredArc(cx, cy, arcRadius, 60, 100, maxValue, wetColor);
  } else {
    drawColoredArc(cx, cy, arcRadius, 0, 2, maxValue, dryColor);
    drawColoredArc(cx, cy, arcRadius, 2, 4, maxValue, cautionColor);
    drawColoredArc(cx, cy, arcRadius, 4, 10, maxValue, wetColor);
  }

  for (int i = 0; i <= 20; i++) {
    float angle = map(i, 0, 20, 150, 390);
    float outerR = 163;
    boolean major = i % 2 == 0;
    float innerR = major ? 139 : 150;
    stroke(inkColor);
    strokeWeight(major ? 2.4 : 1.2);
    line(
      cx + cos(radians(angle)) * outerR,
      cy + sin(radians(angle)) * outerR,
      cx + cos(radians(angle)) * innerR,
      cy + sin(radians(angle)) * innerR
    );

    int labelEvery = moistureGauge ? 2 : 4;
    if (i % labelEvery == 0) {
      int label = moistureGauge ? i * 5 : i / 2;
      float labelR = 119;
      fill(inkColor);
      noStroke();
      textAlign(CENTER, CENTER);
      textSize(16);
      text(
        str(label),
        cx + cos(radians(angle)) * labelR,
        cy + sin(radians(angle)) * labelR
      );
    }
  }

  fill(mutedInk);
  textAlign(CENTER, CENTER);
  textSize(11);
  if (moistureGauge) {
    text("DRY", cx - 88, cy - 48);
    text("MOIST", cx, cy - 98);
    text("WET", cx + 88, cy - 48);
  } else {
    text("BATTERY", cx - 83, cy - 48);
    text("USB", cx, cy - 98);
    text("EXTERNAL", cx + 83, cy - 48);
  }
}

void drawColoredArc(float cx, float cy, float radius, float startValue, float endValue, float maxValue, color arcColor) {
  float startAngle = radians(map(startValue, 0, maxValue, 150, 390));
  float endAngle = radians(map(endValue, 0, maxValue, 150, 390));
  noFill();
  stroke(arcColor);
  strokeWeight(13);
  strokeCap(ROUND);
  arc(cx, cy, radius * 2, radius * 2, startAngle, endAngle);
}

void drawNeedle(float cx, float cy, float value, float maxValue) {
  float angle = radians(map(constrain(value, 0, maxValue), 0, maxValue, 150, 390));
  float tipX = cx + cos(angle) * 112;
  float tipY = cy + sin(angle) * 112;
  stroke(0, 70);
  strokeWeight(8);
  line(cx + 2, cy + 3, tipX + 2, tipY + 3);
  stroke(needleColor);
  strokeWeight(6);
  line(cx, cy, tipX, tipY);
  noStroke();
}

void drawHub(float x, float y) {
  noStroke();
  fill(color(27, 30, 25));
  ellipse(x, y, 34, 34);
  fill(color(65, 67, 53));
  ellipse(x - 4, y - 4, 12, 12);
}

void drawDigitalReadout(float cx, float y, boolean moistureGauge) {
  noStroke();
  fill(color(76, 80, 57));
  rect(cx - 57, y + 3, 114, 43, 8);
  fill(color(181, 190, 147));
  rect(cx - 53, y, 106, 39, 6);
  fill(color(45, 57, 39));
  rect(cx - 47, y + 5, 94, 29, 3);
  fill(color(191, 220, 159));
  textAlign(CENTER, CENTER);
  textFont(displayFont);
  if (moistureGauge) {
    text(nf(constrain(displayMoisture, 0, 100), 2, 1), cx, y + 20);
  } else {
    text(nf(voltage, 1, 2), cx, y + 20);
  }
  textFont(uiFont);
}

void drawScrew(float x, float y) {
  noStroke();
  fill(color(91, 84, 63));
  ellipse(x, y, 15, 15);
  stroke(color(48, 47, 37));
  strokeWeight(2);
  line(x - 4, y - 4, x + 4, y + 4);
  noStroke();
}

void drawPumpPanel(float x, float y, float w, float h) {
  drawSmallPanel(x, y, w, h);
  fill(shellHighlight);
  textAlign(CENTER, CENTER);
  textSize(16);
  text("PUMP STATUS", x + w / 2, y + 16);

  boolean active = pumpStatus != 0;
  drawLamp(x + 48, y + 49, active ? lampOn : lampOff, active);
  drawLamp(x + 143, y + 49, active ? lampOff : cautionColor, !active);
  fill(shellHighlight);
  textAlign(LEFT, CENTER);
  textSize(12);
  text("ACTIVE", x + 65, y + 49);
  text("STANDBY", x + 156, y + 49);
}

void drawLinkPanel(float x, float y, float w, float h) {
  drawSmallPanel(x, y, w, h);
  fill(shellHighlight);
  textAlign(CENTER, CENTER);
  textSize(15);
  text("SERIAL LINK", x + w / 2, y + 16);

  for (int i = 0; i < 8; i++) {
    float barH = 8 + i * 3;
    boolean lit = (i < signalStrength);
    fill(lit ? wetColor : color(91, 96, 73));
    rect(x + 23 + i * 15, y + 55 - barH, 10, barH, 2);
  }
  fill(shellHighlight);
  textAlign(LEFT, CENTER);
  textSize(10);
  text(activeConnectionLabel, x + 157, y + 48);
}

void drawSmallPanel(float x, float y, float w, float h) {
  noStroke();
  fill(color(125, 113, 81));
  rect(x + 2, y + 3, w, h, 16);
  fill(shellHighlight);
  rect(x, y, w, h, 16);
  fill(panelColor);
  rect(x + 6, y + 6, w - 12, h - 12, 13);
}

void drawLamp(float x, float y, color lampColor, boolean lit) {
  noStroke();
  fill(color(74, 56, 38));
  ellipse(x, y, 31, 31);
  fill(lampColor);
  ellipse(x, y, lit ? 23 : 19, lit ? 23 : 19);
  if (lit) {
    fill(255, 245, 204, 120);
    ellipse(x - 4, y - 4, 7, 7);
  }
}

void drawTelemetryStrip(float x, float y, float w, float h) {
  noStroke();
  fill(color(91, 85, 63));
  rect(x, y, w, h, 12);
  fill(color(27, 41, 27));
  rect(x + 7, y + 6, w - 14, h - 12, 8);
  fill(color(164, 209, 137));
  textAlign(LEFT, CENTER);
  textFont(tickerFont);
  text(telemetryTape, x + 17, y + h / 2);
  textFont(uiFont);
}

void serialEvent(Serial port) {
  String line = port.readStringUntil('\n');
  if (line == null) {
    return;
  }

  // IGNORE everything during the first 2 seconds while Arduino boots up and settles
  if (millis() < 2000) {
    return;
  }

  line = trim(line);
  if (line.length() == 0) {
    return;
  }

  line = line.replaceAll("[^\\p{ASCII}]", "");
  line = trim(line);
  
  // STRICT FILTER: Only parse lines that look like valid telemetry packets
  if (line.length() == 0 || !line.contains("M:") || !line.contains(",V:") || !line.contains(",P:")) {
    return;
  }

  // Valid packet received: update watchdog and signal bars
  lastPacketTime = millis();
  signalStrength = 8;
  
  if (activeConnectionLabel.equals("DISCONNECTED")) {
    activeConnectionLabel = selectedPortName + " OK";
  }

  int nextMoisture = moisture;
  float nextVoltage = voltage;
  int nextPumpStatus = pumpStatus;

  try {
    String[] tokens = split(line, ',');
    for (String token : tokens) {
      String[] keyValue = split(token, ':');
      if (keyValue.length != 2) {
        continue;
      }

      String key = trim(keyValue[0]);
      String value = trim(keyValue[1]);
      if (key.equals("M")) {
        nextMoisture = int(Float.parseFloat(value));
      } else if (key.equals("V")) {
        nextVoltage = Float.parseFloat(value);
      } else if (key.equals("P")) {
        nextPumpStatus = int(Float.parseFloat(value));
      }
    }
  } catch (NumberFormatException e) {
    println("Invalid telemetry payload: " + line);
    return;
  }

  moisture = constrain(nextMoisture, 0, 100);
  voltage = max(0, nextVoltage);
  pumpStatus = nextPumpStatus;
  telemetryTape += "   " + line;
  if (telemetryTape.length() > 74) {
    telemetryTape = telemetryTape.substring(telemetryTape.length() - 74);
  }
}
