#include <SPI.h>
#include <MFRC522.h>
#include <DHT.h>
#include <ESP32Servo.h>

#include "config.h"
#include "estadoSistema.h"
#include "comunicacion.h"
#include "luz.h"
#include "indicadores.h"
#include "usuarios.h"

MFRC522 rfid(PIN_RFID_SS, PIN_RFID_RST);
DHT dht(PIN_DHT, DHT11);
Servo cerradura;

Luz luces[3] = {Luz(PIN_LUZ_1), Luz(PIN_LUZ_2), Luz(PIN_LUZ_3)};
Indicadores indicadores;

EstadoSistema estadoSistema = INICIALIZANDO;
bool cerraduraAbierta = false;
uint32_t registroEmpezo = 0;
uint32_t desbloqueoEmpezo = 0;
uint32_t ultimoDht = 0;
uint32_t ultimoRfid = 0;
uint32_t ultimaPuerta = 0;
uint32_t ultimoBoton = 0;
bool ultimaLecturaBoton = HIGH;
bool estadoBoton = HIGH;
bool ultimoEstadoPuerta = HIGH;
bool estadoPuerta = HIGH;
String lineaComando;
bool serialOverflow = false;

void cambiarLeds(bool verde, bool amarillo, bool rojo, bool autoOff) {
  indicadores.cambiar(verde, amarillo, rojo, autoOff);
}
void cambiarEstadoLeds(bool verde, bool amarillo, bool rojo) {
  cambiarLeds(verde, amarillo, rojo, true);
}
void mantenerEstadoLeds(bool verde, bool amarillo, bool rojo) {
  cambiarLeds(verde, amarillo, rojo, false);
}
void beep(uint16_t frecuencia, uint16_t duracion) {
  tone(PIN_BUZZER, frecuencia, duracion);
}
void actualizarEstadoLeds() {
  indicadores.actualizar();
}
void cambiarEstadoSistema(EstadoSistema nuevoEstado) {
  estadoSistema = nuevoEstado;
}
bool estaRegistrando() {
  return estadoSistema == REGISTRANDO_TARJETA;
}
void bloquearPuerta() {
  cerradura.write(ANGULO_CIERRE_SERVO);
  cerraduraAbierta = false;
  if (!estaRegistrando()) {
    cambiarEstadoLeds(false, false, false);
  }
  enviarMensaje("CERRADURA=CERRADA");
}
void desbloquearPuerta(const String &razon) {
  cerradura.write(ANGULO_ABIERTO_SERVO);
  cerraduraAbierta = true;
  desbloqueoEmpezo = millis();
  mantenerEstadoLeds(true, false, false);
  beep(1800, 100);
  enviarMensaje("CERRADURA=ABIERTA,RAZON=" + razon);
}
void reemplazarUsuarios(String csv) {
  cargarListaUsuarios(csv);
  if (!estaRegistrando()) cambiarEstadoSistema(OPERATIVO);
  enviarMensaje("USUARIOS_SINCRONIZADOS=" + String(cantidadAutorizadas));
}
void cambiarLuz(uint8_t index, bool estado) {
  if (index > 2) return;
  luces[index].establecer(estado);
  enviarMensaje("LUZ" + String(index + 1) + "=" + (estado ? "ENCENDIDA" : "APAGADA"));
}
void recibirComando(String linea) {
  linea.trim();
  if (!linea.length()) return;
  int igual = linea.indexOf('=');
  String comando = igual >= 0 ? linea.substring(0, igual) : linea;
  String valor = igual >= 0 ? linea.substring(igual + 1) : "";
  comando.trim();
  valor.trim();
  comando.toUpperCase();
  if (comando == "PING") enviarMensaje("PONG");
  else if (comando == "USUARIOS") reemplazarUsuarios(valor);
  else if (comando == "REGISTRAR") {
    cambiarEstadoSistema(REGISTRANDO_TARJETA);
    registroEmpezo = millis();
    mantenerEstadoLeds(false, true, false);
    enviarMensaje("REGISTRO=LISTO");
  } else if (comando == "CANCELAR_REGISTRO") {
    cambiarEstadoSistema(usuariosConocidos ? OPERATIVO : ESPERANDO_USUARIOS);
    cambiarEstadoLeds(false, false, false);
    enviarMensaje("REGISTRO=CANCELADO");
  } else if (comando == "LUZ1") cambiarLuz(0, valor == "ENCENDIDA" || valor == "1");
  else if (comando == "LUZ2") cambiarLuz(1, valor == "ENCENDIDA" || valor == "1");
  else if (comando == "LUZ3") cambiarLuz(2, valor == "ENCENDIDA" || valor == "1");
  else if (comando == "ABRIR") desbloquearPuerta("APP");
  else if (comando == "CERRAR") bloquearPuerta();
  else if (comando == "ESTADO") {
    enviarMensaje("PUERTA=" + String(estadoPuerta == LOW ? "ABIERTA" : "CERRADA"));
    enviarMensaje("CERRADURA=" + String(cerraduraAbierta ? "ABIERTA" : "CERRADA"));
    for (int i = 0; i < 3; i++) {
      enviarMensaje("LUZ" + String(i+1) + "=" + (luces[i].estaEncendida() ? "ENCENDIDA" : "APAGADA"));
    }
  } else enviarMensaje("ERROR=COMANDO_DESCONOCIDO," + comando);
}
void leerComandoSerial() {
  while (Serial.available()) {
    char c = (char)Serial.read();
    if (c == '\n') {
      if (serialOverflow) enviarMensaje("ERROR=LINEA_MUY_LARGA");
      else recibirComando(lineaComando);
      lineaComando = "";
      serialOverflow = false;
    } else if (c != '\r' && lineaComando.length() < LINEA_SERIAL_MAX) {
      lineaComando += c;
    } else {
      serialOverflow = true;
    }
  }
}
String leerUID() {
  String uid;
  for (byte i = 0; i < rfid.uid.size; i++) {
    if (rfid.uid.uidByte[i] < 0x10) uid += '0';
    uid += String(rfid.uid.uidByte[i], HEX);
  }
  uid.toUpperCase();
  return uid;
}
bool leerNuevaTarjeta(String &uidOut) {
  if (!rfid.PICC_IsNewCardPresent() || !rfid.PICC_ReadCardSerial()) return false;
  const uint32_t ahora = millis();
  uidOut = leerUID();
  rfid.PICC_HaltA();
  rfid.PCD_StopCrypto1();
  if (ahora - ultimoRfid < RFID_COOLDOWN_MS) return false;
  ultimoRfid = ahora;
  return true;
}
void procesarRfidOpertivo() {
  String uid;
  if (!leerNuevaTarjeta(uid)) return;

  enviarMensaje("TARJETA=" + uid);
  if (estaAutorizada(uid)) {
    cambiarEstadoLeds(true, false, false);
    enviarMensaje("ACCESO=CONSEDIDO,UID=" + uid);
    desbloquearPuerta("RFID");
  } else {
    cambiarEstadoLeds(false, false, true);
    beep(450, 350);
    enviarMensaje("ACCESO=DENEGADO,UID=" + uid);
  }
}
void procesarRfidSinUsuarios() {
  String uid;
  if (!leerNuevaTarjeta(uid)) return;

  enviarMensaje("TARJETA=" + uid);
  cambiarEstadoLeds(false, false, true);
  beep(500, 250);
  enviarMensaje("ACCESO=DENEGADO,UID=" + uid + ",RAZON=USUARIOS_NO_SINCRONIZADOS");
}
void procesarRfidRegistro() {
  String uid;
  if (!leerNuevaTarjeta(uid)) return;

  cambiarEstadoSistema(usuariosConocidos ? OPERATIVO : ESPERANDO_USUARIOS);
  cambiarEstadoLeds(false, false, false);
  enviarMensaje("UID_REGISTRO=" + uid);
  beep(1400, 100);
}
void logicaBoton() {
  bool lectura = digitalRead(PIN_BOTON_INTERIOR);
  uint32_t ahora = millis();
  if (lectura != ultimaLecturaBoton) ultimoBoton = ahora;
  if ((ahora - ultimoBoton) > DEBOUNCE_MS && lectura != estadoBoton) {
    estadoBoton = lectura;
    if (estadoBoton == LOW) {
      enviarMensaje("BOTON=INTERIOR");
      desbloquearPuerta("BOTON_INTERIOR");
    }
  }
  ultimaLecturaBoton = lectura;
}
void logicaSensorPuerta() {
  bool lectura = digitalRead(PIN_PUERTA);
  uint32_t ahora = millis();
  if (lectura != ultimoEstadoPuerta) ultimaPuerta = ahora;
  if ((ahora - ultimaPuerta) > DEBOUNCE_MS && lectura != estadoPuerta) {
    estadoPuerta = lectura;
    bool estaAbierta = estadoPuerta == LOW;
    enviarMensaje(String("PUERTA=") + (estaAbierta ? "ABIERTA" : "CERRADA"));
    if (estaAbierta) beep(1200, 50);
  }
  ultimoEstadoPuerta = lectura;
}
void logicaDHT() {
  uint32_t ahora = millis();
  if (ahora - ultimoDht < INTERVALO_DHT_MS) return;
  ultimoDht = ahora;
  float humedad = dht.readHumidity();
  float temperatura = dht.readTemperature();
  if (isnan(humedad) || isnan(temperatura)) {
    enviarMensaje("ERROR_DE_SENSOR=DHT11");
    return;
  }
  enviarMensaje("AMB=T:" + String(temperatura, 1) + ",H:" + String(humedad, 1));
}
void actualizarCerraduraAutomatica() {
  if (cerraduraAbierta && estadoPuerta == HIGH && millis() - desbloqueoEmpezo >= DURACION_DESBLOQUEO_MS) {
    bloquearPuerta();
  }
}
void setup() {
  Serial.begin(VELOCIDAD_SERIAL);
  lineaComando.reserve(LINEA_SERIAL_MAX);
  pinMode(PIN_LED_VERDE, OUTPUT);
  pinMode(PIN_LED_AMARILLO, OUTPUT);
  pinMode(PIN_LED_ROJO, OUTPUT);
  pinMode(PIN_BUZZER, OUTPUT);
  pinMode(PIN_PUERTA, INPUT_PULLUP);
  pinMode(PIN_BOTON_INTERIOR, INPUT_PULLUP);

  for (size_t i = 0; i < 3; ++i) luces[i].iniciar();
  cambiarEstadoLeds(false, false, false);

  cerradura.setPeriodHertz(50);
  cerradura.attach(PIN_SERVO, 500, 2400);
  cerradura.write(ANGULO_CIERRE_SERVO);

  dht.begin();
  SPI.begin();
  rfid.PCD_Init();
  delay(100);

  cambiarEstadoSistema(ESPERANDO_USUARIOS);
  enviarMensaje("LISTO=ESP32_DOMOTICA_V1");
  enviarMensaje("INFO=Enviar USUARIOS=uid1,uid2 despues de inicio");
}
void loop() {
  leerComandoSerial();
  logicaSensorPuerta();
  logicaDHT();
  actualizarEstadoLeds();
  actualizarCerraduraAutomatica();

  switch(estadoSistema) {
    case INICIALIZANDO:
      cambiarEstadoSistema(ESPERANDO_USUARIOS);
      break;

    case ESPERANDO_USUARIOS:
      logicaBoton();
      procesarRfidSinUsuarios();
      break;
    
    case OPERATIVO:
      logicaBoton();
      procesarRfidOpertivo();
      break;

    case REGISTRANDO_TARJETA:
      procesarRfidRegistro();
      if (estaRegistrando() && millis() - registroEmpezo >= DURACION_REGISTRO_MS) {
        cambiarEstadoSistema(usuariosConocidos ? OPERATIVO : ESPERANDO_USUARIOS);
        cambiarEstadoLeds(false, false, false);
        enviarMensaje("REGISTRO=TIEMPO_TERMINADO");
      }
      break;
  }
}