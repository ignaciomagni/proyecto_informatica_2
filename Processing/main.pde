
import processing.serial.*;

Serial puerto;

enum estadosSistema{
  CONECTANDO,
  ESPERANDO_ESP32,
  CONECTADO,
  ESPERANDO_UID_REGISTRO,
  INGRESANDO_NOMBRE,
  ERROR
}

estadosSistema estadoSistema = estadosSistema.CONECTANDO;

final int MAX_MUESTRAS_REG = 10;
float[] tiemposRegMin = new float[MAX_MUESTRAS_REG];
float[] tempsRegC = new float[MAX_MUESTRAS_REG];
int totalMuestrasReg = 0;
int tiempoBaseMsReg = 0;
boolean baseTiempoInicializada = false;

float pendienteTemp = Float.NaN;    
float ordenadaTemp = Float.NaN;     
float tempProyectada5Min = Float.NaN; 

String estadoActual = "Conectando ESP...";
HashMap<String, String> usuarios = new HashMap<String, String>();
ArrayList <String> eventos;
int scroll= 0;
String sensorEstado = "T-- C H: -- % Calculando tendencia...";
boolean[] lucesEstado ={false, false, false};
String puertaEstado = "DESCONOCIDA"; 
boolean registrando = false;
boolean pedirNombre = false;
String idPendiente = "";
String nombre = "";
String ultimaTarjeta = "--";
String ultimoAcceso = "Sin eventos";
boolean cerraduraEstado = false;
String puertoDeseado = "COM3";
int ultimoIntentoConexion = 0;
int intervaloReconexion = 2000;
int bgColor = 0;
boolean modoOscuro = false;

Panel panelEventos;
Panel panelLuces;
Panel panelCerradura;
Panel panelSensor;
Panel panelRfid;

Boton[] botonesLuces = new Boton[3];
Boton btnAbrir;
Boton btnCerrar;
Boton btnActualizarEstado;
Boton btnRegistrarTarjeta;
Boton btnCancelarRegistro;
Boton btnModoOscuro;

class Boton {
  float x;
  float y;
  float diametro;
  String texto;
  boolean activo;
  
  Boton(float x, float y, float diametro, String texto){
    this.x = x;
    this.y = y;
    this.diametro = diametro;
    this.texto = texto;
    this.activo = false;
  }
  void setActivo(boolean activo){
   this.activo=activo; 
  }
  boolean fueClicado(float mx, float my){
   return dist(x,y,mx,my)<diametro * 0.5;
  }
  void dibujar(){
   if(modoOscuro){
    stroke(255,255,255);
   }else{
     stroke(0,0,0);
   }
    textAlign(CENTER, CENTER);
    textSize(13);
    if(!activo){
     if(modoOscuro){ 
      fill(0,0,0);
     }else{
      fill(255,255,255);
     }
     circle( x + 4, y + 4, diametro);
     circle(x, y, diametro);
     
     if(modoOscuro){ 
      fill(255,255,255);
     }else{
      fill(0,0,0);
     }
     text(texto,x,y);
    }else{
     if(modoOscuro){
     fill(255,255,255);
     }else{
      fill(0,0,0); 
     }
     circle(x+4, y+4, diametro);
     if(modoOscuro){
      fill(0,0,0);
     }else{
      fill(255,255,255);
     }
     text(texto,x+4,y+4);
    }
    fill(255,255,255);
  }
}

class Panel {
 float x;
 float y;
 float ancho;
 float alto;
 int expancion = 0;
 String titulo;
 
 Panel(float x, float y, float ancho, float alto, String titulo){
   this.x = x;
   this.y = y;
   this.ancho = ancho;
   this.alto = alto;
   this.titulo = titulo;
 }
 
