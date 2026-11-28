// =========================================================================
// SEGUIDOR DE LÍNEA PID - VERSIÓN COMPETENCIA + BLUETOOTH APP (IM-HEM-101)
// =========================================================================
// CAMBIOS RESPECTO AL ORIGINAL:
//   • Se añade comunicación Bluetooth en el MISMO Serial del HC-05/HC-06
//     (conectado a TX/RX del Arduino, que usa Serial a 9600 baud por defecto
//      del módulo ZS-040 de fábrica — cámbialo a 115200 si ya lo reconfiguró).
//   • El loop envía una trama de telemetría cada TELEM_MS ms:
//       S:0000000001111100|E:1450|L:218|R:82|PID:68
//   • Recibe comandos de la app:
//       CMD:RUN\n  → arranca el carrito (si estaba parado por CMD:STOP)
//       CMD:STOP\n → frena inmediatamente
//       KP:<val>\n → actualiza Kp en RAM
//       KI:<val>\n → actualiza Ki en RAM
//       KD:<val>\n → actualiza Kd en RAM
//       VEL:<val>\n → actualiza velRecta y velArranque en RAM
//   • DEBUG se mantiene en 0 para liberar el puerto para el HC-05.
// =========================================================================

// DEBUG: 0 = usa Serial para Bluetooth. 1 = debug por Serial (sin BT).
#define DEBUG 0

// -------------------------------------------------------------------------
// 1. PINES
// -------------------------------------------------------------------------
#define S0 14            // A0 = PC0
#define S1 15            // A1 = PC1
#define S2 16            // A2 = PC2
#define S3 17            // A3 = PC3
#define OUT_MUX A4
#define LED_ON 11
#define BUTTON_PIN 12
#define NUM_SENSORS 16

#define IN1_IZQ 7
#define IN2_IZQ 8
#define ENA 6
#define IN1_DER 9
#define IN2_DER 4
#define ENB 5

// -------------------------------------------------------------------------
// 2. PISTA Y BARRA
// -------------------------------------------------------------------------
const int colorLinea = 1;
const int tipoBarra  = 1;
const bool INVERTIR_GIRO = true;

// -------------------------------------------------------------------------
// 3. PARÁMETROS AJUSTABLES (modificables en RAM desde la app)
// -------------------------------------------------------------------------
float Kp = 0.24;
float Ki = 0.0;
float Kd = 1.10;

const int PWM_MIN      = 35;
int velRecta           = 88;   // ← modificable por VEL:<val>
int velCurva           = 35;
const int velMax       = 165;
const int velMinRueda  = -50;
int velArranque        = 88;   // ← se iguala a velRecta al recibir VEL
const int velGiro      = 165;

const int KICK_VEL = 170;
const int KICK_MS  = 60;

const bool RETROCEDER_AL_PERDER = false;
const int  velRetroceso         = 60;
const unsigned int RETROCESO_MS = 400;

const bool DETECTAR_SATURACION  = true;
const int SENSORES_SATURADO     = 16;
const unsigned int SATURADO_MS  = 300;

const unsigned int BARRIDO_MS   = 500;
const int CICLOS_RECUPERAR      = 3;

const int ERR_CURVA             = 300;

const unsigned int  RAMPA_MS = 450;
const unsigned long CICLO_US = 2000;
const unsigned int  TIMEOUT_PERDIDA_MS = 2000;
const float FILTRO_D = 0.2;
const float INTEGRAL_MAX = 3000.0;

const int TRIM_IZQ = 100;
const int TRIM_DER = 100;

const unsigned int CAL_MS    = 8000;
const int RUIDO_MIN          = 150;
const int LINEA_MIN_SUMA     = 300;
const int RANGO_MIN          = 250;
const int MUX_SETTLE_US      = 8;

const int CRUCES_PARA_PARAR  = 0;
const int META_AVANCE_MS     = 120;

// ── Bluetooth / Telemetría ──────────────────────────────────────────────
const unsigned int TELEM_MS  = 40;   // Periodo de envío de trama (ms)
const unsigned long BT_BAUD  = 9600; // Cambiar a 115200 si el HC-05 ya está a esa velocidad

