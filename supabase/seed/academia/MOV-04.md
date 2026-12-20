---
codigo: MOV-04
titulo: SLAM e navegação autônoma com Nav2
nivel: Principal
area: Robótica Móvel
pontos: 60
ordem: 20
requisito: ROS-02
descricao: Fazer o robô mapear um ambiente desconhecido e depois ir sozinho de um ponto a outro desviando de obstáculos. Lidar, mapas de ocupação, SLAM com slam_toolbox, localização com AMCL e a pilha Nav2 (costmaps, planejadores, controladores, behavior trees). Recomendado ter feito MOV-03.
criterio: Repositório e vídeo no GEAR Lab (com lidar 360° adicionado ao gear_rover) mostrando: o mapa do labirinto gerado com slam_toolbox, o robô localizado nesse mapa com AMCL, e navegação autônoma por pelo menos 3 objetivos em sequência (waypoints) via Nav2, com os parâmetros que você ajustou e por quê.
---
@@ texto 30 | Lidar e mapas de ocupação
## Lidar

Gira um laser e mede a distância em centenas de direções por volta: `sensor_msgs/LaserScan` em `/scan` (ângulo inicial, incremento e a lista de distâncias). Lidars 2D baratos (RPLIDAR, LD19) custam algumas centenas de reais e mudaram a robótica de pesquisa e competição.

Para usar no GEAR Lab, adicione ao xacro do `gear_rover` o lidar 360° que a aula 06 do lab mostra e faça a ponte do tópico `/scan` no `ponte.yaml`.

## Mapa de ocupação (occupancy grid)

O mundo vira uma grade (ex.: células de 5 cm). Cada célula guarda a probabilidade de estar ocupada:

- **Livre** (o laser passou por ela), **ocupada** (o laser bateu nela), **desconhecida** (ninguém viu).
- No ROS: `nav_msgs/OccupancyGrid` em `/map`, salvo em disco como imagem PGM + YAML.

## Por que probabilidade

Uma leitura isolada pode ser ruído. Somando muitas leituras (em log-odds), células vistas ocupadas várias vezes ficam "certamente ocupadas", e um ruído passageiro some.

## O problema da galinha e do ovo

Para montar o mapa, preciso saber onde estou. Para saber onde estou, preciso do mapa. Resolver os dois **ao mesmo tempo** é o **SLAM** (Simultaneous Localization And Mapping).

@@ texto 35 | SLAM com slam_toolbox
## A ideia

1. A odometria dá um palpite de quanto o robô andou.
2. O **scan matching** alinha o scan novo com os anteriores e corrige o palpite.
3. Cada scan bom vira um **nó** num grafo de poses, ligado aos vizinhos.
4. Ao voltar a um lugar já visto, o sistema detecta o **fechamento de laço** (loop closure) e otimiza o grafo inteiro: o erro acumulado se distribui e o mapa "fecha".

## Rodando

```bash
gear sim mundo:=labirinto                  # com o lidar adicionado
ros2 launch slam_toolbox online_async_launch.py use_sim_time:=true
ros2 run rviz2 rviz2                       # adicione Map (/map), LaserScan e TF
gear teleop                                # passeie pelo labirinto inteiro
ros2 run nav2_map_server map_saver_cli -f ~/mapa_labirinto
```

## Dicas para um mapa bom

- Ande **devagar** e gire devagar (scan matching sofre com giros rápidos).
- **Feche laços**: volte por onde começou.
- Ambientes muito simétricos (corredor longo e liso) confundem o scan matching. Lembre-se disso em competição.
- Confira o TF: `map → odom → base_link → laser_link` precisa estar completo (MOV-03).

## Modos do slam_toolbox

- **Mapeamento** (online): constrói o mapa.
- **Localização**: usa um mapa salvo e só localiza (alternativa ao AMCL).
- **Lifelong**: continua atualizando um mapa existente quando o ambiente muda.

## Além do 2D

SLAM visual (ORB-SLAM3) e 3D com lidar 3D/câmera de profundidade (RTAB-Map) seguem a mesma lógica, com sensores mais ricos.

@@ texto 30 | Localização com AMCL
Com o mapa pronto, nas próximas vezes o robô só precisa **se localizar** nele.

## Filtro de partículas

O AMCL espalha centenas de "palpites" (partículas) de onde o robô pode estar:

1. O robô anda → todas as partículas andam junto (com um pouco de ruído).
2. Chega um scan → cada partícula recebe um **peso**: quão bem o scan "encaixa" no mapa se o robô estivesse ali.
3. **Reamostragem**: partículas com peso alto se multiplicam; as ruins somem.