 void dibujar(){
  rectMode(CENTER);
  textAlign(CENTER, CENTER);
  boolean mouseEnPanel = (x - ancho/2) <  mouseX & (x + ancho/2) > mouseX & (y-alto/2) < mouseY & (y+alto/2) > mouseY;
  
  if(mouseEnPanel){
   if(expancion < 15){
    expancion +=1;
    alto+=1;
    ancho+=1;
   }
  }else{
   if(expancion > 0){
    expancion-=1;
    alto-=1;
    ancho-=1;
   }
  }
  
  if(modoOscuro){
   stroke(255,255,255);
   fill(0,0,0);
  }else{
   stroke(0,0,0);
   fill(255,255,255);
  }
  rect(x,y,ancho,alto,20);
  if(modoOscuro){
  fill(255,255,255);
  }else{
    fill(0,0,0);
  }
  textSize(13);
  textAlign(CENTER,CENTER);
  text(titulo, x, y-alto*0.4);
  
  
 }
   
 
}

void cambiarEstado(estadosSistema nuevoEstado, String mensajeEstado){
 estadoSistema=nuevoEstado;
 if(mensajeEstado != null && mensajeEstado.length()>0){
  estadoActual = mensajeEstado; 
 }
 if(estadoSistema != estadosSistema.INGRESANDO_NOMBRE){
  idPendiente = "";
  nombre = "";
 }
}

void inicializarInterfaz(){
  panelEventos = new Panel(width * 0.25, height * 0.3, width * 0.3, height * 0.35, "Eventos recientes:");
  panelLuces = new Panel(width * 0.5, height * 0.3, width * 0.15, height * 0.35, "Control de luces");
  panelCerradura = new Panel(width * 0.5, height * 0.7, width * 0.15, height * 0.35, "Control de cerradura");
  panelSensor = new Panel(width * 0.75, height * 0.5, width * 0.3, height * 0.75, "SENSOR AMBIENTAL");
  panelRfid = new Panel(width * 0.25, height * 0.7, width * 0.3, height * 0.35, "USUARIOS RFID");
  
 for(int i =0; i<3; i++){
  float bx = width * 0.5;
  float by = height * (0.325 - (i-1) * 0.1);
  botonesLuces[i] = new Boton(bx, by, width * 0.05, "Led " + (-i - 1 + 3));
 }

  btnAbrir = new Boton(width * 0.47, height * 0.7, width * 0.05, "Abrir");
  btnCerrar = new Boton(width * 0.53, height * 0.7, width * 0.05, "Cerrar");
  btnActualizarEstado = new Boton(width * 0.75, height * 0.35, width * 0.1, "Actualizar estado");
  btnRegistrarTarjeta = new Boton(width * 0.18, height * 0.8, width * 0.075, "Registrar\ntarjeta");
  btnCancelarRegistro = new Boton(width * 0.32, height * 0.8, width * 0.075, "Cancelar\nregistro");
  btnModoOscuro = new Boton(width*0.05, height*0.05, width*0.05, "☼");
}

void setup(){
  
  size(1080, 720);
  eventos = new ArrayList<String>();
  for(int i = 0; i<10; i++){
    eventos.add("Evento de ejemplo"+ i);
  }
  
  inicializarInterfaz();
  conectarPuerto();
  cargarUsuarios();
  cargarEventos();
  
  textFont(createFont("SansSerif", 25));
}

