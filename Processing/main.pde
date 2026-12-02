import processing.serial.*;


//Estado en pantalla
String estadoActual = "Conectando ESP...";

//Scroll de Panel de eventos
int scroll= 0;
int EVENTOS_VISIBLES = 0;
int maxScroll = 0;

//Parametros de panel de Sensor ambiental
String sensorEstado = "T-- C H: -- % Calculando tendencia...";

//Parametros de panel de control de luces
boolean[] lucesEstado ={false, false, false};

//Párametros panel de control de cerradura
String puertaEstado = "DESCONOCIDA"; 
boolean cerraduraEstado = false;

//Parametros panel de usuarios RFID
boolean registrando = false;
boolean pedirNombre = false;
String idPendiente = "";
String nombre = "";
String ultimaTarjeta = "--";
String ultimoAcceso = "Sin eventos";



//Inicializa ventana de la interfaz, fuente de texto, la conexión por el puerto serie y carga usuarios y eventos en memoria
void setup(){
  
  size(1080, 720);

  inicializarInterfaz();
  conectarPuerto();
  cargarUsuarios();
  cargarEventos();
  
  textFont(createFont("SansSerif", 25));
} //setup()


//Dibuja la interfaz entera en función del modo claro/oscuro y actualiza el estado del sistema
void draw() {

 if(modoOscuro){
  if(bgColor!=0){
    bgColor-=15;
   } //if(bgColor!=0)
 }else{
  if(bgColor!=255){
   bgColor+=15;
   } //if(bgColor!=255)
 } //if(modoOscuro)/else
 background(bgColor,bgColor,bgColor);
 if(modoOscuro){
   fill(255,255,255);
 }else{
   fill(0,0,0);
 } //if(modoOscuro)/else
 textAlign(CENTER);
 rectMode(CENTER);
 textSize(15);
 text("Panel de control", width*0.5, height*0.05);
 textSize(16);
 text(estadoActual,  width*0.5, height*0.1);
  
 actualizarEstado();
  
 btnModoOscuro.dibujar();
  
 panelEventos.dibujar();
 
 textSize(12);
 textAlign(LEFT, CENTER);
 int separacionLinea = 18;
 EVENTOS_VISIBLES = max(1, floor((panelEventos.alto * 0.70)/separacionLinea));
 maxScroll = max(0, eventos.size() - EVENTOS_VISIBLES);
 scroll = constrain(scroll, 0, maxScroll);
 for (int i = 0; i < min(eventos.size(), EVENTOS_VISIBLES); i++) {
   int id=eventos.size() - 1 - scroll - i;
  if(id>=0){
    String linea = ajustarTexto(eventos.get(id), panelEventos.ancho - 36);
    text(linea,panelEventos.x - panelEventos.ancho *0.5 + separacionLinea, panelEventos.y - panelEventos.alto * 0.25 + separacionLinea * i);
  } // if(id>0)
 } // for
 textAlign(CENTER, CENTER);
 if(eventos.size() > EVENTOS_VISIBLES){
      float barraX = panelEventos.x + panelEventos.ancho * 0.5 - 8;
      float altoTotal = panelEventos.alto * 0.18;
      float altoBarr = max(15, altoTotal * ((float) EVENTOS_VISIBLES / eventos.size()));
      float posBarr = map(scroll, 0, maxScroll,(panelEventos.y - panelEventos.alto * 0.25) - 6,( panelEventos.y + panelEventos.alto * 0.43) - 6 - altoBarr);
      
      stroke(150);
      strokeWeight(3);
      line(barraX, posBarr, barraX, posBarr + altoBarr);
      strokeWeight(1);
 } // if(eventos.size() > EVENTOS_VISIBLES) 

 panelLuces.dibujar();
 for (int i = 0; i < 3; i++) {
    botonesLuces[i].setActivo(lucesEstado[i]);
    botonesLuces[i].dibujar();
  } //for()
  
 panelCerradura.dibujar();
 btnAbrir.setActivo(cerraduraEstado);
 btnCerrar.setActivo(!cerraduraEstado);
 btnAbrir.dibujar();
 btnCerrar.dibujar();
 textSize(13);
 if(modoOscuro){
  fill(255,255,255);
 }else{
  fill(0,0,0);
 } //if(modoOscuro)/else
 text("Puerta:\n" + puertaEstado, width*0.5, height*0.8);
 
 panelSensor.dibujar();
 text(sensorEstado, width * 0.75, height * 0.475);
  if (!mousePressed) {
     btnActualizarEstado.setActivo(false);
     btnRegistrarTarjeta.setActivo(false);
     btnCancelarRegistro.setActivo(false);
     btnModoOscuro.setActivo(false);
   } //if(!mousePressed)
 btnActualizarEstado.dibujar();
 dibujarGraficoRegresion(width * 0.625, height * 0.51, width*0.25, height*0.3);
 
 panelRfid.dibujar(); 
 btnRegistrarTarjeta.dibujar();
 btnCancelarRegistro.dibujar();
 if(modoOscuro){
  fill(255,255,255);
  }else{
  fill(0,0,0);
  } //if(modoOscuro)/else
 text("Tarjetas registradas: "+ usuarios.size(), width*0.25, height * 0.60);
 text("Ultima tarjeta: " + ultimaTarjeta, width*0.25,height*0.65);
 text("Ultimo acceso: " + ultimoAcceso, width*0.25, height*0.7);
 if(estadoSistema == estadosSistema.INGRESANDO_NOMBRE){
  text("Nombre "+ idPendiente + ": " + nombre, width*0.5, height * 0.9);  
 } //if(estadoSistema == estadosSistema.INGRESANDO_NOMBRE)
} //draw()


