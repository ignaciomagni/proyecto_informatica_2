#pragma once
#include <Arduino.h>

// Mapeo de pines GPIO en ESP32 para actuadores, sensores y modulos
const uint8_t PIN_LUZ_1 = 15;
const uint8_t PIN_LUZ_2 = 16;
const uint8_t PIN_LUZ_3 = 17;
const uint8_t PIN_PUERTA = 14;
const uint8_t PIN_RFID_SS = 5;
const uint8_t PIN_RFID_RST = 22;
const uint8_t PIN_LED_VERDE = 32;
const uint8_t PIN_LED_AMARILLO = 33;
const uint8_t PIN_LED_ROJO = 25;
const uint8_t PIN_SERVO = 2;
const uint8_t PIN_BOTON_INTERIOR = 12;
const uint8_t PIN_DHT = 4;
const uint8_t PIN_BUZZER = 13;

// Parametros de comunicacion
const uint32_t VELOCIDAD_SERIAL = 115200;

// Parametros de tiempos (ms)
const uint32_t INTERVALO_DHT_MS = 2500;
const uint32_t DEBOUNCE_MS = 40;
const uint32_t DURACION_DESBLOQUEO_MS = 3500;
const uint32_t DURACION_REGISTRO_MS = 30000;
const uint32_t RFID_COOLDOWN_MS = 1200;
const uint32_t LEDS_ESTADOS_MS = 2000;

// Parametros de limites
const size_t USUARIOS_MAX = 100;
const size_t LINEA_SERIAL_MAX = 2200;

// Parametros de angulos del servo
const int ANGULO_CIERRE_SERVO = 0;
const int ANGULO_ABIERTO_SERVO = 90;