void draw() {
     if(modoOscuro){
      if(bgColor!=0){
       bgColor-=15;
      }
    }else{
      if(bgColor!=255){
       bgColor+=15;
      }
    }
  background(bgColor,bgColor,bgColor);
  if(modoOscuro){
   fill(255,255,255);
  }else{
   fill(0,0,0);
  }
  textAlign(CENTER);
  rectMode(CENTER);
  textSize(15);
  text("Panel de control", width*0.5, height*0.05);
  textSize(16);
  text(estadoActual,  width*0.5, height*0.1);
  panelEventos.dibujar();
  if (eventos.size() != 0) {
    int maxScroll = max(0, eventos.size() - 7);
    scroll = constrain(scroll, 0, maxScroll);
    for (int i = scroll; i < min(eventos.size(), scroll + 7); i++) {
      text(eventos.get(i), width * 0.25, height * 0.3 - 40 + 20 * (i - scroll));
    }
  }
  
 actualizarEstado();
  
 panelLuces.dibujar();
 for (int i = 0; i < 3; i++) {
    botonesLuces[i].setActivo(lucesEstado[i]);
    botonesLuces[i].dibujar();
  }
  
 panelCerradura.dibujar();
 btnAbrir.setActivo(cerraduraEstado);
 btnCerrar.setActivo(!cerraduraEstado);
 btnAbrir.dibujar();
btnCerrar.dibujar();
 textSize(13);
 text("Puerta:\n" + puertaEstado, width*0.5, height*0.8);
 
 btnModoOscuro.dibujar();
 
 panelSensor.dibujar();
 text(sensorEstado, width * 0.75, height * 0.475);
  if (!mousePressed) {
     btnActualizarEstado.setActivo(false);
     btnRegistrarTarjeta.setActivo(false);
     btnCancelarRegistro.setActivo(false);
     btnModoOscuro.setActivo(false);
   }
   btnActualizarEstado.dibujar();
 
  panelRfid.dibujar(); 
  btnRegistrarTarjeta.dibujar();
  btnCancelarRegistro.dibujar();
   if(modoOscuro){
   fill(255,255,255);
  }else{
   fill(0,0,0);
  }
  text("Tarjetas registradas: "+ usuarios.size(), width*0.25, height * 0.60);
  text("Ultima tarjeta: " + ultimaTarjeta, width*0.25,height*0.65);
  text("Ultimo acceso: " + ultimoAcceso, width*0.25, height*0.7);
  if(estadoSistema == estadosSistema.INGRESANDO_NOMBRE){
    text("Nombre "+ idPendiente + ": " + nombre, width*0.5, height * 0.9);  
 }    
 
   dibujarGraficoRegresion(width * 0.625, height * 0.51, width*0.25, height*0.3);

}

void actualizarEstado(){
 switch(estadoSistema){
   case CONECTANDO:
   case ESPERANDO_ESP32:
   case ERROR:
     if(puerto == null && millis()- ultimoIntentoConexion >= intervaloReconexion){
        ultimoIntentoConexion = millis();
        conectarPuerto();
     }
     break;
   case CONECTADO:
   case ESPERANDO_UID_REGISTRO:
   case INGRESANDO_NOMBRE:
     if(puerto == null){
        cambiarEstado(estadosSistema.ERROR, "Conexion serie perdida"); 
     }
     break;
 }
}

void conectarPuerto(){

  String[] puertos = Serial.list();

  println("Puertos disponibles:");
  printArray(puertos);

  for(int i = 0; i < puertos.length; i++){

    if(puertos[i].equals(puertoDeseado)){

      try{
        puerto = new Serial(this, puertos[i], 115200);
        puerto.bufferUntil('\n');
        println("Intentando conectar con " + puertos[i]);
        cambiarEstado(estadosSistema.ESPERANDO_ESP32, "Conectando ESP32...");
        return;

      }catch(RuntimeException e){

        puerto = null;
        println("Error al abrir puerto: " + e.getMessage());
        cambiarEstado(estadosSistema.ERROR, "Puerto ocupado o inaccesible");
        return;
      }
    }
  }

  puerto = null;
  cambiarEstado(estadosSistema.CONECTANDO, "Esperando ESP32...");
}

void mouseWheel(processing.event.MouseEvent event){
  
  scroll+= event.getCount(); 
  if(scroll < 0){
    scroll = 0; 
   }
  if(scroll>=(eventos.size()-7)){
   scroll = eventos.size()-7; 
  }
}

