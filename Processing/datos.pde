HashMap<String, String> usuarios = new HashMap<String, String>();
ArrayList<String> eventos = new ArrayList<String>();

//Se asegura que la carpeta data exista, en caso de no hacerlo la crea
void asegurarCarpetaData() {
  File carpetaData = new File(dataPath(""));
  if (!carpetaData.exists()) {
    carpetaData.mkdirs();
  } // if (!carpetaData.exists())
} // asegurarCarpetaData
 
// Guarda los usuarios en un archivo .csv
void guardarUsuarios(){
 ArrayList<String> linea = new ArrayList<String>();
 for(String id: usuarios.keySet()){
   linea.add(id + "," + usuarios.get(id).replace(","," "));
   } // for()
   asegurarCarpetaData();
   saveStrings(dataPath(ARCHIVO_USUARIOS), linea.toArray(new String[0]));
} // guardarUsuarios()

// Procesa el String recibido para su lectura correcta, elimina comas, guiones, espcios y puntos dobles
String procesarTexto(String texto){
   if(texto == null){
    return ""; 
   } //  if(texto == null)
   texto = trim(texto).toUpperCase().replace(" ","").replace(":", "").replace("-","");
   return texto;
} // procesarTexto()
 
 //Envía los usuarios cargados al ESP32
void sincronizarUsuarios(){
  String csv = "";
  for(String id:usuarios.keySet()){
    if(csv.length()>0){
      csv += ",";
    } // if(csv.length()>0)
    csv += id;
  } // for()
  enviarComando("USUARIOS=" + csv);
} // sincronizarUsuarios()
 
 //Carga los usuarios del archivo
void cargarUsuarios(){
  File archivo = new File(dataPath(ARCHIVO_USUARIOS));
  if(!archivo.exists()){
    return;
  } //  if(!archivo.exists())
  String[] usuarioss = loadStrings(dataPath(ARCHIVO_USUARIOS));
  if (usuarioss == null){
    return; 
  } // if (usuarioss == null)
  for(String usuario: usuarioss){
    int coma = usuario.indexOf(',');
    if(coma>0){
      String id=procesarTexto(usuario.substring(0, coma));
      String nombre = usuario.substring(coma+1);
      if(id.length()>0 && nombre.length()>0){
       usuarios.put(id, nombre); 
      } //  if(id.length()>0 && nombre.length()>0)
    } //  if(coma>0)
  } // for()
} // cargarUsuarios()

//Carga los eventos del archivo
void cargarEventos(){
 eventos.clear();
 File archivo = new File(dataPath(ARCHIVO_EVENTOS));
 if(!archivo.exists()){
   return;
  } // if(!archivo.exists())
 String[] eventosCarga = loadStrings(dataPath(ARCHIVO_EVENTOS));
 if(eventosCarga == null){
    return; 
  } // if(eventosCarga == null)
  for(String eventoActual : eventosCarga){
    if(eventoActual != null && trim(eventoActual).length()>0) {
      eventos.add(eventoActual);
    }   //  if(eventoActual != null && trim(eventoActual).length()>0)
  } // for()
  while(eventos.size()>MAX_EVENTOS){
    eventos.remove(0);
   } // while
 }
 
 // Guarda un evento nuevo en el archivo .csv
 void nuevoEvento(String evento){
   asegurarCarpetaData();
   String fecha = nf(day(), 2) + "/" + nf(month(), 2) + "-" + year();
   String registro = fecha +" "+ evento;
   eventos.add(registro);
   if(eventos.size() > MAX_EVENTOS){
    eventos.remove(0); 
   }// if(eventos.size() > MAX_EVENTOS)
   saveStrings(dataPath(ARCHIVO_EVENTOS), eventos.toArray(new String[0]));
} // nuevoEvento()