// -------------------------------------------------------------------------
// 4. VARIABLES GLOBALES
// -------------------------------------------------------------------------
int  norm[NUM_SENSORS];
int  minVal[NUM_SENSORS];
int  maxVal[NUM_SENSORS];
long factorEsc[NUM_SENSORS];
bool sensorValido[NUM_SENSORS];

int posicion = 750;
int lastPosition = 750;
int activos = 0;

int   error_pid = 0, lastError = 0;
float integral = 0, dFilt = 0;

int lastVelI = 0, lastVelD = 0, corrDbg = 0;
unsigned long tDbg = 0;
unsigned long tCiclo = 0, tInicio = 0, tPerdida = 0, tMeta = 0, tUltCruce = 0;
bool perdida = false, enCruce = false, metaPendiente = false;
int  cruces = 0;
int  lastPosBuena = 750;
unsigned long tSaturado = 0;
bool saturado = false;
int  vistas = 0;

const unsigned int ESTABLE_MS = 100;
bool enRacha = false;
unsigned long tRacha = 0, tUltVista = 0;

bool corriendo = false;         // arranca en false; espera CMD:RUN o botón

// ── RX buffer para comandos Bluetooth ──────────────────────────────────
char rxBuf[64];
uint8_t rxIdx = 0;

// ── Telemetría ──────────────────────────────────────────────────────────
unsigned long tTelem = 0;

// -------------------------------------------------------------------------
// 5. UTILIDADES
// -------------------------------------------------------------------------
inline bool botonPresionado() { return digitalRead(BUTTON_PIN) == LOW; }

void esperarBoton() {
  while (botonPresionado()) delay(10);
  while (!botonPresionado()) delay(10);
  delay(30);
  while (botonPresionado()) delay(10);
  delay(30);
}

void parpadearLED(int veces, int ms) {
  for (int i = 0; i < veces; i++) {
    digitalWrite(LED_BUILTIN, HIGH); delay(ms);
    digitalWrite(LED_BUILTIN, LOW);  delay(ms);
  }
}

// -------------------------------------------------------------------------
// 6. MOTORES
// -------------------------------------------------------------------------
int pwmReal(int v) { return constrain(v, 0, 255); }

void motorIzq(int v) {
  v = (long)v * TRIM_IZQ / 100;
  if (v >= 0) { digitalWrite(IN1_IZQ, HIGH); digitalWrite(IN2_IZQ, LOW);  analogWrite(ENA, pwmReal(v)); }
  else        { digitalWrite(IN1_IZQ, LOW);  digitalWrite(IN2_IZQ, HIGH); analogWrite(ENA, pwmReal(-v)); }
}

void motorDer(int v) {
  v = (long)v * TRIM_DER / 100;
  if (v >= 0) { digitalWrite(IN1_DER, HIGH); digitalWrite(IN2_DER, LOW);  analogWrite(ENB, pwmReal(v)); }
  else        { digitalWrite(IN1_DER, LOW);  digitalWrite(IN2_DER, HIGH); analogWrite(ENB, pwmReal(-v)); }
}

void moverPID(int vi, int vd) {
  if (vi > velMax) { vd -= (vi - velMax); vi = velMax; }
  if (vd > velMax) { vi -= (vd - velMax); vd = velMax; }
  vi = constrain(vi, velMinRueda, velMax);
  vd = constrain(vd, velMinRueda, velMax);
  lastVelI = vi; lastVelD = vd;
  motorIzq(vi);
  motorDer(vd);
}

void detener() {
  digitalWrite(IN1_IZQ, LOW); digitalWrite(IN2_IZQ, LOW); analogWrite(ENA, 0);
  digitalWrite(IN1_DER, LOW); digitalWrite(IN2_DER, LOW); analogWrite(ENB, 0);
}

void frenar() {
  digitalWrite(IN1_IZQ, HIGH); digitalWrite(IN2_IZQ, HIGH); analogWrite(ENA, 255);
  digitalWrite(IN1_DER, HIGH); digitalWrite(IN2_DER, HIGH); analogWrite(ENB, 255);
  delay(80);
  detener();
}

