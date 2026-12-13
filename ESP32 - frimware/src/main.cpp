
#include <Arduino.h>
#include <WiFi.h>
#include <WiFiUdp.h>
#include <WebServer.h>
#include <math.h>



const char* WIFI_SSID = "jangkrek RC";
const char* WIFI_PASSWORD = "haha 123";

IPAddress localIP(192, 168, 4, 1);
IPAddress gateway(192, 168, 4, 1);
IPAddress subnet(255, 255, 255, 0);


WiFiUDP udp;
WebServer server(80);

const uint16_t UDP_PORT = 4210;



#define ENA 25
#define IN1 26
#define IN2 27


#define ENB 18
#define IN3 32
#define IN4 33


const uint32_t PWM_FREQUENCY = 1000;
const uint8_t PWM_RESOLUTION = 8;

const int PWM_MAXIMUM = 255;


const int RACING_PWM = 200;


const unsigned long FAILSAFE_TIMEOUT = 500;

unsigned long lastPacketTime = 0;

bool receivedCommand = false;
bool failsafeActive = false;



int motorA = 0;
int motorB = 0;
int speedValue = 0;

String currentCommand = "STOP";
String currentMode = "RACING";



bool wifiStarted = false;
bool udpStarted = false;




void initializeMotors() {

  Serial.println();
  Serial.println("[MOTOR] Initializing...");

  pinMode(IN1, OUTPUT);
  pinMode(IN2, OUTPUT);

  pinMode(IN3, OUTPUT);
  pinMode(IN4, OUTPUT);

  bool pwmA = ledcAttach(
    ENA,
    PWM_FREQUENCY,
    PWM_RESOLUTION
  );

  bool pwmB = ledcAttach(
    ENB,
    PWM_FREQUENCY,
    PWM_RESOLUTION
  );

  Serial.print("[MOTOR] PWM A: ");
  Serial.println(pwmA ? "OK" : "FAILED");

  Serial.print("[MOTOR] PWM B: ");
  Serial.println(pwmB ? "OK" : "FAILED");

  if (!pwmA || !pwmB) {
    Serial.println("[ERROR] PWM initialization failed!");
    return;
  }

  digitalWrite(IN1, LOW);
  digitalWrite(IN2, LOW);

  digitalWrite(IN3, LOW);
  digitalWrite(IN4, LOW);

  ledcWrite(ENA, 0);
  ledcWrite(ENB, 0);

  Serial.println("[MOTOR] Initialization complete.");
}



void stopMotors() {

  ledcWrite(ENA, 0);
  ledcWrite(ENB, 0);

  digitalWrite(IN1, LOW);
  digitalWrite(IN2, LOW);

  digitalWrite(IN3, LOW);
  digitalWrite(IN4, LOW);

  motorA = 0;
  motorB = 0;
  speedValue = 0;
}



void setMotorA(int value) {

  value = constrain(
    value,
    -PWM_MAXIMUM,
    PWM_MAXIMUM
  );

  if (value > 0) {

    digitalWrite(IN1, HIGH);
    digitalWrite(IN2, LOW);

  }
  else if (value < 0) {

    digitalWrite(IN1, LOW);
    digitalWrite(IN2, HIGH);

  }
  else {

    digitalWrite(IN1, LOW);
    digitalWrite(IN2, LOW);

  }

  ledcWrite(ENA, abs(value));

  motorA = value;
}




void setMotorB(int value) {

  value = constrain(
    value,
    -PWM_MAXIMUM,
    PWM_MAXIMUM
  );

  if (value > 0) {

    digitalWrite(IN3, HIGH);
    digitalWrite(IN4, LOW);

  }
  else if (value < 0) {

    digitalWrite(IN3, LOW);
    digitalWrite(IN4, HIGH);

  }
  else {

    digitalWrite(IN3, LOW);
    digitalWrite(IN4, LOW);

  }

  ledcWrite(ENB, abs(value));

  motorB = value;
}