void mousePressed(){
  if(estadoSistema == estadosSistema.INGRESANDO_NOMBRE){
   estadoActual = "Termina o cancela el registro actual primero";
   return;
  }
  
  
  for(int i = 0; i<3;i++){
   if(botonesLuces[i].fueClicado(mouseX, mouseY)) {
     boolean nuevoEstado=!lucesEstado[i]; 
     if(nuevoEstado){
       enviarComando("LUZ"+(i+1)+"="+"ENCENDIDA");
     }else{
       enviarComando("LUZ"+(i+1)+"="+"APAGADA");
     }
     break;
   }
  }
  
  if(btnCerrar.fueClicado(mouseX, mouseY)){
    enviarComando("CERRAR");
 
  }
  if(btnAbrir.fueClicado(mouseX, mouseY)){
    enviarComando("ABRIR");
  }
  if(btnActualizarEstado.fueClicado(mouseX, mouseY)){
    enviarComando("ESTADO");
    btnActualizarEstado.setActivo(true);
  }
  if(btnRegistrarTarjeta.fueClicado(mouseX, mouseY)){
    if(estadoSistema == estadosSistema.ESPERANDO_UID_REGISTRO){
      estadoActual = "Termina o cancela el registro actual primero";
      return;
    }
    if(estadoSistema != estadosSistema.CONECTADO){
     estadoActual = "Conecta el ESP32 antes de registrar tarjetas"; 
     return;
    }
    btnRegistrarTarjeta.setActivo(true);
    enviarComando("REGISTRAR");
    cambiarEstado(estadosSistema.ESPERANDO_UID_REGISTRO, "Modo de registro activado: Acerca una tarjeta al lector");
    nuevoEvento("Solicitud de registro RFID");
  }
  if(btnCancelarRegistro.fueClicado(mouseX, mouseY)){
    btnCancelarRegistro.setActivo(true);
    if(estadoSistema == estadosSistema.ESPERANDO_UID_REGISTRO || estadoSistema == estadosSistema.INGRESANDO_NOMBRE){
     enviarComando("CANCELAR_REGISTRO"); 
     cambiarEstado(estadosSistema.CONECTADO, "Registro cancelado");
    }else {
     estadoActual = "No hay un registro activo para cancelar"; 
    }
    return;
  }
  if(btnModoOscuro.fueClicado(mouseX, mouseY)){
   modoOscuro = !modoOscuro; 
   btnModoOscuro.setActivo(true);
 
  }
 
  
}

void keyPressed(){
 if(estadoSistema != estadosSistema.INGRESANDO_NOMBRE){
  return; 
 }
 if (key == ENTER || key == RETURN){
  String usuario = nombre.trim();
   if(usuario.length() == 0){
    estadoActual = "Escribe un nombre antes de confirmar";
    return;
   }
   usuarios.put(idPendiente, usuario);
    guardarUsuarios();
    sincronizarUsuarios();
    nuevoEvento("Tarjeta registrada: "+ usuario+" [" +idPendiente + "]");
    cambiarEstado(estadosSistema.CONECTADO, "Tarjeta registrada correctamente");
 }else if(key == ESC){
    key = 0;
    enviarComando("CANCELAR_REGISTRO");
    cambiarEstado(estadosSistema.CONECTADO, "Registro cancelado");
 }else if(key == BACKSPACE){
   if(nombre.length()>0){
     nombre = nombre.substring(0, nombre.length()-1);
   }
  }else if(key >=32 && key !=127 && nombre.length()<40){
     nombre +=key;
   }
}

void serialEvent(Serial puerto){
  String mensaje = puerto.readStringUntil('\n');
  
  if(mensaje == null){
    return;
  }
  mensaje = trim(mensaje);
  
  if(mensaje.length() == 0){
    return;
  }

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
    }
  }else if(mensaje.startsWith("AMB=")){
    String info = mensaje.substring(4);
    float t = Float.NaN;
    float h= Float.NaN;
    String[] lecturas = split(info, ',');
    for(String lectura : lecturas){
     if(lectura.startsWith("T:")){
      t=parseFloat(lectura.substring(2));
     }
     if(lectura.startsWith("H:")){
      h=parseFloat(lectura.substring(2)); 
     }
    }
    if(!Float.isNaN(t) && !Float.isNaN(h)){
      registrarMuestraRegresion(t);
      if (!Float.isNaN(tempProyectada5Min)) {
        sensorEstado="T: "+ nf(t, 0, 1) + "C  H: " + nf(h,0,1) + " %\n" + "Pend: " + nf(pendienteTemp, 0, 2) + "C/m  +5m: " + nf(tempProyectada5Min, 0, 1) + "C"; 
      }else{
        sensorEstado = "T: " + nf(t, 0, 1) + "C  H: " + nf(h, 0, 1) + "%\nCalculando tendencia...";
      }
    }
  }else if(mensaje.startsWith("PUERTA=")){
      if(mensaje.substring(7).equals("ABIERTA")){
       puertaEstado = "ABIERTA";
      }else{
        puertaEstado = "CERRADA";
      }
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
            }
         }
     }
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
   }
}

