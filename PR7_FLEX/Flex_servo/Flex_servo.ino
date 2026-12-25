#include <ESP32Servo.h>

// --- Definición de Pines ---
const int flexPin = 15;    
const int servoPin = 23;   

// Pines para los LEDs
const int ledVerde = 18;   // Flexión Baja
const int ledAmarillo = 19;// Flexión Media
const int ledRojo = 21;    // Flexión Alta

// --- Objetos y Variables ---
Servo myServo;


int vMin = 0; // Valor con el dedo estirado 
int vMax = 4095; // Valor con el dedo totalmente flexionado

void setup() {
  Serial.begin(115200);

  // Configuración de Servo
  myServo.attach(servoPin); 
  
  // Configuración de LEDs
  pinMode(ledVerde, OUTPUT);
  pinMode(ledAmarillo, OUTPUT);
  pinMode(ledRojo, OUTPUT);
  
  // Configuración de entrada
  pinMode(flexPin, INPUT);
}


void loop() {
  int adcValue = analogRead(flexPin);
  
  Serial.print("Sensor: ");
  Serial.print(adcValue);

  // --- MAPEO INVERTIDO ---
  int angulo = map(adcValue, vMax, vMin, 0, 180);
  angulo = constrain(angulo, 0, 180);

  myServo.write(angulo);
  Serial.print(" | Angulo: ");
  Serial.println(angulo);

  // 3. Control de LEDs por rangos (Actividad 2 [cite: 86])
  digitalWrite(ledVerde, LOW);
  digitalWrite(ledAmarillo, LOW);
  digitalWrite(ledRojo, LOW);

  if (angulo < 60) {
    // Flexión Baja -> LED Verde [cite: 87]
    digitalWrite(ledVerde, HIGH);
  } 
  else if (angulo >= 60 && angulo < 160) {
    // Flexión Media -> LED Amarillo [cite: 88]
    digitalWrite(ledAmarillo, HIGH);
  } 
  else {
    // Flexión Alta (Mayor a 120) -> LED Rojo [cite: 90]
    digitalWrite(ledRojo, HIGH);
  }

  delay(100);
}