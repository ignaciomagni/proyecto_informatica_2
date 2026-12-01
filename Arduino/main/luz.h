#pragma once
#include <Arduino.h>

class Luz {
  public:
    Luz(uint8_t pin) : pin_(pin), encendida_(false) {}

    void iniciar() {
      pinMode(pin_, OUTPUT);
      establecer(false);
    }

    void establecer(bool encendida) {
      encendida_ = encendida;
      digitalWrite(pin_, encendida_ ? HIGH : LOW);
    }

    bool estaEncendida() const {
       return encendida_;
    }

  private:
    uint8_t pin_;
    bool encendida_;
};