void enviarComando(String comando){
 if(puerto == null){
  cambiarEstado(estadosSistema.ERROR, "No se pudo enviar comando: Sin conexión serie");
  return;
 }
 try{
 puerto.write(comando + "\n");
 println("Comando enviado: " + comando);
 } catch (RuntimeException ignored){
    puerto = null;
 ultimoIntentoConexion = millis();
 cambiarEstado(estadosSistema.ERROR, "Error de comunicacion serie");
 }

 }
 
void asegurarCarpetaData() {
  File carpetaData = new File(dataPath(""));
  if (!carpetaData.exists()) {
    carpetaData.mkdirs();
  }
}
 
void guardarUsuarios(){
 ArrayList<String> mensajes = new ArrayList<String>();
 for(String id: usuarios.keySet()){
   mensajes.add(id + "," + usuarios.get(id).replace(","," "));
   }
   asegurarCarpetaData();
   saveStrings(dataPath("usuarios.csv"), mensajes.toArray(new String[0]));
 }
 
 
String procesarTexto(String texto){
   if(texto == null){
    return ""; 
   }
   texto = trim(texto).toUpperCase().replace(" ","").replace(":", "").replace("-","");
   return texto;
 }
 
 void sincronizarUsuarios(){
   String csv = "";
   for(String id:usuarios.keySet()){
    if(csv.length()>0){
      csv += ",";
    }
     csv += id;
   }
     enviarComando("USUARIOS="+ csv);
   
 }
 
 void cargarUsuarios(){
   File archivo = new File(dataPath("usuarios.csv"));
   if(!archivo.exists()){
    return; 
   }
   String[] usuarioss = loadStrings(dataPath("usuarios.csv"));
   if (usuarioss == null){
    return; 
   }
   for(String usuario: usuarioss){
     int coma = usuario.indexOf(',');
     if(coma>0){
      String id=procesarTexto(usuario.substring(0, coma));
      String nombre = usuario.substring(coma+1);
      if(id.length()>0 && nombre.length()>0){
       usuarios.put(id, nombre); 
      }
     }
   }
 }
 
void cargarEventos(){
 eventos.clear();
 File archivo = new File(dataPath("eventos.csv"));
 if(!archivo.exists()){
   return;
  }
 String[] eventosCarga = loadStrings(dataPath("eventos.csv"));
 if(eventosCarga == null){
    return; 
  } 
  for(String eventoActual : eventosCarga){
    if(eventoActual != null && trim(eventoActual).length()>0) {
      eventos.add(eventoActual);
    }   
  }
  while(eventos.size()>100){
    eventos.remove(0);
   }
 }
 void nuevoEvento(String evento){
   asegurarCarpetaData();
   String fecha = nf(day(), 2) + "/" + nf(month(), 2) + "-" + year();
   String registro = fecha +" "+ evento;
   eventos.add(registro);
   if(eventos.size() > 100){
    eventos.remove(0); 
   }
   saveStrings(dataPath("eventos.csv"), eventos.toArray(new String[0]));
}

void registrarMuestraRegresion(float tempC) {
  if (Float.isNaN(tempC)) {
    return;
  }

  int ahoraMs = millis();
  if (!baseTiempoInicializada) {
    tiempoBaseMsReg = ahoraMs;
    baseTiempoInicializada = true;
  }

  float tMin = (ahoraMs - tiempoBaseMsReg) / 60000.0;

  if (totalMuestrasReg < MAX_MUESTRAS_REG) {
    tiemposRegMin[totalMuestrasReg] = tMin;
    tempsRegC[totalMuestrasReg] = tempC;
    totalMuestrasReg++;
  } else {
    
    for (int i = 0; i < MAX_MUESTRAS_REG - 1; i++) {
      tiemposRegMin[i] = tiemposRegMin[i + 1];
      tempsRegC[i] = tempsRegC[i + 1];
    }
    tiemposRegMin[MAX_MUESTRAS_REG - 1] = tMin;
    tempsRegC[MAX_MUESTRAS_REG - 1] = tempC;
  }

  calcularRegresionLineal();
}

