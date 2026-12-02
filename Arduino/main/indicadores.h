#pragma once
#include <Arduino.h>
#include "config.h"

// Controla los LEDs de estado (verde, amarillo, rojo) con apagado temporizado opcional
class Indicadores {
  public:
    // Inicializa sin apagado automatico activo ni marca de tiempo previa
    Indicadores() : apagarAutomaticamente_(false), encendidosDesde_(0) {}

    // Establece los tres LEDs y define si se apagaran solos tras LEDS_ESTADOS_MS
    void cambiar(bool verde, bool amarillo, bool rojo, bool autoOff) {
      digitalWrite(PIN_LED_VERDE, verde ? HIGH : LOW);
      digitalWrite(PIN_LED_AMARILLO, amarillo ? HIGH : LOW);
      digitalWrite(PIN_LED_ROJO, rojo ? HIGH : LOW);
      apagarAutomaticamente_ = autoOff && (verde || amarillo || rojo);
      encendidosDesde_ = millis();
    } // cambiar()

    // Apaga automaticamente los LEDs si vencio el tiempo configurado
    void actualizar() {
      if (apagarAutomaticamente_ && millis() - encendidosDesde_ >= LEDS_ESTADOS_MS) {
        cambiar(false, false, false, false);
      } // if (apagarAutomaticamente_ && ...)
    } // actualizar()

  private:
    bool apagarAutomaticamente_;  // Indica si hay un temporizador de apagado activo
    uint32_t encendidosDesde_;    // Marca el tiempo del ultimo cambio de LEDs
}; // class Indicadores {}