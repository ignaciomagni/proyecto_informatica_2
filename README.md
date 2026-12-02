# Sistema de Domótica y Control de Acceso (ESP32 + Processing)

![Arduino](https://img.shields.io/badge/Arduino-00979D?style=for-the-badge&logo=Arduino&logoColor=white)
![ESP32](https://img.shields.io/badge/ESP32-E7352C?style=for-the-badge&logo=espressif&logoColor=white)
![Processing](https://img.shields.io/badge/Processing-006699?style=for-the-badge&logo=processing&logoColor=white)

Sistema integral de automatización del hogar y seguridad física basado en un microcontrolador **ESP32** que se comunica de forma bidireccional a través del **puerto serie** con una interfaz gráfica de escritorio desarrollada en **Processing**.

---

## Tabla de Contenidos

- [Descripción General](#descripción-general)
- [Arquitectura del Hardware (ESP32)](#arquitectura-del-hardware-esp32)
  - [1. Control de Acceso](#1-control-de-acceso)
  - [2. Iluminación](#2-iluminación)
  - [3. Monitoreo Ambiental](#3-monitoreo-ambiental)
  - [Diagrama de Conexiones](#diagrama-de-conexiones)
  - [Componentes](#componentes)
  - [Mapeo de Pines](#mapeo-de-pines)
  - [Diagrama de Bloques (Hardware)](#diagrama-de-bloques-hardware)
- [Interfaz de Usuario (Processing)](#interfaz-de-usuario-processing)
  - [Paneles de Control](#paneles-de-control)
  - [Predicción Térmica (Método Numérico)](#predicción-térmica-método-numérico)
  - [Vistas de la Interfaz](#vistas-de-la-interfaz)
  - [Diagrama de Bloques (Software)](#diagrama-de-bloques-software)
- [Requisitos e Instalación](#requisitos-e-instalación)

---

## Descripción General

El proyecto se divide en dos módulos principales que operan de forma sincronizada mediante comunicación serial:

1. **Microcontrolador programado (Arduino IDE / ESP32):** Gestiona los sensores, actuadores, lógica de seguridad, almacenamiento de usuarios y lectura ambiental en tiempo real.
2. **Interfaz Gráfica de Control (Processing):** Panel de monitoreo interactivo que permite supervisar el estado del sistema, accionar dispositivos de forma remota, registrar nuevas credenciales y visualizar proyecciones térmicas.

---

## Arquitectura del Hardware (ESP32)

El microcontrolador administra tres subsistemas principales:

### 1. Control de Acceso
- **Identificación RFID:** Lectura de tarjetas y llaveros mediante el módulo **MFRC522**, comparando el UID leído con una base de datos en memoria con capacidad de hasta **100 usuarios**.
- **Feedback Audiovisual y Actuación:**
  - **Acceso Autorizado:** Enciende el **LED verde**, emite un tono de confirmación en el *buzzer* y acciona un **servomotor (giro de 90°)** que desbloquea la cerradura.
  - **Acceso Denegado:** Enciende el **LED rojo** y emite una alerta sonora de error mediante el *buzzer*.
- **Apertura Interior y Autocierre:** Incluye un pulsador interno para apertura manual. La cerradura se vuelve a trabar automáticamente tras **3,5 segundos**, siempre que el sensor de puerta indique que está cerrada.
- **Modo de Registro:** Al activarse desde la interfaz, enciende un **LED amarillo** y aguarda hasta **30 segundos** para escanear y almacenar el UID de una nueva tarjeta.

### 2. Iluminación
- Control remoto de encendido y apagado de **3 canales independientes** (representados mediante LEDs) comandados directamente desde la interfaz de usuario.

### 3. Monitoreo Ambiental
- Adquisición periódica de temperatura y humedad cada **2,5 segundos** mediante un sensor digital **DHT11 / DHT22**, enviando las muestras por puerto serie para su visualización y análisis.

### Diagrama de Conexiones

![Diagrama de Conexiones ESP32](assets/diagrama_conexiones.png)

### Componentes

- **Microcontrolador:** ESP32
- **Sensores y Módulos:** Módulo RFID MFRC522, sensor DHT11, switch magnético / interruptor, pulsador
- **Actuadores e Indicadores:** Servomotor, buzzer, 6 LEDs
- **Componentes Pasivos y Montaje:** 6 resistencias de 10 kΩ, protoboard

### Mapeo de Pines

| Constante | Pin GPIO | Función |
| :--- | :---: | :--- |
| `PIN_LUZ_1` | `15` | Canal de iluminación 1 |
| `PIN_LUZ_2` | `16` | Canal de iluminación 2 |
| `PIN_LUZ_3` | `17` | Canal de iluminación 3 |
| `PIN_SWITCH` | `14` | Sensor de estado de puerta |
| `PIN_RFID_SS` | `5` | Selección de esclavo (SDA/SS) MFRC522 |
| `PIN_RFID_RST` | `22` | Reset MFRC522 |
| `PIN_LED_VERDE` | `32` | Indicador de acceso autorizado |
| `PIN_LED_AMARILLO` | `33` | Indicador de modo de registro |
| `PIN_LED_ROJO` | `25` | Indicador de acceso denegado |
| `PIN_SERVO` | `2` | Señal PWM del servomotor (cerradura) |
| `PIN_BOTON_INTERIOR` | `12` | Pulsador de apertura manual interior |
| `PIN_DHT` | `4` | Datos del sensor DHT11 / DHT22 |
| `PIN_BUZZER` | `13` | Alerta sonora |

### Diagrama de Bloques (Hardware)

![Diagrama de Bloques Arduino](assets/diagrama_bloques_arduino.png)

---

## Interfaz de Usuario (Processing)

La aplicación de escritorio presenta una barra superior con el **estado de conexión y operatividad del hardware/software** en tiempo real, acompañada de **5 paneles interactivos**. Además, cuenta con soporte para **Modo Oscuro y Modo Claro** y efectos *hover* dinámicos.

### Paneles de Control

| Panel | Función Principal | Características Destacadas |
| :--- | :--- | :--- |
| **1. Eventos Recientes** | Historial de actividad | Registra aperturas/cierres, accesos, pulsaciones y errores con fecha. Muestra 7 eventos en pantalla (navegable con rueda del mouse) y almacena hasta **100 registros**. |
| **2. Control de Luces** | Gestión de iluminación | 3 botones circulares interactivos (`Led 0`, `Led 1`, `Led 2`) con retroalimentación visual del estado actual. |
| **3. Control de Cerradura** | Actuación de acceso | Botones de **Abrir** y **Cerrar** sincronizados con el servomotor. Muestra el estado físico de la puerta (*Abierta*, *Cerrada* o *Desconocida*). |
| **4. Sensor Ambiental** | Telemetría y predicción | Muestra temperatura, humedad, pendiente térmica, temperatura estimada a 5 minutos y un gráfico de tendencia en tiempo real. Incluye botón de actualización manual. |
| **5. Usuarios RFID** | Gestión de credenciales | Permite iniciar o cancelar el registro de tarjetas. Muestra total de usuarios registrados, último UID leído y resultado del último intento de acceso. |

### Predicción Térmica (Método Numérico)

Para anticipar variaciones térmicas en el ambiente, el software implementa un algoritmo de **regresión lineal mediante el método de mínimos cuadrados** sobre las muestras recientes del sensor, calculando la pendiente de variación y proyectando la **temperatura estimada a 5 minutos**.

### Vistas de la Interfaz

| Modo Oscuro | Modo Claro |
| :---: | :---: |
| ![Interfaz Modo Oscuro](assets/interfaz_oscura.png) | ![Interfaz Modo Claro](assets/interfaz_clara.png) |

### Diagrama de Bloques (Software)

![Diagrama de Bloques Processing](assets/diagrama_bloques_processing.png)
