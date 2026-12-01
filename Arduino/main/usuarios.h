#pragma once
#include <Arduino.h>
#include "config.h"

bool usuariosConocidos = false;
String uidsAutorizadas[USUARIOS_MAX];
size_t cantidadAutorizadas = 0;

String normalizarUID(String uid) {
  uid.trim();
  uid.toUpperCase();
  uid.replace(" ", "");
  uid.replace(":", "");
  uid.replace("-", "");
  return uid;
}
bool estaAutorizada(const String &uid) {
  for (size_t i = 0; i < cantidadAutorizadas; ++i) {
    if (uidsAutorizadas[i] == uid) return true;
  }
  return false;
}
void agregarUidAutorizada(String uid) {
  uid = normalizarUID(uid);
  if (uid.length() == 0) return;
  for (size_t i = 0; i < cantidadAutorizadas; ++i) {
    if (uidsAutorizadas[i] == uid) return;
  }
  if (cantidadAutorizadas < USUARIOS_MAX) uidsAutorizadas[cantidadAutorizadas++] = uid;
}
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
    }
  }
  usuariosConocidos = true;
}