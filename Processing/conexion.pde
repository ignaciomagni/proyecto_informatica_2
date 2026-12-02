Serial puerto;

//Estados del sistema
enum estadosSistema{
  CONECTANDO,
  ESPERANDO_ESP32,
  CONECTADO,
  ESPERANDO_UID_REGISTRO,
  INGRESANDO_NOMBRE,
  ERROR
}
estadosSistema estadoSistema = estadosSistema.CONECTANDO;

int ultimoIntentoConexion = 0;

//Cambia al estado del sistema solicitado y muestra un mensaje sobre el estado en pantalla
void cambiarEstado(estadosSistema nuevoEstado, String mensajeEstado){
 estadoSistema=nuevoEstado;
 if(mensajeEstado != null && mensajeEstado.length()>0){
  estadoActual = mensajeEstado; 
 } //if(mensajeEstado != null && mensajeEstado.length()>0)
 if(estadoSistema != estadosSistema.INGRESANDO_NOMBRE){
  idPendiente = "";
  nombre = "";
 } //if(estadoSistema != estadosSistema.INGRESANDO_NOMBRE)
}// cambiarEstado()

//Determina el comportamiento general del sistema en función del estado actual
void actualizarEstado(){
 switch(estadoSistema){
   case CONECTANDO:
   case ESPERANDO_ESP32:
   case ERROR:
     if(puerto == null && millis()- ultimoIntentoConexion >= intervaloReconexion){
        ultimoIntentoConexion = millis();
        conectarPuerto();
     } //if(puerto == null && millis()- ultimoIntentoConexion >= intervaloReconexion)
     break;
   case CONECTADO:
   case ESPERANDO_UID_REGISTRO:
   case INGRESANDO_NOMBRE:
     if(puerto == null){
        cambiarEstado(estadosSistema.ERROR, "Conexion serie perdida"); 
     } //if(puerto == null)
     break;
 }// switch(estadoSistema)
}// actualizarEstado()

void conectarPuerto(){
  String[] puertos = Serial.list();
  println("Puertos disponibles:");
  printArray(puertos);
  for(int i = 0; i < puertos.length; i++){
    if(puertos[i].equals(puertoDeseado)){
      try{
        puerto = new Serial(this, puertos[i], VELOCIDAD_SERIAL);
        puerto.bufferUntil('\n');
        println("Intentando conectar con " + puertos[i]);
        cambiarEstado(estadosSistema.ESPERANDO_ESP32, "Conectando ESP32...");
        return;
      }catch(RuntimeException e){
        puerto = null;
        println("Error al abrir puerto: " + e.getMessage());
        cambiarEstado(estadosSistema.ERROR, "Puerto ocupado o inaccesible");
        return;
      }// try / catch
    }//if(puertos[i].equals(puertoDeseado))
  }//for

  puerto = null;
  cambiarEstado(estadosSistema.CONECTANDO, "Esperando ESP32...");
}// conectarPuerto()

