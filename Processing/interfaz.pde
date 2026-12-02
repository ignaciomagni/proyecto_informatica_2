
int bgColor = 0;
boolean modoOscuro = false;

//Declaración de objetos de panel
Panel panelEventos;
Panel panelLuces;
Panel panelCerradura;
Panel panelSensor;
Panel panelRfid;

//Declaración de objetos de Boton
Boton[] botonesLuces = new Boton[3];
Boton btnAbrir;
Boton btnCerrar;
Boton btnActualizarEstado;
Boton btnRegistrarTarjeta;
Boton btnCancelarRegistro;
Boton btnModoOscuro;

//Establece el dibujado del botón 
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
  } // boton()
  //Activa/desactiva el boton
  void setActivo(boolean activo){
   this.activo=activo; 
  } // setActivo()
  
  // Detecta si el mouse está encima del boton
  boolean fueClicado(float mx, float my){
   return dist(x,y,mx,my)<diametro * 0.5;
  } // fueClicado()
  
  //Dibuja el boton
  void dibujar(){
   if(modoOscuro){
    stroke(255,255,255);
   }else{
     stroke(0,0,0);
   }//if(modoOscuro) / else
    textAlign(CENTER, CENTER);
    textSize(13);
    if(!activo){
     if(modoOscuro){ 
      fill(0,0,0);
     }else{
      fill(255,255,255);
     } // if(modoOscuro) / else
     circle( x + 4, y + 4, diametro);
     circle(x, y, diametro);
     
     if(modoOscuro){ 
      fill(255,255,255);
     }else{
      fill(0,0,0);
     } // if(modoOscuro) / else
     text(texto,x,y);
    }else{
     if(modoOscuro){
     fill(255,255,255);
     }else{
      fill(0,0,0); 
     }  // if(modoOscuro) / else
     circle(x+4, y+4, diametro);
     if(modoOscuro){
      fill(0,0,0);
     }else{
      fill(255,255,255);
     }  // if(modoOscuro) / else
     text(texto,x+4,y+4);
    }
    fill(255,255,255);
  }//if(!activo) / ellse
}// class Boton

//Establece el dibujado de los paneles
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
 }//Panel()
 
 void dibujar(){
  rectMode(CENTER);
  textAlign(CENTER, CENTER);
  boolean mouseEnPanel = (x - ancho/2) <  mouseX & (x + ancho/2) > mouseX & (y-alto/2) < mouseY & (y+alto/2) > mouseY;
  
  if(mouseEnPanel){
   if(expancion < 15){
    expancion +=1;
    alto+=1;
    ancho+=1;
   } //  if(expancion < 15)
  }else{
   if(expancion > 0){
    expancion-=1;
    alto-=1;
    ancho-=1;
   } // if(expancion > 0)
  } // if(mouseEnPanel)/else
  
  if(modoOscuro){
   stroke(255,255,255);
   fill(0,0,0);
  }else{
   stroke(0,0,0);
   fill(255,255,255);
  } // if(modoOscuro) / else
  rect(x,y,ancho,alto,20);
  if(modoOscuro){
  fill(255,255,255);
  }else{
    fill(0,0,0);
  } // if(modoOscuro) / else
  textSize(13);
  textAlign(CENTER,CENTER);
  text(titulo, x, y-alto*0.4);
 }
} //class panel()

//Establece los valores de posición y tamaño de los paneles y botones de la interfaz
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
 } // for()

  btnAbrir = new Boton(width * 0.47, height * 0.7, width * 0.05, "Abrir");
  btnCerrar = new Boton(width * 0.53, height * 0.7, width * 0.05, "Cerrar");
  btnActualizarEstado = new Boton(width * 0.75, height * 0.35, width * 0.1, "Actualizar estado");
  btnRegistrarTarjeta = new Boton(width * 0.18, height * 0.8, width * 0.075, "Registrar\ntarjeta");
  btnCancelarRegistro = new Boton(width * 0.32, height * 0.8, width * 0.075, "Cancelar\nregistro");
  btnModoOscuro = new Boton(width*0.05, height*0.05, width*0.05, "☼");
} // inicializarInterfaz()
