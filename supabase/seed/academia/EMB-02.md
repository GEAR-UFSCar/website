---
codigo: EMB-02
titulo: ESP32, comunicação e micro-ROS
nivel: Principal
area: Sistemas Embarcados
pontos: 50
ordem: 15
requisito: EMB-01
descricao: O elo entre o cérebro (PC, ROS, IA) e o corpo (motores e sensores). ESP32, barramentos (UART, I2C, SPI), Wi-Fi com TCP/UDP, como projetar um protocolo robusto com heartbeat e failsafe, e micro-ROS para colocar o microcontrolador direto na rede ROS 2. Recomendado ter feito ROS-01.
criterio: Repositório com firmware ESP32 que recebe comandos de velocidade por Wi-Fi (TCP/UDP ou micro-ROS) e publica telemetria (bateria, distância), com failsafe que para os motores após 500 ms sem comando, demonstrado em vídeo (desligar o PC/rede e o robô parar); README documentando o protocolo.
---
@@ texto 25 | ESP32: por que ele está em todo projeto
| | Arduino Uno | ESP32 |
|---|---|---|
| CPU | 8 bits, 16 MHz, 1 núcleo | 32 bits, até 240 MHz, 2 núcleos |
| RAM | 2 KB | ~320 KB (+ PSRAM em alguns) |
| Rede | — | Wi-Fi + Bluetooth |
| Tensão dos pinos | 5 V | **3,3 V** (5 V queima!) |
| Preço | similar | similar |

Variações: **ESP32-S3** (USB nativo, instruções para IA leve), **ESP32-C3** (barato, RISC-V), **ESP32-CAM** (com câmera, usada no AI Rover).

## Programando

Arduino IDE ou PlatformIO com o "core" ESP32: quase todo código Arduino funciona. Por baixo roda o **FreeRTOS**, um sistema operacional de tempo real: dá para criar **tarefas** que rodam em paralelo (uma lê sensores, outra cuida da rede), cada uma com prioridade.

```cpp
void tarefaSensores(void*) {
  for (;;) { lerUltrassom(); vTaskDelay(pdMS_TO_TICKS(50)); }   // aqui "delay" não trava as outras tarefas
}
void setup() { xTaskCreatePinnedToCore(tarefaSensores, "sens", 4096, nullptr, 1, nullptr, 1); }
```

## ⚠️ Níveis lógicos

ESP32 é **3,3 V**. O ECHO do HC-SR04 sai em 5 V: use divisor de tensão ou conversor de nível. Ligar 5 V direto num pino de entrada pode matar o chip (ELE-02).

## Arquitetura típica na GEAR

```
PC (ROS 2, YOLO)  ⇄ Wi-Fi ⇄  ESP32  ⇄ UART ⇄  Arduino (motores, sensores)
```

Ou, mais simples e moderno: **só a ESP32** fazendo tudo do lado do robô.

@@ texto 30 | Barramentos: UART, I2C e SPI
## UART (serial)

Dois fios (TX→RX, RX→TX) + GND. Ponto a ponto, assíncrono (os dois combinam a velocidade). É o que liga ESP32 ↔ Arduino e o PC ao robô por USB. A ESP32 tem 3 UARTs: use `Serial2` para não brigar com o USB de debug.

## I2C

Dois fios (**SDA** dados, **SCL** relógio) com **vários dispositivos** no mesmo barramento, cada um com um endereço (ex.: IMU MPU6050 em 0x68). Precisa de **resistores de pull-up** (muitos módulos já têm). Velocidade de 100–400 kHz. Típico para IMU, display OLED, sensores de distância a laser (VL53L0X).

```cpp
#include <Wire.h>
Wire.begin(21, 22);            // SDA, SCL na ESP32
// "scanner": tente Wire.beginTransmission(a) para a = 1..126 e veja quem responde
```

Dois sensores com o **mesmo endereço** no mesmo barramento = conflito. Soluções: pino de endereço alternativo, multiplexador (TCA9548A) ou desligar um pelo pino de enable.

## SPI

Quatro fios (MOSI, MISO, SCK, CS por dispositivo). Rápido (MHz), usado para cartão SD, displays maiores, alguns sensores e IMUs de alto desempenho.

## Escolhendo

| Precisa de... | Use |
|---|---|
| ligar dois processadores | UART |
| vários sensores lentos com poucos fios | I2C |
| muita velocidade | SPI |

## Fios longos e motores

I2C foi feito para distâncias curtas dentro de uma placa. Fio de 50 cm perto de motor gera erros intermitentes: fios curtos, trançados, e alimentação dos motores separada (ELE-02).

@@ texto 35 | Wi-Fi, TCP e UDP
## Conectar

```cpp
#include <WiFi.h>
WiFi.mode(WIFI_STA);
WiFi.begin("rede", "senha");
while (WiFi.status() != WL_CONNECTED) delay(200);   // aqui no setup, pode
Serial.println(WiFi.localIP());
```

Ou crie a própria rede (`WiFi.softAP("gear-rover", "senha123")`): ótimo em competição, onde o Wi-Fi do local é caótico.

## TCP × UDP

| | TCP | UDP |
|---|---|---|
| Entrega | garantida e em ordem | pode perder ou trocar a ordem |
| Conexão | sim (servidor/cliente) | não |
| Latência | maior, varia (retransmissões) | menor |
| Bom para | comandos que não podem se perder, configuração | stream de comandos de velocidade, telemetria |

Para controle contínuo, **UDP** costuma ser melhor: se um comando se perdeu, o próximo chega em 50 ms com o valor atualizado. Reenviar o velho (TCP) só atrasa. O AI Rover usa TCP, e funciona bem porque o volume é pequeno; meça no seu caso.

## Servidor TCP mínimo na ESP32