void applyMotors(int left, int right) {

  left = constrain(
    left,
    -PWM_MAXIMUM,
    PWM_MAXIMUM
  );

  right = constrain(
    right,
    -PWM_MAXIMUM,
    PWM_MAXIMUM
  );

  setMotorA(left);
  setMotorB(right);

  speedValue = (
    abs(left) + abs(right)
  ) / 2;

  Serial.print("[MOTOR] A=");
  Serial.print(motorA);

  Serial.print(" B=");
  Serial.println(motorB);
}



void racingControl(String command) {

  currentMode = "RACING";
  currentCommand = command;

  int left = 0;
  int right = 0;

  const int P = RACING_PWM;

  if (command == "F") {

    left = P;
    right = P;

  }
  else if (command == "B") {

    left = -P;
    right = -P;

  }
  else if (command == "L") {

    left = -P;
    right = P;

  }
  else if (command == "R") {

    left = P;
    right = -P;

  }
  else if (command == "FL") {

    left = P * 0.55;
    right = P;

  }
  else if (command == "FR") {

    left = P;
    right = P * 0.55;

  }
  else if (command == "BL") {

    left = -(P * 0.55);
    right = -P;

  }
  else if (command == "BR") {

    left = -P;
    right = -(P * 0.55);

  }
  else {

    stopMotors();
    currentCommand = "STOP";
    return;

  }

  applyMotors(left, right);
}




void busControl(
  int throttle,
  int steering,
  int brake,
  int gear
) {

  currentMode = "SIMULATOR";

  throttle = constrain(throttle, 0, 255);
  steering = constrain(steering, -100, 100);
  brake = constrain(brake, 0, 255);
  gear = constrain(gear, -1, 3);

  // Neutral
  if (gear == 0) {

    stopMotors();
    currentCommand = "NEUTRAL";

    return;
  }

  // Brake
  if (brake > 0) {

    stopMotors();
    currentCommand = "BRAKE";

    return;
  }

  float gearRatio = 0.0;

  if (gear == -1) {
    gearRatio = 0.33;
  }
  else if (gear == 1) {
    gearRatio = 0.33;
  }
  else if (gear == 2) {
    gearRatio = 0.66;
  }
  else if (gear == 3) {
    gearRatio = 1.0;
  }

  int direction = (gear == -1) ? -1 : 1;

  float baseSpeed = throttle * gearRatio;

  float steeringFactor = steering / 100.0;

  float leftSpeed =
    baseSpeed * (1.0 + steeringFactor);

  float rightSpeed =
    baseSpeed * (1.0 - steeringFactor);

  int left =
    (int)round(leftSpeed) * direction;

  int right =
    (int)round(rightSpeed) * direction;

  left = constrain(left, -255, 255);
  right = constrain(right, -255, 255);

  applyMotors(left, right);

  currentCommand = "DRIVE";
}



void processPacket(String packet) {

  packet.trim();

  if (packet.length() == 0) {
    return;
  }

  Serial.print("[COMMAND] ");
  Serial.println(packet);

  // STOP
  if (packet == "X" || packet == "STOP") {

    lastPacketTime = millis();
    receivedCommand = true;
    failsafeActive = false;

    stopMotors();

    currentCommand = "STOP";

    return;
  }

  // RACING: C,F
  if (packet.startsWith("C,")) {

    String command = packet.substring(2);
    command.trim();

    if (
      command == "F" ||
      command == "B" ||
      command == "L" ||
      command == "R" ||
      command == "FL" ||
      command == "FR" ||
      command == "BL" ||
      command == "BR"
    ) {

      lastPacketTime = millis();
      receivedCommand = true;
      failsafeActive = false;

      racingControl(command);

    }

    return;
  }

  // BUS: D,throttle,steering,brake,gear
  if (packet.startsWith("D,")) {

    int throttle = 0;
    int steering = 0;
    int brake = 0;
    int gear = 0;

    int result = sscanf(
      packet.c_str(),
      "D,%d,%d,%d,%d",
      &throttle,
      &steering,
      &brake,
      &gear
    );

    if (result == 4) {

      lastPacketTime = millis();
      receivedCommand = true;
      failsafeActive = false;

      busControl(
        throttle,
        steering,
        brake,
        gear
      );

    }

    return;
  }

  Serial.println("[UDP] UNKNOWN COMMAND");
}