// -------------------------------------------------------------------------
// 7. SENSORES
// -------------------------------------------------------------------------
inline void seleccionarCanal(uint8_t c) {
#if defined(__AVR_ATmega328P__) || defined(__AVR_ATmega168__)
  PORTC = (PORTC & 0xF0) | (c & 0x0F);
#else
  digitalWrite(S0, c & 1);        digitalWrite(S1, (c >> 1) & 1);
  digitalWrite(S2, (c >> 2) & 1); digitalWrite(S3, (c >> 3) & 1);
#endif
}

inline int leerSensor(uint8_t canal) {
  seleccionarCanal(canal);
  delayMicroseconds(MUX_SETTLE_US);
  return analogRead(OUT_MUX);
}

bool leerPosicion() {
  long suma = 0, pesos = 0;
  activos = 0;
  for (int i = 0; i < NUM_SENSORS; i++) {
    int raw = leerSensor(i);
    long n = 0;
    if (sensorValido[i]) {
      n = ((long)(raw - minVal[i]) * factorEsc[i]) >> 8;
      n = constrain(n, 0, 1000);
      if (colorLinea == 0) n = 1000 - n;
      if (n < RUIDO_MIN) n = 0;
    }
    norm[i] = n;
    if (n > 500) activos++;
    long peso = (tipoBarra == 0) ? (i * 100L) : ((15 - i) * 100L);
    suma  += n * peso;
    pesos += n;
  }
  if (pesos >= LINEA_MIN_SUMA) {
    posicion = suma / pesos;
    lastPosition = posicion;
    return true;
  }
  return false;
}

// -------------------------------------------------------------------------
// 8. CALIBRACIÓN
// -------------------------------------------------------------------------
void calibrar() {
  for (int i = 0; i < NUM_SENSORS; i++) { minVal[i] = 1023; maxVal[i] = 0; }
  unsigned long t0 = millis(), tLed = 0;
  while (millis() - t0 < CAL_MS) {
    for (int i = 0; i < NUM_SENSORS; i++) {
      int v = leerSensor(i);
      if (v < minVal[i]) minVal[i] = v;
      if (v > maxVal[i]) maxVal[i] = v;
    }
    if (millis() - tLed > 80) { tLed = millis(); digitalWrite(LED_BUILTIN, !digitalRead(LED_BUILTIN)); }
  }
  int malos = 0;
  for (int i = 0; i < NUM_SENSORS; i++) {
    int rango = maxVal[i] - minVal[i];
    sensorValido[i] = (rango >= RANGO_MIN);
    factorEsc[i] = sensorValido[i] ? (256000L / rango) : 0;
    if (!sensorValido[i]) malos++;
  }
  parpadearLED(malos == 0 ? 3 : 10, malos == 0 ? 150 : 50);
}

// -------------------------------------------------------------------------
// 9. TELEMETRÍA → Bluetooth
// -------------------------------------------------------------------------
void enviarTelemetria() {
  // S:BBBBBBBBBBBBBBBB|E:±XXXX|L:XXX|R:XXX|PID:±XXX
  Serial.print(F("S:"));
  for (int i = 0; i < NUM_SENSORS; i++) {
    Serial.print(norm[i] > 500 ? '1' : '0');
  }
  Serial.print(F("|E:"));
  Serial.print(error_pid);
  Serial.print(F("|L:"));
  Serial.print(constrain(lastVelI, 0, 255));
  Serial.print(F("|R:"));
  Serial.print(constrain(lastVelD, 0, 255));
  Serial.print(F("|PID:"));
  Serial.println(corrDbg);
}

