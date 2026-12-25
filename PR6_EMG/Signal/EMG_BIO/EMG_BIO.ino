/*
 * EMG FILTER & CONTROL - ESP32 (CORREGIDO)
 * Basado en la lógica de Danilo Molina
 * Frecuencia de Muestreo: 300 Hz
 * Filtros: Notch 60Hz + HighPass 20Hz
 */

#include <ESP32Servo.h>

// --- PINES ---
const int emgPin = 15;      // Pin del sensor EMG
const int servoPin = 23;    // Pin del Servo

Servo myServo;

// ===============================================================
// ZONA DE COEFICIENTES (CALCULADOS PARA FS = 300Hz)
// ===============================================================

/* * FILTRO 1: NOTCH 60Hz (Elimina ruido eléctrico)
 * Estructura: Biquad IIR
 */
const float b0 = 0.9565, b1 = -0.5913, b2 = 0.9565;
const float a1 = -0.5913, a2 = 0.9131;

/* * FILTRO 2: HIGHPASS 20Hz (Elimina offset DC y movimiento)
 * Estructura: Butterworth 2do Orden 
 */
const float b0b = 0.7294, b1b = -1.4589, b2b = 0.7294, b3b = 0.0, b4b = 0.0;
const float a1b = -1.4225, a2b = 0.4953, a3b = 0.0, a4b = 0.0;

// Configuración de Media Móvil (Suavizado final)
#define MA_SIZE 15        
float ma_buffer[MA_SIZE];
int ma_index = 0;

// ===============================================================

// Variables de Memoria de los Filtros (RENOMBREADAS PARA EVITAR ERROR 'y1')
// Usamos guion bajo (_1, _2) para no chocar con math.h
float x_1=0, x_2=0, y_1=0, y_2=0;               // Memoria Filtro 1
float x_1b=0, x_2b=0, y_1b=0, y_2b=0;           // Memoria Filtro 2

// Variables de Señal
int signal_raw = 0;
float signal_processed = 0;

// Control de Tiempo
unsigned long lastTime = 0;
const unsigned long sampleTime = 3333; // 3333 us = ~300Hz

void setup() {
  Serial.begin(115200);
  
  myServo.attach(servoPin);
  myServo.write(0);
  
  analogReadResolution(12); // Lectura 0-4095
  
  // Limpiar buffer
  for(int i=0; i<MA_SIZE; i++) ma_buffer[i] = 0;
}

void loop() {
  unsigned long currentTime = micros();

  // Entramos aquí exactamente cada 3.3ms (300Hz)
  if (currentTime - lastTime >= sampleTime) {
    lastTime = currentTime;

    // --- 1. LECTURA ---
    signal_raw = analogRead(emgPin);

    // --- 2. FILTRO NOTCH (60Hz) ---
    // y[n] = b0*x[n] + b1*x[n-1] + b2*x[n-2] - a1*y[n-1] - a2*y[n-2]
    float x_0 = (float)signal_raw;
    
    // Aquí usamos las variables renombradas (x_1, y_1, etc.)
    float y_0 = b0*x_0 + b1*x_1 + b2*x_2 - a1*y_1 - a2*y_2;
    
    // Actualizar historia Filtro 1
    x_2 = x_1; x_1 = x_0;
    y_2 = y_1; y_1 = y_0;

    // --- 3. FILTRO PASA ALTA (20Hz) ---
    // La entrada de este filtro es la salida del anterior (y_0)
    float x_0b = y_0;
    float y_0b = b0b*x_0b + b1b*x_1b + b2b*x_2b - a1b*y_1b - a2b*y_2b;
    
    // Actualizar historia Filtro 2
    x_2b = x_1b; x_1b = x_0b;
    y_2b = y_1b; y_1b = y_0b;

    // --- 4. PROCESAMIENTO DE ENERGÍA (RMS) ---
    float signal_pow = y_0b * y_0b; 

    // --- 5. MEDIA MÓVIL (SUAVIZADO) ---
    ma_buffer[ma_index] = signal_pow;
    ma_index = (ma_index + 1) % MA_SIZE;

    float sum = 0;
    for (int i = 0; i < MA_SIZE; i++) sum += ma_buffer[i];
    
    float mean_pow = sum / MA_SIZE;
    
    // Raíz cuadrada para obtener amplitud lineal (RMS)
    signal_processed = sqrt(mean_pow);

    // --- 6. CONTROL SERVO ---
    // AJUSTA ESTOS UMBRALES SEGÚN TU FUERZA:
    int umbral_reposo = 10;   // Valor mínimo (ruido)
    int umbral_fuerza = 20;  // Valor al hacer fuerza máxima
    
    int angulo = map((long)signal_processed, umbral_reposo, umbral_fuerza, 0, 180);
    
    // Restricciones
    if (angulo < 0) angulo = 0;
    if (angulo > 180) angulo = 180;
    
    myServo.write(angulo);

    // --- 7. VISUALIZACIÓN (SERIAL PLOTTER) ---
    Serial.print(signal_raw);
    Serial.print(",");
    Serial.print(signal_processed + 1000); // Offset naranja
    Serial.print(",");
    Serial.println(angulo * 10); // Escalado para ver el movimiento
  }
}