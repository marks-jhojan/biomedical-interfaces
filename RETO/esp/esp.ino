const int fsrAnalogPin  = 15;
const int fsrDigitalPin = 23;
const int outPin        = 2;

// Umbral para FSR analógico
int threshold = 1800;       

// Buffer Serial
String inputString = "";
bool stringComplete = false;

void setup() {
  Serial.begin(115200);

  pinMode(outPin, OUTPUT);
  digitalWrite(outPin, LOW);

  pinMode(fsrDigitalPin, INPUT_PULLUP);

  Serial.println("ESP32 listo: FSR analog (GPIO15) + FSR digital (GPIO5) + salida (GPIO2)");
  Serial.println("Comando: =valor (0-4095) para cambiar threshold");
}

void loop() {
  // ---- Lectura analógica ----
  int fsrValue = analogRead(fsrAnalogPin);
  int pressedA = (fsrValue > threshold) ? 1 : 0;


  int pressedD = (digitalRead(fsrDigitalPin) == LOW) ? 1 : 0;

  int out = (pressedA == 1 || pressedD == 1) ? 1 : 0;
  digitalWrite(outPin, out ? HIGH : LOW);

  // ---- Envío a MATLAB ----
  Serial.print(fsrValue);
  Serial.print(",");
  Serial.println(pressedD);

  delay(50);

  // ---- Procesar comandos Serial ----
  if (stringComplete) {
    processCommand(inputString);
    inputString = "";
    stringComplete = false;
  }
}

// Captura serial línea por línea
void serialEvent() {
  while (Serial.available()) {
    char inChar = (char)Serial.read();

    if (inChar == '\n') {
      stringComplete = true;
    } else {
      inputString += inChar;
    }
  }
}


void processCommand(String cmd) {
  cmd.trim();

  if (cmd.startsWith("=")) {
    long newThreshold = cmd.substring(1).toInt(); // permite cualquier entero

    if (newThreshold >= 0 && newThreshold <= 4095) {
      threshold = (int)newThreshold;
      Serial.print("Nuevo threshold: ");
      Serial.println(threshold);
    } else {
      Serial.println("Valor fuera de rango. Usa 0..4095");
    }
  } else {
    Serial.println("Comando invalido. Usa =valor");
  }
}
