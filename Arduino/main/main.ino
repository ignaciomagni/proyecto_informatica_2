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

// Hardware principal
MFRC522 rfid(PIN_RFID_SS, PIN_RFID_RST);
DHT dht(PIN_DHT, DHT11);
Servo cerradura;

// Declaracion de objetos de luces e indicadores LEDs
Luz luces[3] = {Luz(PIN_LUZ_1), Luz(PIN_LUZ_2), Luz(PIN_LUZ_3)};
Indicadores indicadores;

// Estado del sistema y control de perifericos
EstadoSistema estadoSistema = INICIALIZANDO;
bool cerraduraAbierta = false;

// Marcas de tiempo
uint32_t registroEmpezo = 0;
uint32_t desbloqueoEmpezo = 0;
uint32_t ultimoDht = 0;
uint32_t ultimoRfid = 0;
uint32_t ultimaPuerta = 0;
uint32_t ultimoBoton = 0;

// Variables de antirrebote
bool ultimaLecturaBoton = HIGH;
bool estadoBoton = HIGH;
bool ultimoEstadoPuerta = HIGH;
bool estadoPuerta = HIGH;

// Buffer de recepcion serie
String lineaComando;
bool serialOverflow = false;

// Envia una configuracion de LEDs indicando si se apagan automaticamente o se mantienen
void cambiarLeds(bool verde, bool amarillo, bool rojo, bool autoOff) {
  indicadores.cambiar(verde, amarillo, rojo, autoOff);
} // cambiarLeds()

// Activa LEDs con apagado automatico tras el tiempo configurado
void cambiarEstadoLeds(bool verde, bool amarillo, bool rojo) {
  cambiarLeds(verde, amarillo, rojo, true);
} // cambiarEstadoLeds()

// Activa LEDs de manera sostenida hasta un nuevo cambio de estado
void mantenerEstadoLeds(bool verde, bool amarillo, bool rojo) {
  cambiarLeds(verde, amarillo, rojo, false);
} // mantenerEstadoLeds()

// Reproduce un tono en el buzzer pasivo con frecuencia y duración (ms)
void beep(uint16_t frecuencia, uint16_t duracion) {
  tone(PIN_BUZZER, frecuencia, duracion);
} // beep()

// Actualiza el temporizador interno de los indicadores LEDs
void actualizarEstadoLeds() {
  indicadores.actualizar();
} // actualizarEstadoLeds()

// Actualiza el estado de la maquina de estados principal
void cambiarEstadoSistema(EstadoSistema nuevoEstado) {
  estadoSistema = nuevoEstado;
} // cambiarEstadoSistema()

// Indica si el estado actual es el de registro de tarjeta
bool estaRegistrando() {
  return estadoSistema == REGISTRANDO_TARJETA;
} // estaRegistrando()

// Mueve el servo a posicion de bloqueo y notifica el estado de la cerradura
void bloquearPuerta() {
  cerradura.write(ANGULO_CIERRE_SERVO);
  cerraduraAbierta = false;
  if (!estaRegistrando()) {
    cambiarEstadoLeds(false, false, false);
  } // if (!estaRegistrando())
  enviarMensaje("CERRADURA=CERRADA");
} // bloquearPuerta()

// Mueve el servo a posicion de desbloqueo, inicia el temporizador e informa el motivo
void desbloquearPuerta(const String &razon) {
  cerradura.write(ANGULO_ABIERTO_SERVO);
  cerraduraAbierta = true;
  desbloqueoEmpezo = millis();
  mantenerEstadoLeds(true, false, false);
  beep(1800, 100);
  enviarMensaje("CERRADURA=ABIERTA,RAZON=" + razon);
} // desbloquearPuerta()

// Reemplaza la lista de UIDs autorizados a partir de una cadena CSV
void reemplazarUsuarios(String csv) {
  cargarListaUsuarios(csv);
  if (!estaRegistrando()) cambiarEstadoSistema(OPERATIVO);
  enviarMensaje("USUARIOS_SINCRONIZADOS=" + String(cantidadAutorizadas));
} // reemplazarUsuarios()

// Cambia el estado de una luz (0...2) y lo reporta
void cambiarLuz(uint8_t index, bool estado) {
  if (index > 2) return;
  luces[index].establecer(estado);
  enviarMensaje("LUZ" + String(index + 1) + "=" + (estado ? "ENCENDIDA" : "APAGADA"));
} // cambiarLuz()

// Recibe y ejecuta un comando recibido en formato CLAVE o CLAVE=VALOR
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
  } else {
    enviarMensaje("ERROR=COMANDO_DESCONOCIDO," + comando);
  } // if / else if / else (comando)
} // recibirComando()

// Lee caracteres disponibles en Serial y recibe lineas completas delimitadas por '\n'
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
    } // if / else if / else
  } // while (Serial.available())
} // leerComandoSerial()

// Convierte el UID binario de la tarjeta RFID a cadena hexadecimal en mayusculas
String leerUID() {
  String uid;
  for (byte i = 0; i < rfid.uid.size; i++) {
    if (rfid.uid.uidByte[i] < 0x10) uid += '0';
    uid += String(rfid.uid.uidByte[i], HEX);
  } // for
  uid.toUpperCase();
  return uid;
} // leerUID()