void calcularRegresionLineal() {
  if (totalMuestrasReg < 2) {
    pendienteTemp = Float.NaN;
    ordenadaTemp = Float.NaN;
    tempProyectada5Min = Float.NaN;
    return;
  }

  float sumX = 0;
  float sumY = 0;
  float sumXY = 0;
  float sumX2 = 0;

  for (int i = 0; i < totalMuestrasReg; i++) {
    float x = tiemposRegMin[i];
    float y = tempsRegC[i];
    sumX += x;
    sumY += y;
    sumXY += x * y;
    sumX2 += x * x;
  }

  float n = totalMuestrasReg;
  float denominador = n * sumX2 - sumX * sumX;


  if (abs(denominador) < 1e-6) {
    pendienteTemp = 0.0;
    ordenadaTemp = sumY / n;
  } else {
    pendienteTemp = (n * sumXY - sumX * sumY) / denominador;
    ordenadaTemp = (sumY - pendienteTemp * sumX) / n;
  }

  float tiempoActualMin = tiemposRegMin[totalMuestrasReg - 1];
  tempProyectada5Min = predecirTemperatura(tiempoActualMin + 5.0);
}

float predecirTemperatura(float futuroMin) {
  if (Float.isNaN(pendienteTemp) || Float.isNaN(ordenadaTemp)) {
    return Float.NaN;
  }
  return pendienteTemp * futuroMin + ordenadaTemp;
}

void dibujarGraficoRegresion(float x0, float y0, float w, float h) {
  stroke(70, 80, 95);
  fill(24, 29, 38);
  rectMode(CORNER);
  rect(x0, y0, w, h, 8);

  if (totalMuestrasReg < 2) {
    fill(200);
    textAlign(CENTER, CENTER);
    text("Recolectando muestras para ajustar la recta...", x0 +w/2 , y0+h/2 );
    return;
  }

  float xMin = tiemposRegMin[0];
  float xMax = tiemposRegMin[totalMuestrasReg - 1];
  if (abs(xMax - xMin) < 1e-6) {
    xMax = xMin + 0.1;
  }

  float yMin = tempsRegC[0];
  float yMax = tempsRegC[0];
  for (int i = 1; i < totalMuestrasReg; i++) {
    if (tempsRegC[i] < yMin) yMin = tempsRegC[i];
    if (tempsRegC[i] > yMax) yMax = tempsRegC[i];
  }
  if (!Float.isNaN(tempProyectada5Min)) {
    if (tempProyectada5Min < yMin) yMin = tempProyectada5Min;
    if (tempProyectada5Min > yMax) yMax = tempProyectada5Min;
  }
  float margenY = max(0.5, (yMax - yMin) * 0.2);
  yMin -= margenY;
  yMax += margenY;

  float y1 = predecirTemperatura(xMin);
  float y2 = predecirTemperatura(xMax);
  float px1 = map(xMin, xMin, xMax, x0 + 20, x0 + w - 20);
  float py1 = map(y1, yMin, yMax, y0 + h - 20, y0 + 20);
  float px2 = map(xMax, xMin, xMax, x0 + 20, x0 + w - 20);
  float py2 = map(y2, yMin, yMax, y0 + h - 20, y0 + 20);

  stroke(80, 200, 255);
  strokeWeight(2);
  line(px1, py1, px2, py2);

  for (int i = 0; i < totalMuestrasReg; i++) {
    float px = map(tiemposRegMin[i], xMin, xMax, x0 + 20, x0 + w - 20);
    float py = map(tempsRegC[i], yMin, yMax, y0 + h - 20, y0 + 20);
    fill(255, 190, 60);
    noStroke();
    circle(px, py, 7);
  }

  strokeWeight(1);
  fill(220);
  textAlign(LEFT, TOP);
  text("Regresion lineal (ventana de " + totalMuestrasReg + " muestras)", x0 + 12, y0 + 10);
}