// -------------------------------------------------------------------------
// 10. RECEPCIÓN DE COMANDOS ← Bluetooth
// -------------------------------------------------------------------------
void procesarComando(const char* cmd) {
  if (strncmp(cmd, "CMD:RUN", 7) == 0) {
    if (!corriendo) {
      corriendo = true;
      tInicio = millis();
      tCiclo = micros();
      perdida = false;
      integral = 0;
      dFilt = 0;
      if (KICK_MS > 0) {
        motorIzq(KICK_VEL);
        motorDer(KICK_VEL);
        delay(KICK_MS);
      }
    }
  }
  else if (strncmp(cmd, "CMD:STOP", 8) == 0) {
    frenar();
    corriendo = false;
    lastVelI = 0; lastVelD = 0; corrDbg = 0;
    digitalWrite(LED_BUILTIN, HIGH);
  }
  else if (strncmp(cmd, "KP:", 3) == 0) {
    Kp = atof(cmd + 3);
  }
  else if (strncmp(cmd, "KI:", 3) == 0) {
    Ki = atof(cmd + 3);
  }
  else if (strncmp(cmd, "KD:", 3) == 0) {
    Kd = atof(cmd + 3);
  }
  else if (strncmp(cmd, "VEL:", 4) == 0) {
    int v = atoi(cmd + 4);
    velRecta    = constrain(v, 0, 255);
    velArranque = velRecta;
  }
}

void leerBluetooth() {
  while (Serial.available()) {
    char c = Serial.read();
    if (c == '\n' || c == '\r') {
      if (rxIdx > 0) {
        rxBuf[rxIdx] = '\0';
        procesarComando(rxBuf);
        rxIdx = 0;
      }
    } else {
      if (rxIdx < 63) rxBuf[rxIdx++] = c;
      else rxIdx = 0;   // desbordamiento → descarta
    }
  }
}

// -------------------------------------------------------------------------
// 11. PARO
// -------------------------------------------------------------------------
void paro() {
  frenar();
  corriendo = false;
  lastVelI = 0; lastVelD = 0; corrDbg = 0;
  digitalWrite(LED_BUILTIN, HIGH);
}

// -------------------------------------------------------------------------
// 12. SETUP
// -------------------------------------------------------------------------
void setup() {
  pinMode(IN1_IZQ, OUTPUT); pinMode(IN2_IZQ, OUTPUT); pinMode(ENA, OUTPUT);
  pinMode(IN1_DER, OUTPUT); pinMode(IN2_DER, OUTPUT); pinMode(ENB, OUTPUT);
  detener();

  pinMode(S0, OUTPUT); pinMode(S1, OUTPUT); pinMode(S2, OUTPUT); pinMode(S3, OUTPUT);
  pinMode(OUT_MUX, INPUT);
  pinMode(LED_ON, OUTPUT);
  pinMode(LED_BUILTIN, OUTPUT);
  pinMode(BUTTON_PIN, INPUT_PULLUP);
  digitalWrite(LED_ON, HIGH);

#if defined(__AVR_ATmega328P__) || defined(__AVR_ATmega168__)
  ADCSRA = (ADCSRA & 0xF8) | 0x05;   // ADC rápido (~26 us)
#endif

  // HC-05/HC-06 por defecto vienen a 9600. Si ya reconfiguró a 115200, cambie BT_BAUD.
  Serial.begin(BT_BAUD);

  // PULSACIÓN 1: calibrar
  digitalWrite(LED_BUILTIN, HIGH);
  esperarBoton();
  calibrar();

  // PULSACIÓN 2: listo para recibir CMD:RUN desde la app (o botón físico)
  digitalWrite(LED_BUILTIN, HIGH);
  esperarBoton();
  parpadearLED(5, 100);

  if (leerPosicion()) lastError = posicion - 750;

  // El carrito NO arranca solo; espera CMD:RUN de la app.
  // Si se quiere arrancar desde el botón físico, se activa corriendo = true aquí.
  corriendo = true;   // ← Comportamiento original: arranca con el botón físico.
                      //   Si se prefiere control total desde la app, poner false.
  tInicio = millis();
  tCiclo  = micros();

  if (KICK_MS > 0) {
    motorIzq(KICK_VEL);
    motorDer(KICK_VEL);
    delay(KICK_MS);
  }
}

