# Interfaces biomédicas

| Carpeta | Contenido |
|---|---|
| `ACT1_BIO`, `ACT2_BIO` | Interfaces de MATLAB para la carga del codo y el centro de gravedad de la pierna |
| `Act6_EMG` | Adquisición de EMG con ESP32 y procesamiento en MATLAB |
| `Act7_Analisis` | Análisis de una marcha con hemiparesia en OpenSim |
| `PR2_BIO` | Capturas de músculos y movimientos en OpenSim |
| `PR6_EMG` | Filtro de EMG en ESP32 que mueve un servo |
| `PR7_FLEX` | Sensor de flexión que mueve un servo |
| `RETO` | Interfaz de MATLAB, sensor de fuerza con ESP32 y programa de PLC |

Las fotos corporales, videos, señales y datos de movimiento no se incluyen, así que `procesar.m` necesita datos propios. Es material de estudio, no un dispositivo médico. En esta copia no se volvió a ejecutar nada en MATLAB.

**Crédito:** el filtro de `PR6_EMG` se basa en la lógica de Danilo Molina, según su propio código.

## English summary

Coursework on biomedical interfaces: EMG acquisition and filtering with ESP32, flex and force sensors, MATLAB GUIs and OpenSim analysis. Body photos, videos and recorded signals are not included. Study material, not a medical device. The `PR6_EMG` filter is based on logic by Danilo Molina.
