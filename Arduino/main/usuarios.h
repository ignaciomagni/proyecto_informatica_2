#pragma once
#include <Arduino.h>
#include "config.h"

// Estado de sincronizacion y registro en memoria de UIDs RFID permitidos
bool usuariosConocidos = false;
String uidsAutorizadas[USUARIOS_MAX];
size_t cantidadAutorizadas = 0;

// Limpia espacios y separadores comunes, y convierte el UID a mayusculas
String normalizarUID(String uid) {
  uid.trim();
  uid.toUpperCase();
  uid.replace(" ", "");
  uid.replace(":", "");
  uid.replace("-", "");
  return uid;
} // normalizarUID()

// Verifica si un UID ya normalizado figura en la lista de autorizados
bool estaAutorizada(const String &uid) {
  for (size_t i = 0; i < cantidadAutorizadas; ++i) {
    if (uidsAutorizadas[i] == uid) return true;
  } // for
  return false;
} // estaAutorizada()

// Agrega un UID normalizado evitando duplicados y respetando USUARIOS_MAX
void agregarUidAutorizada(String uid) {
  uid = normalizarUID(uid);
  if (uid.length() == 0) return;
  for (size_t i = 0; i < cantidadAutorizadas; ++i) {
    if (uidsAutorizadas[i] == uid) return;
  } // for
  if (cantidadAutorizadas < USUARIOS_MAX) uidsAutorizadas[cantidadAutorizadas++] = uid;
} // agregarUidAutorizada()

// Reemplaza la lista actual con una cadena de UIDs separados por coma
void cargarListaUsuarios(String csv) {
  cantidadAutorizadas = 0;
  csv.trim();
  if (csv.length() > 0) {
    int inicio = 0;
    while (inicio < csv.length()) {
      int coma = csv.indexOf(',', inicio);
      String item = (coma < 0) ? csv.substring(inicio) : csv.substring(inicio, coma);
      item = normalizarUID(item);
      if (item.length() > 0) agregarUidAutorizada(item);
      if (coma < 0) break;
      inicio = coma + 1;
    } // while (inicio < csv.length())
  } // if (csv.length() > 0)
  usuariosConocidos = true;
} // cargarListaUsuarios()