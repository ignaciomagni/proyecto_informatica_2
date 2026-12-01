#pragma once
#include <Arduino.h>

void enviarMensaje(const String &mensaje) {
  Serial.println(mensaje);
}