void handleUDP() {

  int packetSize = udp.parsePacket();

  if (packetSize <= 0) {
    return;
  }

  char incoming[128];

  int len = udp.read(
    incoming,
    sizeof(incoming) - 1
  );

  if (len <= 0) {
    return;
  }

  incoming[len] = '\0';

  Serial.print("[UDP RX] ");
  Serial.print(incoming);

  Serial.print(" FROM ");
  Serial.println(udp.remoteIP());

  processPacket(String(incoming));
}




void handleStatus() {

  String json = "{";

  json += "\"wifi\":\"CONNECTED\",";
  json += "\"ssid\":\"";
  json += WIFI_SSID;
  json += "\",";

  json += "\"ip\":\"";
  json += WiFi.softAPIP().toString();
  json += "\",";

  json += "\"motorA\":";
  json += String(motorA);
  json += ",";

  json += "\"motorB\":";
  json += String(motorB);
  json += ",";

  json += "\"speed\":";
  json += String(speedValue);
  json += ",";

  json += "\"command\":\"";
  json += currentCommand;
  json += "\",";

  json += "\"mode\":\"";
  json += currentMode;
  json += "\",";

  json += "\"failsafe\":";
  json += failsafeActive ? "true" : "false";

  json += "}";

  server.send(
    200,
    "application/json",
    json
  );
}



void handleRoot() {

  String message;

  message += "JANGKREK RC ONLINE\n";
  message += "SSID: ";
  message += WIFI_SSID;

  message += "\nIP: ";
  message += WiFi.softAPIP().toString();

  message += "\nUDP PORT: 4210";
  message += "\nHTTP STATUS: /status";

  server.send(
    200,
    "text/plain",
    message
  );
}




void checkFailsafe() {

  if (!receivedCommand) {
    return;
  }

  if (
    millis() - lastPacketTime >
    FAILSAFE_TIMEOUT
  ) {

    if (!failsafeActive) {

      stopMotors();

      failsafeActive = true;

      currentCommand = "FAILSAFE";

      Serial.println(
        "[SAFETY] FAILSAFE ACTIVATED"
      );

    }

  }
}




void initializeWiFi() {

  Serial.println();
  Serial.println("[WIFI] Starting Access Point...");

  WiFi.persistent(false);
  WiFi.mode(WIFI_AP);
  WiFi.setSleep(false);

  bool configOK = WiFi.softAPConfig(
    localIP,
    gateway,
    subnet
  );

  Serial.print("[WIFI] CONFIG: ");
  Serial.println(configOK ? "OK" : "FAILED");

  wifiStarted = WiFi.softAP(
    WIFI_SSID,
    WIFI_PASSWORD,
    6,
    0,
    4
  );

  Serial.print("[WIFI] AP: ");
  Serial.println(wifiStarted ? "STARTED" : "FAILED");

  Serial.print("[WIFI] SSID: ");
  Serial.println(WIFI_SSID);

  Serial.print("[WIFI] IP: ");
  Serial.println(WiFi.softAPIP());

}



void initializeServers() {

  Serial.println("[SERVER] Starting UDP...");

  udpStarted = udp.begin(UDP_PORT);

  Serial.print("[SERVER] UDP: ");
  Serial.println(udpStarted ? "READY" : "FAILED");

  server.on(
    "/",
    HTTP_GET,
    handleRoot
  );

  server.on(
    "/status",
    HTTP_GET,
    handleStatus
  );

  server.begin();

  Serial.println("[SERVER] HTTP: READY");
}



void setup() {

  Serial.begin(115200);

  delay(1000);

  Serial.println();
  Serial.println("================================");
  Serial.println("       NEXUS RC SYSTEM");
  Serial.println("================================");

  initializeMotors();

  initializeWiFi();

  initializeServers();

  stopMotors();

  Serial.println("================================");
  Serial.println("       SYSTEM READY");
  Serial.println("================================");

}


void loop() {

  handleUDP();

  server.handleClient();

  checkFailsafe();

  delay(1);

}
