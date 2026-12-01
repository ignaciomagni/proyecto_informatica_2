import processing.serial.*;

String estadoActual = "Conectando ESP...";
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
    int maxScroll = max(0, eventos.size() - EVENTOS_VISIBLES);
    scroll = constrain(scroll, 0, maxScroll);
    for (int i = scroll; i < min(eventos.size(), scroll + EVENTOS_VISIBLES); i++) {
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

void mouseWheel(processing.event.MouseEvent event){
  
  scroll+= event.getCount(); 
  if(scroll < 0){
    scroll = 0; 
   }
  if(scroll>=(eventos.size()-EVENTOS_VISIBLES)){
   scroll = eventos.size()-EVENTOS_VISIBLES; 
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
