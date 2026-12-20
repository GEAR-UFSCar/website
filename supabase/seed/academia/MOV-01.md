---
codigo: MOV-01
titulo: Os kits da GEAR: LAFVIN e OSOYOO por dentro
nivel: Fundamental
area: Robótica Móvel
pontos: 30
ordem: 14
requisito: EMB-01
descricao: Desmontar mentalmente os robôs do inventário (LAFVIN 2WD e 4WD, OSOYOO Mecanum) para entender como um robô móvel funciona de ponta a ponta: energia, motores, ponte H, sensores, firmware e o protocolo de comandos. Inclui a cinemática das rodas mecanum.
criterio: Vídeo do kit (pego por empréstimo no inventário) cumprindo um percurso combinado com a revisão (ex.: quadrado de 1 m e volta) comandado por você via serial ou TCP usando o protocolo JSON, mais um texto curto explicando que comandos mandou e por que o percurso não fechou perfeito.
---
@@ texto 25 | Anatomia de um robô móvel
Todo robô móvel, do LAFVIN ao rover de Marte, tem as mesmas cinco partes:

```
ENERGIA → CÉREBRO → ATUAÇÃO → movimento
              ↑
          SENSORES  ←  mundo
```

## Nos kits da GEAR

| Parte | LAFVIN 2WD / 4WD | OSOYOO Mecanum |
|---|---|---|
| Energia | 2 baterias 18650 (≈ 7,4 V) | bateria de lítio do kit |
| Cérebro | Arduino (Uno) | Arduino Mega2560 |
| Atuação | 2 ou 4 motores DC com redução + driver (ponte H) | 4 motores + 4 rodas mecanum |
| Sensores | ultrassom HC-SR04 num servo, seguidor de linha, tensão da bateria, receptor IR | conforme o kit (linha, ultrassom) |
| Comunicação | serial (USB/Bluetooth/ESP32), controle IR | serial / Bluetooth |

## Motor DC com redução

O motor sozinho gira rápido e com pouca força. A **caixa de redução** (as engrenagens amarelas) troca velocidade por **torque**. Inverter a polaridade inverte o sentido de giro. Velocidade se controla com PWM (EMB-01).

## Três formas de "dirigir"

- **Diferencial (2WD)**: duas rodas independentes + uma roda boba. Gira no próprio eixo. É o `gear_rover` do GEAR Lab.
- **Skid steer (4WD)**: quatro rodas, os dois lados como esteiras. Para curvar, as rodas **arrastam** no chão: gasta mais energia e a odometria erra mais.
- **Mecanum**: rodas com roletes a 45°. Anda **para qualquer lado** sem girar (omnidirecional).

Os dois primeiros recebem o mesmo comando: velocidade linear **v** e angular **w** (você vê isso no GEAR Lab). O mecanum recebe um terceiro: velocidade lateral.

## Antes de pegar um kit

Pegue pelo **Inventário** do site (empréstimo com prazo). Confira as baterias com o multímetro, faça o teste do curto (ELE-01) e devolva carregado e completo.

@@ texto 30 | Ponte H: como o Arduino manda nos motores
Um pino do Arduino entrega ~20 mA; um motor desses puxa centenas de mA (e mais de 1 A travado). Quem faz a ponte é o **driver de motor**, construído em volta de uma **ponte H**.

## A ideia

Quatro chaves em forma de H com o motor no meio:

```
 V+ ──┬────────┬──
     S1        S3
      ├──(M)───┤
     S2        S4
 GND ─┴────────┴──
```

- S1 e S4 fechadas → corrente num sentido → motor gira para frente.
- S3 e S2 fechadas → sentido contrário → motor gira para trás.
- S1 e S2 juntas → **curto direto da bateria** (o driver impede isso; seu código também deveria).

## Na prática: os pinos de controle

A maioria dos drivers tem, para cada motor, dois pinos de **direção** e um de **velocidade (PWM)**:

```cpp
void motorEsquerdo(int vel) {            // -255 a 255
  digitalWrite(IN1, vel >= 0);
  digitalWrite(IN2, vel < 0);
  analogWrite(PWM_A, abs(vel));
}
```

Alguns drivers (e kits) usam variações: um pino de direção só, ou um pino "STBY" que precisa estar em HIGH para o driver funcionar. **Leia o esquema do seu kit** (vem no material do fabricante) antes de escrever código.

## Por que o robô não anda reto?

Mesmo com o mesmo PWM, dois motores nunca giram igual: tolerância de fabricação, atrito, bateria. Em malha aberta o robô **sempre** puxa para um lado. Soluções, em ordem de sofisticação:

1. Compensar no código (um fator de correção por motor).
2. Medir a rotação com **encoder** e corrigir com **PID** (CTL-01).
3. Usar um giroscópio (IMU) para manter o rumo.

## Zona morta

Abaixo de um certo PWM (tipicamente 40–80 de 255) o motor **não vence o atrito** e não gira, só zumbe. Mapeie isso no seu kit: é a velocidade mínima útil.

@@ texto 35 | O firmware do LAFVIN e o protocolo de comandos
A GEAR mapeou o firmware original do LAFVIN (projeto AI Rover). Ele é um bom exemplo de arquitetura em camadas:

```
SmartRobotCar_Main.ino   → setup/loop mínimos + watchdog de 2 s
RobotController          → estado geral e modo de operação
├── MotorDriverSystem    → motores + sensores (ultrassom, linha, tensão)
├── FunctionModeManager  → modos: Manual, Seguir Linha, Desviar, Seguir Alvo, Standby
└── CommunicationInterface → serial, IR, parser de comandos
```