Depois de alguns movimentos, a nuvem converge para a posição real.

## Na prática

```bash
ros2 launch nav2_bringup localization_launch.py map:=$HOME/mapa_labirinto.yaml use_sim_time:=true
```

No RViz, use **2D Pose Estimate** para dar o palpite inicial (seta na posição e direção aproximadas). Ande um pouco: a nuvem de partículas (`/particle_cloud`) deve encolher.

## O que o AMCL publica

A TF **map → odom**: a correção que, somada à odometria, dá a posição certa no mapa. Por isso a odometria pode derivar e o robô continua localizado.

## Problemas típicos

- Nuvem não converge: palpite inicial muito errado, ou o ambiente mudou muito em relação ao mapa.
- "Robô sequestrado" (levantado e colocado em outro lugar): o AMCL tem mecanismos de recuperação (partículas aleatórias), mas pode demorar.
- Parâmetros do modelo de odometria (alpha1–alpha5) dizem quanto confiar na odometria: skid steer e mecanum precisam de valores maiores.

@@ texto 40 | Nav2: ir sozinho do ponto A ao B
O **Nav2** é a pilha de navegação do ROS 2, usada em produtos reais. Suas peças:

## Costmaps

Mapas de custo em camadas sobre o mapa de ocupação:

- **Static layer**: o mapa salvo.
- **Obstacle layer**: obstáculos que o lidar vê agora (pessoa, caixa nova).
- **Inflation layer**: "infla" os obstáculos pelo raio do robô + margem, criando um gradiente de custo para o robô não passar raspando.

Há dois: o **global** (o mapa todo, para planejar a rota) e o **local** (janela em volta do robô, para desviar no caminho).

## Planejador global (planner)

Acha um caminho no costmap global: **NavFn** (Dijkstra/A*), **Smac** (considera a cinemática; bom para carros), **Theta***.

## Controlador local (controller)

Segue o caminho gerando `/cmd_vel` e desviando do que aparece: **DWB**, **Regulated Pure Pursuit** (simples e robusto, ótimo para começar), **MPPI** (MPC por amostragem, o mais moderno, CTL-02).

## Behavior tree

Quem orquestra tudo é uma **árvore de comportamento** (IA-02): calcular caminho → seguir → se travar, comportamentos de recuperação (girar, recuar, limpar o costmap) → tentar de novo.

## Rodando

```bash
ros2 launch nav2_bringup bringup_launch.py map:=$HOME/mapa_labirinto.yaml use_sim_time:=true
```

No RViz, **Nav2 Goal** manda um objetivo. Por código, a API simples:

```python
from nav2_simple_commander.robot_navigator import BasicNavigator
nav = BasicNavigator()
nav.waitUntilNav2Active()
nav.followWaypoints([pose1, pose2, pose3])     # PoseStamped no frame "map"
while not nav.isTaskComplete():
    fb = nav.getFeedback()
```

## Parâmetros que você VAI mexer

- `robot_radius` (ou o footprint): o tamanho do robô.
- `inflation_radius` e `cost_scaling_factor`: quão longe passar dos obstáculos.
- Velocidades e acelerações máximas (do seu robô real!).
- Tolerâncias de chegada (xy e yaw).

Robô do tamanho do `gear_rover` passa em corredores estreitos só com inflação bem ajustada. Documente o antes e o depois: é a comprovação.

## Para ir além

docs.nav2.org tem tutoriais excelentes, incluindo o "First-Time Robot Setup Guide".

@@ quiz 10 | Fixação: SLAM e Nav2
? O que o fechamento de laço (loop closure) faz no SLAM?
- Encerra o mapeamento
* Reconhece um lugar já visitado e redistribui o erro acumulado, corrigindo o mapa
- Fecha as portas do mapa
- Aumenta a resolução

? O AMCL publica qual transformação?
- odom → base_link
* map → odom
- base_link → laser
- map → base_link direto

? O robô passa raspando nas paredes e às vezes bate. O que ajustar primeiro?
* Footprint/raio do robô e a camada de inflação do costmap
- A resolução da câmera
- O learning rate
- O ROS_DOMAIN_ID

? Qual a diferença entre o costmap global e o local?
- O global é 3D
* O global cobre o mapa todo para planejar a rota; o local é uma janela em volta do robô para desviar no caminho
- São a mesma coisa
- O local é só para drones

? Por que andar e girar devagar durante o SLAM?
- Para economizar bateria
* O scan matching erra mais com movimentos rápidos, principalmente giros
- O lidar desliga em alta velocidade
- O Nav2 exige
