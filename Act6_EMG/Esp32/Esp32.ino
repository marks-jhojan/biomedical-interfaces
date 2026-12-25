// --- Definición de Pines y Constantes ---
const int pinEMG = 15;      // Entrada analógica del sensor EMG
const int pinLedSync = 23;  // Salida para LED de sincronización visual

const int Fs = 1000;        // Frecuencia de muestreo (Hz)
const unsigned long periodoMicros = 1000000 / Fs; // Periodo de muestreo en microsegundos

unsigned long tiempoAnterior = 0;

void setup() {
  // Inicialización de la comunicación serial
  Serial.begin(115200); 

  // Configuración de puertos I/O
  pinMode(pinEMG, INPUT);
  pinMode(pinLedSync, OUTPUT);

  // Genera 3 parpadeos antes de iniciar la transmisión continua
  for(int i=0; i<3; i++){
    digitalWrite(pinLedSync, HIGH);
    delay(300);
    digitalWrite(pinLedSync, LOW);
    delay(300);
  }
  
  // Indicador de estado: LED encendido durante la captura de datos
  digitalWrite(pinLedSync, HIGH); 
}

void loop() {
  unsigned long tiempoActual = micros();

  // Control de t iempo para garantizar frecuencia de muestreo estable (1 kHz)
  if (tiempoActual - tiempoAnterior >= periodoMicros) {
    tiempoAnterior = tiempoActual;

    // Lectura del ADC y transmisión de datos por puerto serial
    int valor = analogRead(pinEMG);
    Serial.println(valor);
  }
}