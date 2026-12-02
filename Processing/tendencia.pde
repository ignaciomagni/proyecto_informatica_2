
//Parametros de la regresion lineal
float[] tiemposRegMin = new float[MAX_MUESTRAS_REG];
float[] tempsRegC = new float[MAX_MUESTRAS_REG];
int totalMuestrasReg = 0;
int tiempoBaseMsReg = 0;
boolean baseTiempoInicializada = false;

//Parametros de la grafica
float pendienteTemp = Float.NaN;    
float ordenadaTemp = Float.NaN;     
float tempProyectada5Min = Float.NaN; 

// Registra las muestras para su uso en la regresión lineal
void registrarMuestraRegresion(float tempC) {
  if (Float.isNaN(tempC)) {
    return;
  } // if (Float.isNaN(tempC))

  int ahoraMs = millis();
  if (!baseTiempoInicializada) {
    tiempoBaseMsReg = ahoraMs;
    baseTiempoInicializada = true;
  } //  if (!baseTiempoInicializada);

  float tMin = (ahoraMs - tiempoBaseMsReg) / 60000.0;

  if (totalMuestrasReg < MAX_MUESTRAS_REG) {
    tiemposRegMin[totalMuestrasReg] = tMin;
    tempsRegC[totalMuestrasReg] = tempC;
    totalMuestrasReg++;
  } else {
    
    for (int i = 0; i < MAX_MUESTRAS_REG - 1; i++) {
      tiemposRegMin[i] = tiemposRegMin[i + 1];
      tempsRegC[i] = tempsRegC[i + 1];
    } // for()
    tiemposRegMin[MAX_MUESTRAS_REG - 1] = tMin;
    tempsRegC[MAX_MUESTRAS_REG - 1] = tempC;
  } //  if (totalMuestrasReg < MAX_MUESTRAS_REG) / else

  calcularRegresionLineal();
} // registrarMuestraRegresion()

//Calcula una recta donde se minimiza el error de las muestras usando método de minimos cuadrados
void calcularRegresionLineal() {
  if (totalMuestrasReg < 2) {
    pendienteTemp = Float.NaN;
    ordenadaTemp = Float.NaN;
    tempProyectada5Min = Float.NaN;
    return;
  } // if (totalMuestrasReg < 2)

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
  } // for

  float n = totalMuestrasReg;
  float denominador = n * sumX2 - sumX * sumX;


  if (abs(denominador) < 1e-6) {
    pendienteTemp = 0.0;
    ordenadaTemp = sumY / n;
  } else {
    pendienteTemp = (n * sumXY - sumX * sumY) / denominador;
    ordenadaTemp = (sumY - pendienteTemp * sumX) / n;
  } //  if (abs(denominador) < 1e-6) / else

  float tiempoActualMin = tiemposRegMin[totalMuestrasReg - 1];
  tempProyectada5Min = predecirTemperatura(tiempoActualMin + 5.0);
} // calcularRegresiónLineal()


//Evalúa la recta de regresión lineal 5 minutos después de la última muestra
float predecirTemperatura(float futuroMin) {
  if (Float.isNaN(pendienteTemp) || Float.isNaN(ordenadaTemp)) {
    return Float.NaN;
  } // if (Float.isNaN(pendienteTemp) || Float.isNaN(ordenadaTemp))
  return pendienteTemp * futuroMin + ordenadaTemp;
} //predecirTemperatura


//Traza la recta de la regresión lineal y la dibuja en un panel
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
  } //  if (totalMuestrasReg < 2)

  float xMin = tiemposRegMin[0];
  float xMax = tiemposRegMin[totalMuestrasReg - 1];
  if (abs(xMax - xMin) < 1e-6) {
    xMax = xMin + 0.1;
  } // if (abs(xMax - xMin) < 1e-6)

  float yMin = tempsRegC[0];
  float yMax = tempsRegC[0];
  for (int i = 1; i < totalMuestrasReg; i++) {
    if (tempsRegC[i] < yMin) yMin = tempsRegC[i];
    if (tempsRegC[i] > yMax) yMax = tempsRegC[i];
  } // for
  if (!Float.isNaN(tempProyectada5Min)) {
    if (tempProyectada5Min < yMin) yMin = tempProyectada5Min;
    if (tempProyectada5Min > yMax) yMax = tempProyectada5Min;
  } // if (!Float.isNaN(tempProyectada5Min))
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
  } // for

  strokeWeight(1);
  fill(220);
  textAlign(LEFT, TOP);
  text("Regresion lineal (ventana de " + totalMuestrasReg + " muestras)", x0 + 12, y0 + 10);
} // dibujarGraficoRegresion()
