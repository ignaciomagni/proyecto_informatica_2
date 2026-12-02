#pragma once
#include <Arduino.h>

// Envia una línea o respuesta por el puerto serie principal
void enviarMensaje(const String &mensaje) {
  Serial.println(mensaje);
} // enviarMensaje()