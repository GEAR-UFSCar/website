---
codigo: DRN-02
titulo: Drones autônomos para competição
nivel: Avançada
area: Drones
pontos: 80
ordem: 15
requisito: DRN-01
descricao: Da missão por waypoints para autonomia de verdade, mirando a categoria de drones da CBR (RoboCup Brasil Flying Robots). Controle offboard com ROS 2, voo sem GPS, visão a bordo (marcadores, alvos), pouso de precisão, máquina de estados da missão e como uma equipe se prepara para competir. Recomendado ter feito VIS-02.
criterio: Em simulação (PX4 + Gazebo + ROS 2), uma missão autônoma no estilo da CBR: decolar sem GPS (posição vinda de visão ou do simulador como "captura de movimento"), localizar marcadores ArUco com a câmera do drone, executar a tarefa associada a cada marcador e pousar com precisão sobre a base, com vídeo, logs analisados e a máquina de estados documentada.
---
@@ texto 30 | O que muda numa competição de drones
## A categoria

A **RoboCup Brasil Flying Robots**, na CBR, é a meta da GEAR para 2027. As provas mudam a cada ano, mas giram em torno de: voar **autonomamente em ambiente fechado**, **identificar alvos/marcadores** com visão, executar tarefas (entregar, inspecionar, pousar em locais específicos) e fazer isso **rápido e com segurança**.

**Leia o regulamento oficial do ano** assim que sair (site da CBR): ele define tamanho e peso máximos, sensores permitidos, pontuação e regras de segurança. Todo projeto começa por ele.

## Por que é difícil

- **Sem GPS** em ambiente fechado: a estimação de posição (DRN-01) vira o problema principal.
- **Visão a bordo** com pouco processamento e muita vibração.
- **Pouco tempo de voo** por bateria: cada teste conta.
- **Erros custam caro**: um bug derruba o drone e pode quebrar o frame.

## Estratégia de equipe

1. Tudo funciona **primeiro em simulação**, com o mesmo código que vai voar.
2. Voo real progressivo: hover manual → hover com posição → missão curta → missão completa.
3. Peças sobressalentes (hélices, braços, uma bateria a mais) e checklist de pré-voo impressa.
4. Cada voo gera log analisado. A pergunta de toda reunião: "o que os logs mostraram?".

## Arquitetura de software

```
câmera → nó de visão (ArUco, detector)  ┐
estimador / fusão (EKF2 do PX4)         ├→ máquina de estados da missão → setpoints offboard → PX4
                                         ┘
```

@@ texto 40 | Controle offboard com ROS 2
No modo **Offboard**, o computador de bordo manda setpoints contínuos (posição, velocidade ou atitude) e o PX4 executa os controles de baixo nível.

## A ponte PX4 ↔ ROS 2

O PX4 (versões 1.14+) fala ROS 2 nativamente via **uXRCE-DDS**: rode o `MicroXRCEAgent` e os tópicos aparecem como `/fmu/in/...` (comandos) e `/fmu/out/...` (estado). As mensagens são do pacote `px4_msgs`.

## O ritual do offboard

1. Começar a publicar `OffboardControlMode` (dizendo que tipo de setpoint vai mandar) e `TrajectorySetpoint` **antes** de trocar de modo, a ≥ 2 Hz (na prática 10–50 Hz).
2. Mandar o comando de trocar para Offboard e armar (`VehicleCommand`).
3. **Nunca parar de publicar**: se os setpoints pararem, o PX4 sai do Offboard (failsafe).

```python
def tick(self):                                # timer a 20 Hz
    self.pub_modo.publish(OffboardControlMode(position=True, timestamp=self.agora_us()))
    sp = TrajectorySetpoint(timestamp=self.agora_us())
    sp.position = [self.alvo_n, self.alvo_e, -self.altura]   # NED: z para BAIXO
    sp.yaw = self.alvo_yaw
    self.pub_sp.publish(sp)
```

O exemplo oficial "Offboard control using ROS 2" na documentação do PX4 (docs.px4.io) é o ponto de partida.

## ⚠️ Frames: NED × ENU

O PX4 usa **NED** (x Norte, y Leste, z **para baixo**); o ROS usa **ENU** (x Leste, y Norte, z para cima) e FLU no corpo do veículo. Altura de 2 m é z = −2 no PX4. Confundir isso é o bug nº 1 (o drone "decola" para o chão ou vai na direção errada). Converta em um único lugar.

## Voo indoor no simulador

Para simular "sem GPS", desligue o GPS nos parâmetros do EKF2 e alimente a posição por **visão externa** (`/fmu/in/vehicle_visual_odometry`), por exemplo usando a pose do próprio simulador como se fosse um sistema de captura de movimento. No drone real, essa fonte é câmera de fluxo óptico + sensor de distância, VIO (odometria visual-inercial) ou captura de movimento da arena, se o regulamento permitir.