// Detecta una nueva tarjeta, respeta el tiempo de guarda (cooldown) y devuelve su UID
bool leerNuevaTarjeta(String &uidOut) {
  if (!rfid.PICC_IsNewCardPresent() || !rfid.PICC_ReadCardSerial()) return false;
  const uint32_t ahora = millis();
  uidOut = leerUID();
  rfid.PICC_HaltA();
  rfid.PCD_StopCrypto1();
  if (ahora - ultimoRfid < RFID_COOLDOWN_MS) return false;
  ultimoRfid = ahora;
  return true;
} // leerNuevaTarjeta()

// Evalua lecturas RFID en estado OPERATIVO y concede o deniega acceso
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
  } // if / else (estaAutorizada())
} // procesarRfidOperativo()

// Rechaza lecturas RFID cuando aun no se ha sincronizado la lista de usuarios
void procesarRfidSinUsuarios() {
  String uid;
  if (!leerNuevaTarjeta(uid)) return;

  enviarMensaje("TARJETA=" + uid);
  cambiarEstadoLeds(false, false, true);
  beep(500, 250);
  enviarMensaje("ACCESO=DENEGADO,UID=" + uid + ",RAZON=USUARIOS_NO_SINCRONIZADOS");
} // procesarRfidSinUsuarios()

// Captura un UID durante REGISTRANDO_TARJETA, lo reporta y vuelve al estado previo
void procesarRfidRegistro() {
  String uid;
  if (!leerNuevaTarjeta(uid)) return;

  cambiarEstadoSistema(usuariosConocidos ? OPERATIVO : ESPERANDO_USUARIOS);
  cambiarEstadoLeds(false, false, false);
  enviarMensaje("UID_REGISTRO=" + uid);
  beep(1400, 100);
} // procesarRfidRegistro()

// Gestiona el boton interior con antirrebote y abre la cerradura al presionarlo
void logicaBoton() {
  bool lectura = digitalRead(PIN_BOTON_INTERIOR);
  uint32_t ahora = millis();
  if (lectura != ultimaLecturaBoton) ultimoBoton = ahora;
  if ((ahora - ultimoBoton) > DEBOUNCE_MS && lectura != estadoBoton) {
    estadoBoton = lectura;
    if (estadoBoton == LOW) {
      enviarMensaje("BOTON=INTERIOR");
      desbloquearPuerta("BOTON_INTERIOR");
    } // if (estadoBoton == LOW)
  } // if ((ahora-ultimoBoton) ...)
  ultimaLecturaBoton = lectura;
} // logicaBoton()

// Monitorea el switch/interruptor de puerta con antirrebote
void logicaSensorPuerta() {
  bool lectura = digitalRead(PIN_PUERTA);
  uint32_t ahora = millis();
  if (lectura != ultimoEstadoPuerta) ultimaPuerta = ahora;
  if ((ahora - ultimaPuerta) > DEBOUNCE_MS && lectura != estadoPuerta) {
    estadoPuerta = lectura;
    bool estaAbierta = estadoPuerta == LOW;
    enviarMensaje(String("PUERTA=") + (estaAbierta ? "ABIERTA" : "CERRADA"));
    if (estaAbierta) beep(1200, 50);
  } // if ((ahora-ultimaPuerta) ...)
  ultimoEstadoPuerta = lectura;
} // logicaSensorPuerta()

// Lee periodicamente temperatura y humedad del DHT11 y reporta lecturas o fallos
void logicaDHT() {
  uint32_t ahora = millis();
  if (ahora - ultimoDht < INTERVALO_DHT_MS) return;
  ultimoDht = ahora;
  float humedad = dht.readHumidity();
  float temperatura = dht.readTemperature();
  if (isnan(humedad) || isnan(temperatura)) {
    enviarMensaje("ERROR_DE_SENSOR=DHT11");
    return;
  } // if (isnan(humedad) || isnan(temperatura))
  enviarMensaje("AMB=T:" + String(temperatura, 1) + ",H:" + String(humedad, 1));
} // logicaDHT()

// Cierra automaticamente la cerradura tras el tiempo de desbloqueo si la puerta está cerrada
void actualizarCerraduraAutomatica() {
  if (cerraduraAbierta && estadoPuerta == HIGH && millis() - desbloqueoEmpezo >= DURACION_DESBLOQUEO_MS) {
    bloquearPuerta();
  } // if (cerraduraAbierta && ...)
} // actualizarCerraduraAutomatica()

// Inicializa puertos, perifericos, bus SPI/RFID y deja el sistema listo para recibir usuarios
void setup() {
  Serial.begin(VELOCIDAD_SERIAL);
  lineaComando.reserve(LINEA_SERIAL_MAX);

  pinMode(PIN_LED_VERDE, OUTPUT);
  pinMode(PIN_LED_AMARILLO, OUTPUT);
  pinMode(PIN_LED_ROJO, OUTPUT);
  pinMode(PIN_BUZZER, OUTPUT);
  pinMode(PIN_PUERTA, INPUT_PULLUP);
  pinMode(PIN_BOTON_INTERIOR, INPUT_PULLUP);

  for (size_t i = 0; i < 3; ++i) {
    luces[i].iniciar();
  } // for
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
} // setup()

// Bucle principal: atiende entradas, sensores y maquina de estados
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
      } // if (estaRegistrando() && ...)
      break;
  } // switch (estadoSistema)
} // loop()