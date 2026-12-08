---
codigo: EMB-01
titulo: Arduino na prática
nivel: Fundamental
area: Sistemas Embarcados
pontos: 30
ordem: 13
requisito: ELE-01
descricao: Programar o microcontrolador que está dentro dos kits da GEAR, entendendo de verdade o que acontece: pinos digitais e analógicos, PWM, comunicação serial e o erro mais comum de todos, o código que trava esperando.
criterio: Vídeo curto e link do código (repositório) de um sketch NÃO bloqueante (sem delay no loop) que lê o HC-SR04, acende um LED proporcional à proximidade via PWM e imprime a distância na serial a 10 Hz, enquanto pisca outro LED a 1 Hz sem engasgar.
---
@@ texto 25 | O que é um microcontrolador
Um **microcontrolador** é um computador inteiro num chip: processador, memória e pinos que conversam com o mundo físico. O Arduino Uno usa um ATmega328P: 16 MHz e **2 KB de RAM** (sim, dois mil bytes). O LAFVIN e o OSOYOO têm um Arduino dentro (Uno ou Mega2560).

## Computador × microcontrolador

| | Raspberry Pi / PC | Arduino |
|---|---|---|
| Sistema operacional | Linux | nenhum: só o seu programa |
| Liga em | ~30 s | instantâneo |
| Bom para | visão, ROS, IA | ler sensores e acionar motores com tempo preciso |

Num robô sério, os dois trabalham juntos: o computador decide, o microcontrolador executa. É a arquitetura do AI Rover da GEAR (PC com YOLO → ESP32 → Arduino → motores).

## Estrutura de um sketch

```cpp
const int LED = 13;

void setup() {            // roda uma vez, ao ligar
  pinMode(LED, OUTPUT);
  Serial.begin(115200);
}

void loop() {             // roda para sempre, o mais rápido possível
  digitalWrite(LED, HIGH);
  delay(500);
  digitalWrite(LED, LOW);
  delay(500);
}
```

A linguagem é C++ com algumas facilidades. Você programa na **Arduino IDE** ou no **PlatformIO** (VS Code), mais profissional e que a GEAR recomenda para projetos.

## Gravando

1. Placa e porta certas (Ferramentas → Placa/Porta).
2. Upload. No Linux, se a porta recusar: `sudo usermod -aG dialout $USER` (PRG-01) e saia/entre da sessão.
3. Abra o **Monitor Serial** na mesma velocidade do `Serial.begin`.

## Sem simulador? Use o Wokwi

**wokwi.com** simula Arduino e ESP32 no navegador, com LEDs, botões, HC-SR04 e servo. Perfeito para treinar antes de pegar o kit emprestado.

@@ texto 30 | Pinos digitais, analógicos e PWM
## Digital: liga ou desliga

```cpp
pinMode(7, OUTPUT);  digitalWrite(7, HIGH);   // 5 V no pino 7
pinMode(2, INPUT_PULLUP);
bool apertado = digitalRead(2) == LOW;          // botão ligado ao GND
```

**Pull-up**: um pino de entrada "solto" lê lixo (flutua). O `INPUT_PULLUP` liga um resistor interno ao 5 V; o botão puxa para GND quando apertado. Por isso a lógica fica invertida (LOW = apertado).

**Bounce**: um botão mecânico "quica" e gera vários cliques em milissegundos. Ignore mudanças por ~20 ms depois de uma transição (debounce).

## Analógico: ler valores intermediários

```cpp
int bruto = analogRead(A0);              // 0 a 1023 (10 bits)
float volts = bruto * 5.0 / 1023.0;
```

Serve para potenciômetro, sensor de luz, tensão da bateria (com divisor, ELE-01).

## PWM: "meio ligado"

O Arduino não gera 2,5 V de verdade. Ele liga e desliga o pino muito rápido; a **proporção de tempo ligado** (duty cycle) define a média.

```cpp
analogWrite(9, 128);    // ~50% do tempo ligado (0 a 255)
```

Só funciona nos pinos marcados com `~`. É assim que se controla **brilho de LED e velocidade de motor** (pelo driver). No firmware do LAFVIN, a velocidade de 0 a 255 que você manda é exatamente esse duty cycle.

## Servo

```cpp
#include <Servo.h>
Servo s;  s.attach(10);  s.write(90);   // ângulo em graus
```

O servo recebe um pulso de 1 a 2 ms a cada 20 ms e se posiciona sozinho. O LAFVIN usa um para girar o ultrassom.

@@ texto 35 | O erro de todo iniciante: delay() trava o robô
Olhe este código. Parece inocente:

```cpp
void loop() {
  float d = lerDistancia();     // ~20 ms esperando o eco
  if (d < 20) pararMotores();
  piscarLed();                  // delay(500) dentro
}
```

Enquanto o `delay(500)` roda, **o Arduino não faz mais nada**. Se um obstáculo aparecer nesse meio segundo, o robô bate. Isso tem nome: **código bloqueante**.

## Caso real na GEAR

Mapeando o firmware original do LAFVIN, achamos exatamente isso: a leitura do ultrassom usa `pulseIn` (espera até ~19 ms) e ainda chama `delay(60)` no final; e mover o servo chama `delay(500)`. Por isso o robô original "engasga" quando gira o sensor. Saber ler isso é o que separa quem copia exemplo de quem projeta sistema.