// -------------------------------------------------------------------------
// 13. LOOP
// -------------------------------------------------------------------------
void loop() {
  // ── Leer comandos BT (siempre, incluso detenido) ──────────────────────
  leerBluetooth();

  // ── Enviar telemetría periódica ────────────────────────────────────────
  unsigned long ahora_ms = millis();
  if (ahora_ms - tTelem >= TELEM_MS) {
    tTelem = ahora_ms;
    enviarTelemetria();
  }

  if (!corriendo) return;

  // ── Ciclo de control ───────────────────────────────────────────────────
  unsigned long ahora = micros();
  if (ahora - tCiclo < CICLO_US) return;
  tCiclo = ahora;

  // Paro físico con botón
  if (botonPresionado()) { paro(); return; }

  bool visible = leerPosicion();

  // Conteo de cruces / meta
  if (CRUCES_PARA_PARAR > 0) {
    bool cruce = (activos >= 13);
    if (cruce && !enCruce && (millis() - tUltCruce > 200)) {
      tUltCruce = millis();
      if (++cruces >= CRUCES_PARA_PARAR) { metaPendiente = true; tMeta = millis(); }
    }
    enCruce = cruce;
    if (metaPendiente && (millis() - tMeta >= META_AVANCE_MS)) { paro(); return; }
  }

  // Saturación
  saturado = false;
  if (DETECTAR_SATURACION && visible && activos >= SENSORES_SATURADO) {
    if (tSaturado == 0) tSaturado = millis();
    if (millis() - tSaturado > SATURADO_MS) { visible = false; saturado = true; }
  } else {
    tSaturado = 0;
    if (visible) lastPosBuena = posicion;
  }

  // Recuperación
  if (perdida) {
    if (visible) { if (++vistas < CICLOS_RECUPERAR) visible = false; }
    else vistas = 0;
  }

  // Línea perdida
  if (!visible) {
    if (!perdida) {
      perdida = true; vistas = 0;
      bool larga = enRacha && (tUltVista - tRacha >= ESTABLE_MS);
      if (larga || tPerdida == 0) tPerdida = millis();
    }
    enRacha = false;
    unsigned long tp = millis() - tPerdida;
    if (tp > TIMEOUT_PERDIDA_MS) { paro(); return; }

    if (RETROCEDER_AL_PERDER && tp < RETROCESO_MS) {
      lastVelI = -velRetroceso; lastVelD = -velRetroceso;
      motorIzq(-velRetroceso);
      motorDer(-velRetroceso);
    } else {
      unsigned long tb = RETROCEDER_AL_PERDER ? (tp - RETROCESO_MS) : tp;
      bool izq = (lastPosBuena < 750);
      if (INVERTIR_GIRO) izq = !izq;
      if (tb >= BARRIDO_MS && ((tb - BARRIDO_MS) / (2UL * BARRIDO_MS)) % 2 == 0) izq = !izq;
      if (izq) moverPID(velMinRueda, velGiro);
      else     moverPID(velGiro, velMinRueda);
    }
    return;
  }

  error_pid = posicion - 750;

  if (perdida) { perdida = false; lastError = error_pid; dFilt = 0; integral = 0; }

  if (!enRacha) { enRacha = true; tRacha = millis(); }
  tUltVista = millis();

  // PID
  float d = error_pid - lastError;
  dFilt += (d - dFilt) * FILTRO_D;
  lastError = error_pid;

  integral += error_pid;
  integral = constrain(integral, -INTEGRAL_MAX, INTEGRAL_MAX);

  int correccion = (int)(Kp * error_pid + Ki * integral + Kd * dFilt);

  // Velocidad adaptativa
  unsigned long t = millis() - tInicio;
  int vCurva = min(velCurva, velRecta);
  int vIni   = min(velArranque, velRecta);
  int tope   = velRecta;
  if (t < RAMPA_MS) tope = vIni + (long)(velRecta - vIni) * t / RAMPA_MS;

  int fCurva = max(0, ERR_CURVA - abs(error_pid));
  int vBase  = vCurva + (long)(tope - vCurva) * fCurva / ERR_CURVA;
  if (vBase < PWM_MIN) vBase = PWM_MIN;

  corrDbg = correccion;
  int signo = INVERTIR_GIRO ? -1 : 1;
  moverPID(vBase + signo * correccion, vBase - signo * correccion);
}
