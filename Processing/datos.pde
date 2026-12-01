HashMap<String, String> usuarios = new HashMap<String, String>();
ArrayList <String> eventos;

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
   saveStrings(dataPath(ARCHIVO_USUARIOS), mensajes.toArray(new String[0]));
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
  enviarComando("USUARIOS=" + csv);
}
 
void cargarUsuarios(){
  
  File archivo = new File(dataPath(ARCHIVO_USUARIOS));
  if(!archivo.exists()){
    return;
  }
  String[] usuarioss = loadStrings(dataPath(ARCHIVO_USUARIOS));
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
 File archivo = new File(dataPath(ARCHIVO_EVENTOS));
 if(!archivo.exists()){
   return;
  }
 String[] eventosCarga = loadStrings(dataPath(ARCHIVO_EVENTOS));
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
   if(eventos.size() > MAX_EVENTOS){
    eventos.remove(0); 
   }
   saveStrings(dataPath(ARCHIVO_EVENTOS), eventos.toArray(new String[0]));
}
