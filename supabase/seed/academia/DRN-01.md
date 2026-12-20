---
codigo: DRN-01
titulo: Drones: fundamentos e simulação
nivel: Principal
area: Drones
pontos: 50
ordem: 21
requisito: CTL-01
descricao: A porta de entrada para a categoria de drones da CBR (RoboCup Brasil Flying Robots), que a GEAR mira para 2027. Física do multirrotor, arquitetura de um drone (controladora, ESC, sensores, estimador), PX4 e ArduPilot, simulação SITL com Gazebo e segurança e regulamentação para voar.
criterio: Vídeo e repositório com uma missão autônoma em simulação SITL (PX4 ou ArduPilot + Gazebo): decolar, percorrer pelo menos 4 waypoints e pousar, comandada por script (MAVSDK ou pymavlink), com o log de voo analisado (gráfico de altitude e atitude desejada × real).
---
@@ texto 30 | Como um multirrotor voa
Um quadricóptero tem 4 hélices: duas giram no sentido horário e duas no anti-horário, para os torques se cancelarem.

## Os quatro movimentos

Só mudando a rotação de cada motor:

| Movimento | Como |
|---|---|
| **Empuxo** (subir/descer) | todos mais rápido / mais devagar |
| **Rolagem (roll)** | um lado mais rápido que o outro → inclina → anda de lado |
| **Arfagem (pitch)** | frente × trás → inclina → anda para frente/trás |
| **Guinada (yaw)** | pares horários × anti-horários → gira em volta do eixo vertical |

O drone **anda inclinando**: parte do empuxo vira força horizontal. Por isso controlar posição é, no fundo, controlar ângulo.

## Instável por natureza

Sem controle ativo centenas de vezes por segundo, um multirrotor cai. Quem segura é a **controladora de voo** rodando PIDs em **cascata** (CTL-01):

```
posição → velocidade → ângulo → taxa angular → mistura dos motores
 (lento)                                          (rápido, ~1 kHz)
```

## Relação empuxo/peso

Para voar bem, o empuxo máximo deve ser **pelo menos 2×** o peso. Com menos, o drone mal reage a rajadas e à bateria caindo.

## Bateria e tempo de voo

Multirrotores gastam muita energia só para **ficar parados**. Voos de 5 a 20 minutos são típicos. Planeje missões e testes considerando isso.

@@ texto 30 | Arquitetura de um drone
## As peças

- **Frame**: o quadro (tamanho pela distância diagonal entre motores, ex.: 250 mm).
- **Motores brushless** (BLDC) + **ESCs** (controladores eletrônicos de velocidade).
- **Hélices**: diâmetro e passo (5x4,5 = 5" de diâmetro, 4,5" de passo).
- **Bateria LiPo** (3S–6S) e módulo de energia (mede tensão e corrente).
- **Controladora de voo** (FC): processador + IMU (giroscópio, acelerômetro), barômetro, às vezes magnetômetro.
- **GPS** (ao ar livre) ou, em ambientes fechados (o caso da CBR), **fluxo óptico + sensor de distância** ou visão/captura de movimento.
- **Rádio** (controle manual, obrigatório para segurança) e **telemetria**.
- **Computador de bordo** (companion: Raspberry, Jetson) para visão e autonomia, conversando com a FC.

## Estimador de estado

Nenhum sensor sozinho dá a pose: o giroscópio deriva, o acelerômetro é ruidoso, o barômetro varia com o vento, o GPS é lento e impreciso. Um **EKF** (filtro de Kalman estendido) funde todos. No PX4 ele se chama **EKF2**. Voar dentro de prédio sem GPS é, antes de tudo, um problema de **estimação**.

## Firmware de voo

| | PX4 | ArduPilot |
|---|---|---|
| Licença | BSD | GPL |
| Integração ROS 2 | nativa (uXRCE-DDS) | via MAVROS/DDS |
| Comunidade | forte em pesquisa e indústria | enorme, muitos veículos |

Os dois falam **MAVLink**, o protocolo de mensagens entre FC, estação de solo (QGroundControl, Mission Planner) e computador de bordo.

@@ texto 35 | Simulação SITL: voar sem quebrar nada
**SITL** (Software In The Loop): o firmware de voo **real** roda no seu computador, e um simulador (Gazebo) faz o papel do drone e do mundo. O código que você testa aqui é o mesmo que vai para o drone.