//Recibe y ejecuta comando recibido por el ESP32 en el puerto serie
void serialEvent(Serial puerto){
  String mensaje = puerto.readStringUntil('\n');
  if(mensaje == null){
    return;
  }//if(mensaje == null)
  mensaje = trim(mensaje);
  if(mensaje.length() == 0){
    return;
  }//if(mensaje.length() == 0)
  println("Mensaje recibido: " + mensaje);
  if(mensaje.startsWith("LISTO=")){
    cambiarEstado( estadosSistema.CONECTADO,"ESP32 conectado");
    sincronizarUsuarios();
    enviarComando("ESTADO");
  }else if(mensaje.startsWith("UID_REGISTRO=")){
    String uidLeido = procesarTexto(mensaje.substring("UID_REGISTRO=".length()));
    if(usuarios.containsKey(uidLeido)){
        nuevoEvento("Intento de registrar UID ya existente: " + uidLeido);
        sincronizarUsuarios();
        cambiarEstado(estadosSistema.CONECTADO, "Esta tarjeta ya esta registrada como " + usuarios.get(uidLeido));
    }else{
       idPendiente = uidLeido;
       nombre = "";
       cambiarEstado(estadosSistema.INGRESANDO_NOMBRE, "UID leido. Escribe el nombre y pulsa ENTER para guardar");
    } //if(usuarios.containsKey(uidLeido))/else
  }else if(mensaje.startsWith("AMB=")){
    String info = mensaje.substring(4);
    float t = Float.NaN;
    float h= Float.NaN;
    String[] lecturas = split(info, ',');
    for(String lectura : lecturas){
     if(lectura.startsWith("T:")){
      t=parseFloat(lectura.substring(2));
     } // if(lectura.startsWith("T:"))
     if(lectura.startsWith("H:")){
      h=parseFloat(lectura.substring(2)); 
     } // if(lectura.startsWith("H:"))
    } // for
    if(!Float.isNaN(t) && !Float.isNaN(h)){
      registrarMuestraRegresion(t);
      if (!Float.isNaN(tempProyectada5Min)) {
        sensorEstado="T: "+ nf(t, 0, 1) + "C  H: " + nf(h,0,1) + " %\n" + "Pend: " + nf(pendienteTemp, 0, 2) + "C/m  +5m: " + nf(tempProyectada5Min, 0, 1) + "C"; 
      }else{
        sensorEstado = "T: " + nf(t, 0, 1) + "C  H: " + nf(h, 0, 1) + "%\nCalculando tendencia...";
      } // if (!Float.isNaN(tempProyectada5Min)) / else
    } // if(!Float.isNaN(t) && !Float.isNaN(h))
  }else if(mensaje.startsWith("PUERTA=")){
      if(mensaje.substring(7).equals("ABIERTA")){
       puertaEstado = "ABIERTA";
      }else{
        puertaEstado = "CERRADA";
      } // if(mensaje.substring(7).equals("ABIERTA")) / else
      nuevoEvento("Puerta " + puertaEstado.toLowerCase());
  } else if(mensaje.startsWith("CERRADURA=ABIERTA,RAZON=")){
    cerraduraEstado = true;
    nuevoEvento("Cerradura desbloqueada: " + mensaje.substring(mensaje.indexOf("RAZON=")+6));
  }else if (mensaje.startsWith("CERRADURA=")){
    cerraduraEstado = mensaje.contains("ABIERTA");
  }else if(mensaje.startsWith("ERROR=")){
    estadoActual = mensaje;
    nuevoEvento(mensaje);
  }else if(mensaje.startsWith("LUZ")){
     int igual = mensaje.indexOf("=");
     if(igual>3){
         int boton = parseInt(mensaje.substring(3, igual))-1;
         String orden = mensaje.substring(igual+1);
         if(boton>=0 && boton<3){
            if(orden.equals("ENCENDIDA")){
             lucesEstado[boton] = true; 
            }else if(orden.equals("APAGADA")){
              lucesEstado[boton] = false; 
            }//if(orden.equals("ENCENDIDA")) / else if
         }//if(boton>=0 && boton<3)
     } // if(igual>3)
  }else if(mensaje.startsWith("ACCESO=CONSEDIDO")){
    ultimoAcceso = "AUTORIZADO";
    nuevoEvento("Acceso autorizado: " + mensaje);
    estadoActual = "Acceso autorizado";
  }else if(mensaje.startsWith("ACCESO=DENEGADO")){
    ultimoAcceso = "DENEGADO";
    nuevoEvento("Acceso denegado: "+ mensaje);
    estadoActual = "Acceso denegado";
  }else if(mensaje.startsWith("TARJETA=")){
    ultimaTarjeta = procesarTexto(mensaje.substring("TARJETA=".length()));
  } else if(mensaje.startsWith("REGISTRO=TIEMPO_TERMINADO")){
      cambiarEstado(estadosSistema.CONECTADO, "Tiempo de registro agotado");
  }else if(mensaje.startsWith("ERROR_DE_SENSOR")){
    estadoActual = "Error leyendo DHT";
    nuevoEvento(estadoActual);
  }else if(mensaje.startsWith("USUARIOS_SINCRONIZADOS=")){
    estadoActual = "Usuarios sincronizados con ESP32: " + mensaje.substring("USUARIOS_SINCRONIZADOS=".length());
  }else if (mensaje.startsWith("BOTON=")){
    nuevoEvento("Boton interior pulsado");
  }else if(mensaje.startsWith("REGISTRO=LISTO")){
   cambiarEstado(estadosSistema.ESPERANDO_UID_REGISTRO,"Modo de registro: acerca una tarjeta al lector RFID"); 
   }else if(mensaje.startsWith("REGISTRO=CANCELADO")){
   cambiarEstado(estadosSistema.CONECTADO,"Registro cancelado en ESP32"); 
   }//if / else if / else
}//serialEvent()

//Recibe un String y lo envía al puerto serie para comunicación con el ESP32
void enviarComando(String comando){
 if(puerto == null){
  cambiarEstado(estadosSistema.ERROR, "No se pudo enviar comando: Sin conexión serie");
  return;
 } // if(puerto == null)
 try{
  puerto.write(comando + "\n");
  println("Comando enviado: " + comando);
 } catch (RuntimeException ignored){
  puerto = null;
  ultimoIntentoConexion = millis();
  cambiarEstado(estadosSistema.ERROR, "Error de comunicacion serie");
 }//try / catch
}//enviarComando