**Watchdog**: se o programa travar por mais de 2 s, o chip reinicia sozinho. Segurança básica.

## O protocolo: JSON pela serial

Cada comando é um objeto JSON entre `{` e `}`, lido sem bloquear e interpretado com a biblioteca ArduinoJson:

```json
{"N": 102, "H": "001", "D1": 1, "D2": 150}
```

- **N**: número do comando · **H**: identificador (o robô devolve, para você saber a que respondeu) · **D1, D2**: parâmetros.

| N | O que faz | Parâmetros |
|---|---|---|
| 100 | Standby (para tudo) | — |
| 101 | Troca de modo | D1: 1 = seguir linha, 2 = desviar, 3 = seguir alvo |
| 102 | Controle manual (joystick) | D1: direção 1–9, D2: velocidade |
| 5 | Servo para ângulo absoluto | D1: qual servo, D2: ângulo |
| 6 | Servo, giro relativo | D1: qual servo, D2: passo |

## Mandando comandos do PC em Python

```python
import json, time, serial   # pip install pyserial

robo = serial.Serial("/dev/ttyUSB0", 9600, timeout=0.1)   # confira a velocidade do seu firmware
def enviar(n, **d):
    robo.write(json.dumps({"N": n, "H": "gear", **d}).encode())

enviar(102, D1=1, D2=120)   # anda (direção 1 = frente no mapeamento do firmware)
time.sleep(1.0)
enviar(100)                 # para
```

Confira a velocidade da serial e o significado exato de cada direção (1–9) **no código do seu kit**: firmwares de lotes diferentes mudam detalhes.

## Pensando como engenheiro

Esse protocolo é o "contrato" entre o cérebro de alto nível (PC, ROS, YOLO) e o de baixo nível (Arduino). Contrato bom tem: formato fixo, resposta de confirmação, e o robô **para sozinho** se parar de receber comandos (heartbeat/failsafe). Você vai projetar isso na EMB-02.

@@ texto 30 | Mecanum: andar de lado
A roda mecanum tem roletes inclinados a 45°. Cada roda empurra o robô **na diagonal**, e combinando as quatro, as componentes se somam ou se cancelam.

## As três velocidades

- **vx**: para frente
- **vy**: para a esquerda (lateral)
- **w**: giro

## Cinemática inversa (o que cada roda deve fazer)

Com as rodas montadas no padrão "X" visto de cima (o mais comum):

```
roda_frente_esq  = vx − vy − k·w
roda_frente_dir  = vx + vy + k·w
roda_tras_esq    = vx + vy − k·w
roda_tras_dir    = vx − vy + k·w
```

com **k = (largura + comprimento) / 2** do robô (metade da distância entre rodas somada nos dois eixos). Os sinais exatos dependem de como as rodas foram montadas: **teste cada movimento isolado** e ajuste.

## Os movimentos básicos

| Movimento | FE | FD | TE | TD |
|---|---|---|---|---|
| Frente | + | + | + | + |
| Lateral esquerda | − | + | + | − |
| Girar anti-horário | − | + | − | + |
| Diagonal frente-esquerda | 0 | + | + | 0 |

## Normalização

Se a conta der uma roda acima do máximo (ex.: 300 de 255), **divida todas pelo mesmo fator** em vez de cortar só aquela: assim a direção do movimento se mantém.

```python
def normalizar(rodas, maximo=255):
    maior = max(abs(r) for r in rodas)
    return rodas if maior <= maximo else [r * maximo / maior for r in rodas]
```

## Na GEAR

Os OSOYOO Mecanum são a base do "Mecanum Football" (desafio da GEAR) e de projetos como o `OSOYOO-Mecanum-Line-Navigator` no GitHub da organização. Mecanum escorrega mais que roda comum: a odometria erra bastante, e piso liso piora.

@@ quiz 10 | Fixação: kits e locomoção
? Num robô diferencial, como ele gira no próprio eixo?
- Só a roda esquerda gira
* As duas rodas giram em sentidos opostos
- As duas rodas giram no mesmo sentido, uma mais rápida
- Ele não consegue

? O que acontece se o código fechar as duas chaves do mesmo lado da ponte H?
- O motor gira mais rápido
* Curto direto da bateria (pode queimar o driver)
- O motor freia suavemente
- Nada

? O robô puxa para a direita com o mesmo PWM nos dois motores. Melhor solução de longo prazo?
- Trocar as baterias
- Aumentar o PWM
* Medir a rotação com encoders e corrigir com controle em malha fechada
- Andar sempre devagar

? No protocolo do LAFVIN, qual comando faz o robô entrar no modo de desviar de obstáculos?
- {"N":100}
* {"N":101,"D1":2}
- {"N":102,"D1":2}
- {"N":5,"D1":2}

? Para o mecanum andar de lado para a esquerda, as rodas fazem (FE, FD, TE, TD):
- (+, +, +, +)
* (−, +, +, −)
- (−, +, −, +)
- (+, −, −, +)
> As diagonais se cancelam na frente e somam na lateral.

? A cinemática deu uma roda em 300 (máximo 255). O que fazer?
- Cortar só essa roda para 255
* Escalar todas pelo mesmo fator (255/300)
- Ignorar o comando
- Zerar essa roda
