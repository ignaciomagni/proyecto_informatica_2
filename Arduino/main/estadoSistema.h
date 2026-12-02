#pragma once

// Estados operativos de la maquina de estados principal del sistema
enum EstadoSistema {
  INICIALIZANDO,      // Arranque del hardware y preparacion inicial
  ESPERANDO_USUARIOS, // Activo sin lista de UIDs sincronizada aun
  OPERATIVO,          // Funcionamiento normal
  REGISTRANDO_TARJETA // Esperando la lectura de una tarjeta para darla de alta
}; // enum EstadoSistema {}