```cpp
WiFiServer servidor(3333);
WiFiClient cliente;
void setup() { /* conecta Wi-Fi */ servidor.begin(); }
void loop() {
  if (!cliente || !cliente.connected()) cliente = servidor.available();
  while (cliente && cliente.available()) processar(cliente.read());   // monta o JSON byte a byte
}
```

## Do lado do PC

```python
import socket, json
s = socket.create_connection(("192.168.4.1", 3333))
s.sendall(json.dumps({"N": 102, "D1": 1, "D2": 120}).encode())
```

## Wi-Fi é a parte frágil

Latência típica de 2–20 ms com picos de 100+ ms; interferência em ambiente cheio. **Projete supondo que a rede vai falhar.** É o assunto da próxima lição.

@@ texto 35 | Protocolo robusto: heartbeat e failsafe
Um robô com motor ligado e sem comando é perigoso. Regra inegociável da GEAR: **o robô para sozinho se o cérebro sumir**.

## Failsafe (watchdog de comando)

```cpp
unsigned long ultimoComando = 0;
void aoReceberComando(float v, float w) { aplicar(v, w); ultimoComando = millis(); }
void loop() {
  receber();
  if (millis() - ultimoComando > 500) pararMotores();   // 500 ms sem comando → para
}
```

O lado do PC manda comandos (ou um "heartbeat") **mesmo quando nada muda**, por exemplo a 20 Hz. Sem isso, o failsafe para o robô à toa.

## Um bom protocolo tem

1. **Delimitação** clara de mensagem (`{...}` no JSON, ou cabeçalho + tamanho em binário).
2. **Identificador/sequência**: para saber a que comando a resposta se refere e detectar perda.
3. **Validação**: campos esperados, valores dentro dos limites (nunca confie no que chega).
4. **Checksum** em protocolos binários (CRC) para detectar corrupção.
5. **Resposta/telemetria**: o robô conta como está (bateria, modo, erros).
6. **Versão**: quando o protocolo mudar, os dois lados sabem.

## JSON × binário

JSON é legível e fácil de depurar (dá para mandar pelo terminal). Binário é menor e mais rápido de interpretar. Para comandos a 20 Hz, JSON é ótimo; para telemetria a 500 Hz, considere binário (ou micro-ROS).

## Testes que a revisão vai querer ver

- Desligar o Wi-Fi do PC com o robô andando → para em ≤ 0,5 s.
- Mandar lixo pela rede → nada acontece de errado.
- Mandar velocidade absurda (999) → é limitada.

@@ texto 30 | micro-ROS: o microcontrolador na rede ROS 2
Em vez de inventar protocolo, o **micro-ROS** faz a ESP32 virar um **nó ROS 2 de verdade**: publica e assina tópicos com as mesmas mensagens (`Twist`, `Range`...).

## Como funciona

```
ESP32 (cliente micro-ROS)  ⇄ serial / Wi-Fi UDP ⇄  micro-ROS Agent (no PC)  ⇄  rede ROS 2
```

O **Agent** é um processo no PC que faz a ponte. Para o resto do sistema, a ESP32 é só mais um nó em `ros2 node list`.

```bash
# no PC (via docker, o jeito mais simples)
docker run -it --rm --net=host microros/micro-ros-agent:jazzy udp4 --port 8888
```

## No firmware

Bibliotecas: `micro_ros_arduino` ou `micro_ros_platformio`. A estrutura lembra o rclc (C):

```cpp
rclc_publisher_init_default(&pub, &no, ROSIDL_GET_MSG_TYPE_SUPPORT(sensor_msgs, msg, Range), "ultrassom");
rclc_subscription_init_default(&sub, &no, ROSIDL_GET_MSG_TYPE_SUPPORT(geometry_msgs, msg, Twist), "cmd_vel");
// executor chama o callback de cmd_vel; um timer publica a distância
```

Exemplos completos e oficiais: repositório `micro-ROS/micro_ros_arduino` (pasta examples) e o site micro.ros.org.

## Quando usar

- **Sim**: robô com ROS 2 no PC/Raspberry e sensores/motores na ESP32. Você ganha rosbag, RViz e as ferramentas de tudo que vem da placa.
- **Talvez não**: projeto pequeno sem ROS, ou memória muito apertada (cada publisher gasta RAM).

## Pegadinhas

- Versão do Agent e da biblioteca precisam bater com a distro (Jazzy).
- Reconexão: trate a perda do Agent (o exemplo de "reconnection" mostra como) e **mantenha o failsafe** de motores no firmware, independente do ROS.

@@ quiz 10 | Fixação: ESP32 e comunicação
? Você ligou o ECHO (5 V) do HC-SR04 direto num pino da ESP32. Risco?
- Nenhum
* Pode danificar a ESP32, que trabalha em 3,3 V
- Só a leitura fica invertida
- O sensor queima

? Dois sensores I2C com o mesmo endereço no mesmo barramento:
- Funcionam normalmente
* Conflitam; use endereço alternativo, multiplexador ou enable
- Precisam de SPI
- Precisam de mais pull-up

? Para mandar velocidade a 20 Hz por Wi-Fi, por que UDP costuma ser melhor que TCP?
* Um comando perdido logo é substituído pelo próximo; retransmitir o velho só adiciona atraso
- UDP é criptografado
- TCP não funciona na ESP32
- UDP garante a entrega

? O que é o failsafe de comando?
- Reiniciar a ESP32 a cada 500 ms
* Parar os motores se nenhum comando chegar dentro de um tempo limite
- Mandar o mesmo comando duas vezes
- Um fusível

? No micro-ROS, o que é o Agent?
- O firmware da ESP32
* Um processo no PC que faz a ponte entre o microcontrolador e a rede ROS 2
- Um tipo de mensagem
- Um sensor