## PX4 + Gazebo

```bash
git clone https://github.com/PX4/PX4-Autopilot.git --recursive
cd PX4-Autopilot && bash ./Tools/setup/ubuntu.sh
make px4_sitl gz_x500                 # sobe o PX4 + Gazebo com o quadricóptero x500
```

Abra o **QGroundControl**: ele conecta sozinho no simulador. Dá para decolar, mandar missões e ver todos os parâmetros. Precisa de um computador razoável (ou um Codespace 4-core com paciência).

## Comandando por código: MAVSDK

```python
import asyncio
from mavsdk import System

async def main():
    drone = System()
    await drone.connect(system_address="udp://:14540")
    await drone.action.arm()
    await drone.action.set_takeoff_altitude(3.0)
    await drone.action.takeoff()
    await asyncio.sleep(8)
    await drone.action.goto_location(lat, lon, alt_amsl, 0)   # ou missões com waypoints
    await drone.action.land()

asyncio.run(main())
```

Alternativas: **pymavlink** (mais baixo nível) e, com ROS 2, a ponte **uXRCE-DDS** do PX4 (tópicos `/fmu/...`).

## Modos de voo

- **Manual/Stabilized**: piloto controla os ângulos.
- **Position/Hold**: segura a posição sozinho.
- **Mission**: segue waypoints.
- **Offboard**: um computador externo manda setpoints contínuos (é como se faz autonomia de verdade, DRN-02). Exige setpoints chegando sem parar, senão a FC aciona o failsafe.

## Logs

Todo voo gera um log (`.ulg` no PX4). Analise em **logs.px4.io** (Flight Review) ou PlotJuggler: atitude desejada × real, vibração, bateria. Problema de drone se resolve lendo log, não chutando PID.

@@ texto 25 | Segurança e regulamentação
Drone de 1 kg com hélices a 20 000 rpm corta dedo. Não é exagero.

## No laboratório

- **Hélices fora** para qualquer teste de bancada (calibração, configuração, firmware).
- Teste de motor com o drone **preso** ou em local isolado.
- Sempre com **rádio na mão** e um botão de desarme (kill switch) configurado.
- Óculos de proteção; ninguém na frente do drone ao armar.
- Rede de proteção para voo em ambiente fechado.
- Baterias LiPo: as regras da ELE-01 valem em dobro (descarga alta, quedas danificam a célula).

## Failsafes a configurar antes do primeiro voo

- Perda do rádio → pousar ou voltar.
- Bateria baixa → pousar.
- Perda do offboard → hold/pousar.
- Geofence (cerca virtual) de altura e distância.

## Regulamentação no Brasil

Voar ao ar livre envolve regras da **ANAC** (cadastro do drone conforme o peso e o uso), do **DECEA** (autorização de espaço aéreo, sistema SARPAS) e da **ANATEL** (homologação do rádio). As regras mudam: **consulte os sites oficiais** antes de qualquer voo externo e combine com a diretoria. Em competições, siga também o regulamento do evento.

## Na GEAR

Voos reais só com a presença de alguém da trilha de Competição que já tenha voado e com a checklist preenchida. Antes disso, **voe muito no simulador**.

@@ quiz 10 | Fixação: drones
? Como um quadricóptero anda para frente?
- Acelerando todos os motores
* Inclinando para frente (motores de trás mais rápidos), de modo que parte do empuxo vira força horizontal
- Girando em torno do eixo vertical
- Com uma hélice extra traseira

? Por que voar dentro de prédio sem GPS é difícil?
* A estimação de posição perde a principal referência absoluta; é preciso fluxo óptico, visão ou captura de movimento
- O drone não tem bateria suficiente
- O PX4 não funciona em ambiente fechado
- Os motores esquentam

? O que é SITL?
- Um tipo de hélice
* O firmware de voo real rodando no computador com um simulador fazendo o papel do drone
- Um protocolo de rádio
- Um modo de voo manual

? No modo Offboard, o que acontece se o computador parar de mandar setpoints?
- O drone continua o último comando para sempre
* A controladora detecta a falta e aciona o failsafe (hold/pouso)
- O drone sobe até acabar a bateria
- Nada

? Antes de configurar o drone na bancada, a primeira regra é:
- Carregar a bateria
* Tirar as hélices
- Ligar o GPS
- Calibrar a câmera