## A solução: millis() e máquina de estados

`millis()` devolve há quantos ms o Arduino ligou. Em vez de **esperar**, você **confere se já deu a hora**:

```cpp
unsigned long ultimoPisca = 0, ultimaLeitura = 0;
bool ledLigado = false;

void loop() {
  unsigned long agora = millis();

  if (agora - ultimoPisca >= 500) {        // a cada 500 ms
    ultimoPisca = agora;
    ledLigado = !ledLigado;
    digitalWrite(13, ledLigado);
  }

  if (agora - ultimaLeitura >= 100) {      // a cada 100 ms (10 Hz)
    ultimaLeitura = agora;
    float d = lerDistancia();
    Serial.println(d);
  }
  // o loop volta aqui em microssegundos: sempre atento
}
```

Cada tarefa tem seu "relógio". O `loop` vira um **escalonador**: roda milhares de vezes por segundo e cada tarefa só age quando chega a vez dela.

Use `unsigned long` e a conta `agora - anterior >= intervalo`: assim funciona mesmo quando o `millis()` "dá a volta" (depois de ~49 dias).

## E o pulseIn?

Ainda bloqueia até ~25 ms. Para quase todo projeto da GEAR isso é aceitável a 10 Hz. Em projetos exigentes, use bibliotecas como **NewPing** (com o modo por timer) ou interrupções.

## Regra para levar para a vida

**Nada no `loop()` pode demorar muito.** Precisa esperar algo? Guarde o estado e volte depois. É a mesma ideia dos callbacks do ROS 2 e das máquinas de estado que você vai usar no GEAR Lab.

@@ texto 30 | Serial e o HC-SR04
## Serial: o seu printf e o seu canal com o PC

```cpp
Serial.begin(115200);
Serial.print("dist_cm=");  Serial.println(d, 1);
```

Os dois lados precisam usar a **mesma velocidade** (baud rate). Velocidade errada = caracteres estranhos.

Para **receber** comandos sem travar:

```cpp
if (Serial.available()) {
  char c = Serial.read();
  if (c == 'w') andarFrente();
}
```

O protocolo do LAFVIN vai além: manda **JSON** delimitado por `{` e `}` (ex.: `{"N":102,"D1":1,"D2":150}`) e o Arduino monta o pacote caractere a caractere, sem bloquear. Você vê isso na MOV-01.

A **Serial Plotter** da Arduino IDE desenha gráficos se você imprimir números separados por vírgula: ótima para ver ruído de sensor.

## HC-SR04 passo a passo

1. Pulso de 10 µs no **TRIG**.
2. O sensor emite 8 pulsos de ultrassom (40 kHz).
3. O **ECHO** fica em HIGH pelo tempo de ida e volta do som.
4. Distância = tempo × velocidade do som / 2.

```cpp
float lerDistanciaCm() {
  digitalWrite(TRIG, LOW);  delayMicroseconds(2);
  digitalWrite(TRIG, HIGH); delayMicroseconds(10);
  digitalWrite(TRIG, LOW);
  unsigned long us = pulseIn(ECHO, HIGH, 25000UL);   // timeout: ~4 m
  if (us == 0) return -1;                             // sem eco: inválida
  return us * 0.0343 / 2.0;                           // 343 m/s
}
```

## Pegadinhas do HC-SR04

- **Timeout = 0**: sem eco (longe demais, superfície inclinada ou macia). Trate como "inválido", não como "0 cm"!
- **Cone de ~15°**: enxerga o objeto mais próximo dentro do cone, não só o que está bem na frente.
- Dois sensores disparando juntos se atrapalham.
- Caso real GEAR: um LAFVIN respondia sempre 0. O multímetro mostrou o pino ECHO sempre em LOW: fio/sensor danificado, não código. **Meça antes de reescrever código.**

## Projeto da comprovação

Junte tudo: HC-SR04 a 10 Hz na serial, LED com brilho (PWM) maior quanto mais perto, e outro LED piscando a 1 Hz sem nenhum engasgo. **Proibido `delay()` no loop.** Pode fazer no Wokwi ou no kit.

@@ quiz 10 | Fixação: Arduino
? Por que `delay(500)` no loop é perigoso num robô?
- Gasta muita bateria
* Durante o delay o Arduino não lê sensores nem reage a nada
- Queima o pino do LED
- Não é perigoso
> Código bloqueante: o robô fica "cego" enquanto espera.

? `analogWrite(9, 64)` faz o quê?
- Coloca 64 V no pino 9
* Gera PWM com ~25% do tempo ligado no pino 9
- Lê o valor analógico do pino 9
- Liga o pino 9 por 64 ms

? O HC-SR04 retornou 0 (timeout do pulseIn). Como tratar?
- Obstáculo colado no sensor: parar
* Como leitura inválida (sem eco), e não como distância zero
- Reiniciar o Arduino
- Somar 2 cm

? Qual a forma correta de agendar uma tarefa a cada 100 ms sem bloquear?
- delay(100) no fim do loop
* if (millis() - ultima >= 100) { ultima = millis(); tarefa(); }
- while (millis() < 100) {}
- Usar um for de 100 voltas

? Para que serve o INPUT_PULLUP num botão?
* Evita o pino "flutuar" lendo lixo quando o botão está solto
- Aumenta a corrente do botão
- Inverte o 5 V para 0 V
- Faz o debounce sozinho
