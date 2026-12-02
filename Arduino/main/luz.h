#pragma once
#include <Arduino.h>

// Encapsula el control de una salida digital asociada a una luz
class Luz {
  public:
    // Inicializa el pin asignado y el estado logico apagado
    Luz(uint8_t pin) : pin_(pin), encendida_(false) {}

    // Configura el pin como salida y garantiza que inicie apagada
    void iniciar() {
      pinMode(pin_, OUTPUT);
      establecer(false);
    } // iniciar()

    // Aplica el estado deseado y lo guarda
    void establecer(bool encendida) {
      encendida_ = encendida;
      digitalWrite(pin_, encendida_ ? HIGH : LOW);
    } // establecer()

    // Devuelve true si la luz figura como encendida
    bool estaEncendida() const {
       return encendida_;
    } // estaEncendida()

  private:
    uint8_t pin_;     // Pin conectado a la luz o rele 
    bool encendida_;  // Ultimo estado logico establecido
}; // class Luz {}