//Detecta el evento de girar la rueda del raton y cambia la variable scroll para desplazar eventos en pantalla
void mouseWheel(processing.event.MouseEvent event){
 EVENTOS_VISIBLES = max(1, floor((panelEventos.alto * 0.75)/18));
 maxScroll = max(0, eventos.size() - EVENTOS_VISIBLES);
 scroll = constrain(scroll + event.getCount(), 0, maxScroll); 
} //mouseWheel

//Detecta el evento de presionar mouse y si está dentro del rango de un boton de la interfaz lo pulsa
void mousePressed(){
 if(estadoSistema == estadosSistema.INGRESANDO_NOMBRE){
   estadoActual = "Termina o cancela el registro actual primero";
   return;
 } //if(estadoSistema == estadosSistema.INGRESANDO_NOMBRE)

 for(int i = 0; i<3;i++){
  if(botonesLuces[i].fueClicado(mouseX, mouseY)) {
   boolean nuevoEstado=!lucesEstado[i]; 
   if(nuevoEstado){
    enviarComando("LUZ"+(i+1)+"="+"ENCENDIDA");
   }else{
    enviarComando("LUZ"+(i+1)+"="+"APAGADA");
   } //if(nuevoestado)/else
  break;
  } //if(botonesLuces[i].fueClicado(mouseX, mouseY))
 } //for()
  
 if(btnCerrar.fueClicado(mouseX, mouseY)){
  enviarComando("CERRAR");
 } //if(btnCerrar.fueClicado(mouseX, mouseY))
 if(btnAbrir.fueClicado(mouseX, mouseY)){
  enviarComando("ABRIR");
 } //if(btnAbrir.fueClicado(mouseX, mouseY))
 if(btnActualizarEstado.fueClicado(mouseX, mouseY)){
  enviarComando("ESTADO");
  btnActualizarEstado.setActivo(true);
 } // if(btnActualizarEstado.fueClicado(mouseX, mouseY))
 if(btnRegistrarTarjeta.fueClicado(mouseX, mouseY)){
  if(estadoSistema == estadosSistema.ESPERANDO_UID_REGISTRO){
   estadoActual = "Termina o cancela el registro actual primero";
   return;
  } //if(estadoSistema == estadosSistema.ESPERANDO_UID_REGISTRO)
  if(estadoSistema != estadosSistema.CONECTADO){
   estadoActual = "Conecta el ESP32 antes de registrar tarjetas"; 
   return;
   } //if(estadoSistema != estadosSistema.CONECTADO
   btnRegistrarTarjeta.setActivo(true);
   enviarComando("REGISTRAR");
   cambiarEstado(estadosSistema.ESPERANDO_UID_REGISTRO, "Modo de registro activado: Acerca una tarjeta al lector");
   nuevoEvento("Solicitud de registro RFID");
 } //if(btnRegistrarTarjeta.fueClicado(mouseX, mouseY)) 
 if(btnCancelarRegistro.fueClicado(mouseX, mouseY)){
  btnCancelarRegistro.setActivo(true);
  if(estadoSistema == estadosSistema.ESPERANDO_UID_REGISTRO || estadoSistema == estadosSistema.INGRESANDO_NOMBRE){
   enviarComando("CANCELAR_REGISTRO"); 
   cambiarEstado(estadosSistema.CONECTADO, "Registro cancelado");
  }else {
    estadoActual = "No hay un registro activo para cancelar"; 
   }//if(estadoSistema == estadosSistema.ESPERANDO_UID_REGISTRO || estadoSistema == estadosSistema.INGRESANDO_NOMBRE)/else
  return;
 } //if(btnCancelarRegistro.fueClicado(mouseX, mouseY))
 if(btnModoOscuro.fueClicado(mouseX, mouseY)){
  modoOscuro = !modoOscuro; 
  btnModoOscuro.setActivo(true);
  } //if(btnModoOscuro.fueClicado(mouseX, mouseY))
} //mousePressed

//Detecta el evento de presionar una tecla y si se está cargando un usuario la muestra en pantalla
void keyPressed(){
 if(estadoSistema != estadosSistema.INGRESANDO_NOMBRE){
  return; 
 } // if(estadoSistema != estadosSistema.INGRESANDO_NOMBRE)
 if (key == ENTER || key == RETURN){
  String usuario = nombre.trim();
  if(usuario.length() == 0){
   estadoActual = "Escribe un nombre antes de confirmar";
   return;
  } // if(usuario.length() == 0)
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
   } //if(nombre.length()>0)
  }else if(key >=32 && key !=127 && nombre.length()<40){
     nombre +=key;
  } //if (key == ENTER || key == RETURN)/else if
} //keyPressed()
