#include <Arduino.h>
#include <Wire.h>
#include <SPI.h>
#include <Adafruit_GFX.h>
#include <Adafruit_SSD1306.h>

#define OLED_WIDTH 128
#define OLED_HEIGHT 64

Adafruit_SSD1306 display(OLED_WIDTH, OLED_HEIGHT, &Wire, -1);

// Pin Definitions (Arduino Nano V3 ATmega328P Supermini - 24-pin U-layout)
const int pinSensor1 = A0;            // A0 -> S49E Hall Sensor 1
const int pinSensor2 = A1;            // A1 -> S49E Hall Sensor 2
const int pinButton  = 3;             // D3 -> Calibration Button (Active LOW; D2 is internal RGB LEDs)
const int pinBuzzer  = 8;             // D8 -> SFM-20B Active Buzzer (+)
const int pinStatusLED = LED_BUILTIN; // D13 -> On-board Status LED
// Hardware I2C OLED: SDA -> A4, SCL -> A5

float differentialOffset = 0.0;
const int threshold = 10;            // 10-bit ADC (0-1023) differential gradient threshold
const bool muteBuzzer = true;        // Set to false to enable audible buzzer alerts

void calibrate();

void setup() {
  Serial.begin(115200);
  pinMode(pinButton, INPUT_PULLUP);
  pinMode(pinBuzzer, OUTPUT);
  pinMode(pinStatusLED, OUTPUT);

  Wire.begin(); // Uses A4 (SDA) and A5 (SCL) on ATmega328P
  Wire.setWireTimeout(3000, true); // Prevent I2C hang if SDA/SCL is disconnected

  // Auto-detect SSD1306 I2C address (0x3C or 0x3D)
  uint8_t oledAddr = 0x3C;
  Wire.beginTransmission(0x3C);
  if (Wire.endTransmission() != 0) {
    Wire.beginTransmission(0x3D);
    if (Wire.endTransmission() == 0) {
      oledAddr = 0x3D;
    } else {
      Serial.println(F("ERROR: No OLED found at 0x3C or 0x3D! Check A4(SDA), A5(SCL), VCC, GND."));
    }
  }
  Serial.print(F("OLED I2C addr: 0x"));
  Serial.println(oledAddr, HEX);

  if (!display.begin(SSD1306_SWITCHCAPVCC, oledAddr)) {
    Serial.println(F("ERROR: SSD1306 allocation failed!"));
  }
  display.setTextColor(SSD1306_WHITE);

  calibrate();
}

void loop() {
  if (digitalRead(pinButton) == LOW) {
    calibrate();
    delay(300);
  }

  // Interleaved oversampling to minimize phase lag between sensors
  long sum1 = 0, sum2 = 0;
  for (int i = 0; i < 20; i++) {
    sum1 += analogRead(pinSensor1);
    sum2 += analogRead(pinSensor2);
    delayMicroseconds(100);
  }

  float read1 = sum1 / 20.0;
  float read2 = sum2 / 20.0;

  // DIFFERENTIAL SUBTRACTION: Rejects lift-off, vibration, and background drift
  int gradient = abs((int)((read1 - read2) - differentialOffset));
  bool defectDetected = (gradient > threshold);

  // USB Serial Telemetry (Arduino Serial Plotter & CSV compatible)
  Serial.print(F("S1:"));
  Serial.print(read1, 1);
  Serial.print(F(",S2:"));
  Serial.print(read2, 1);
  Serial.print(F(",Grad:"));
  Serial.print(gradient);
  Serial.print(F(",Lim:"));
  Serial.print(threshold);
  Serial.print(F(",Defect:"));
  Serial.println(defectDetected ? 1 : 0);

  // Output Alerts
  digitalWrite(pinBuzzer, (!muteBuzzer && defectDetected) ? HIGH : LOW);
  digitalWrite(pinStatusLED, defectDetected ? HIGH : LOW);

  // Graphical OLED Display
  display.clearDisplay();
  display.setTextSize(2);
  display.setCursor(0, 0);
  display.print(defectDetected ? F("! CRACK !") : F("OK - GRAD"));

  display.setTextSize(1);
  display.setCursor(0, 24);
  display.print(F("Diff: "));
  display.print(gradient);
  display.print(F("  (Lim: "));
  display.print(threshold);
  display.print(F(")"));

  display.drawRect(0, 38, 128, 18, SSD1306_WHITE);
  int barWidth = map(constrain(gradient, 0, threshold * 2), 0, threshold * 2, 0, 124);
  display.fillRect(2, 40, barWidth, 14, SSD1306_WHITE);
  display.drawLine(64, 35, 64, 59, SSD1306_WHITE);

  display.display();
  delay(15);
}

void calibrate() {
  digitalWrite(pinStatusLED, HIGH);

  display.clearDisplay();
  display.setTextSize(1);
  display.setCursor(22, 28);
  display.print(F("CALIBRATING..."));
  display.display();

  long diffSum = 0;
  for (int i = 0; i < 80; i++) {
    int s1 = analogRead(pinSensor1);
    int s2 = analogRead(pinSensor2);
    diffSum += (s1 - s2);
    delay(5);
  }
  differentialOffset = diffSum / 80.0;

  if (!muteBuzzer) {
    digitalWrite(pinBuzzer, HIGH);
    delay(80);
    digitalWrite(pinBuzzer, LOW);
  }
  digitalWrite(pinStatusLED, LOW);
}

