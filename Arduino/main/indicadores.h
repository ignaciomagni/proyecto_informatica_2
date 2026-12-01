#pragma once
#include <Arduino.h>
#include "config.h"

class Indicadores {
  public:
    Indicadores() : apagarAutomaticamente_(false), encendidosDesde_(0) {}

    void cambiar(bool verde, bool amarillo, bool rojo, bool autoOff) {
      digitalWrite(PIN_LED_VERDE, verde ? HIGH : LOW);
      digitalWrite(PIN_LED_AMARILLO, amarillo ? HIGH : LOW);
      digitalWrite(PIN_LED_ROJO, rojo ? HIGH : LOW);
      apagarAutomaticamente_ = autoOff && (verde || amarillo || rojo);
      encendidosDesde_ = millis();
    }

    void actualizar() {
      if (apagarAutomaticamente_ && millis() - encendidosDesde_ >= LEDS_ESTADOS_MS) {
        cambiar(false, false, false, false);
      }
    }

  private:
    bool apagarAutomaticamente_;
    uint32_t encendidosDesde_;
};