@@ texto 35 | Visão a bordo: achar alvos e pousar com precisão
## Marcadores ArUco (VIS-01)

Detectar o marcador dá a pose dele **em relação à câmera**. Para usar no voo:

```
pose do marcador no mundo = T_mundo_drone · T_drone_camera · T_camera_marcador
```

T_drone_camera vem da montagem (meça bem ou calibre); T_mundo_drone vem do estimador.

## Câmera voltada para baixo

Para pousar e para achar alvos no chão, é a mais útil. Com o marcador no centro da imagem e a altura conhecida, o deslocamento em pixels vira deslocamento em metros (modelo pinhole + calibração).

## Pouso de precisão (o padrão)

1. Navegar até a região aproximada da base.
2. Buscar o marcador (padrão de busca em espiral ou varredura).
3. Alinhar no plano com controle **P/PI sobre o erro do marcador**, a uma altura fixa.
4. Descer devagar **mantendo o alinhamento**; se perder o marcador, subir e procurar de novo.
5. Abaixo de ~30 cm o marcador sai do campo de visão: use um marcador menor dentro do grande (marcadores aninhados) ou desça o finalzinho em velocidade constante.

O PX4 também tem um modo de pouso de precisão com alvo (landing target), que pode ser alimentado pela sua visão.

## Detecção de objetos

Para alvos que não são marcadores (objetos, pessoas, formas), use um detector leve (YOLO nano exportado para TensorRT num Jetson, VIS-02). Treine com imagens **tiradas do próprio drone**, na altura e no ângulo do voo, com borrão de movimento.

## Vibração e luz

- Isole a câmera da vibração (borracha) ou o rolling shutter deforma a imagem.
- Tempo de exposição curto (imagem mais escura, porém nítida) é melhor que imagem clara e borrada.
- Ambientes de competição têm luz forte e reflexo: teste sob luz parecida.

@@ texto 35 | Máquina de estados da missão e preparação
## A missão como FSM (ou BT)

```
SOLO → ARMAR → DECOLAR → BUSCAR_ALVO → EXECUTAR_TAREFA → próximo alvo?
                               │                              │ não
                               └── timeout ──┐                ▼
                                             └──────→ VOLTAR_BASE → POUSO_PRECISO → SOLO
Em QUALQUER estado: bateria crítica, perda de estimação ou comando do piloto → POUSO DE EMERGÊNCIA
```

- Cada estado com **timeout** (nada pode ficar preso para sempre).
- Transições globais de segurança (IA-02: uma Behavior Tree organiza isso bem).
- **Log** de cada transição com timestamp: é o primeiro arquivo que você abre depois de um voo ruim.

## Testes em camadas

1. **Unitários** da lógica (pytest, sem simulador), como no GEAR Lab.
2. **SITL** completo, com falhas injetadas (perder o marcador, bateria baixa, ruído na posição).
3. **Voo real** de partes isoladas, depois a missão inteira.

## Checklist de competição

- Regulamento lido por todos; dúvidas enviadas à organização com antecedência.
- Baterias carregadas e etiquetadas (ciclos, data).
- Kit de reparo: hélices, braços, parafusos, cinta, solda, multímetro.
- Parâmetros do PX4 salvos e versionados (git!).
- Plano de voo e papéis definidos: piloto de segurança, operador, pessoa dos logs.
- Ensaio cronometrado da montagem: quanto tempo do "chegamos" ao "pronto para voar".

## O que diferencia equipes

Raramente é o algoritmo mais sofisticado. É **confiabilidade**: o drone que faz 80% da prova em todas as tentativas vence o que faz 100% uma vez em cinco. Teste, registre, simplifique.

@@ quiz 10 | Fixação: drones autônomos
? No PX4 (NED), qual setpoint faz o drone ficar a 2 m de altura?
- z = +2
* z = −2
- z = 0
- Depende do ROS_DOMAIN_ID

? O que acontece se o seu nó parar de publicar setpoints no modo Offboard?
- O drone mantém o último setpoint para sempre
* O PX4 detecta a perda e sai do Offboard (failsafe)
- O drone desarma no ar
- Nada

? Durante o pouso de precisão, o marcador saiu da imagem perto do chão. Boa solução de projeto?
* Marcadores aninhados (um menor dentro do maior) ou descer o trecho final em velocidade constante
- Aumentar a velocidade de descida
- Desligar a câmera
- Voltar para a decolagem

? O que mais diferencia equipes em competição, segundo a experiência prática?
- O algoritmo mais sofisticado
* Confiabilidade: cumprir a prova de forma consistente em todas as tentativas
- O drone maior
- A câmera de maior resolução

? Por que todo estado da missão deve ter timeout?
- Para economizar bateria
* Para a missão nunca ficar presa num estado (ex.: buscando um alvo que não vai aparecer)
- O PX4 exige
- Para gerar logs
