---
codigo: MOV-03
titulo: Cinemática, odometria, TF e URDF
nivel: Principal
area: Robótica Móvel
pontos: 40
ordem: 11
requisito: ROS-01
descricao: Como o robô sabe onde está e como ele descreve o próprio corpo. Modelos de locomoção, odometria por encoder e seus erros, a árvore de frames (TF2) e a descrição do robô em URDF/xacro, usando o gear_rover como exemplo.
criterio: Repositório com (1) a URDF/xacro de um kit da GEAR (LAFVIN 4WD ou OSOYOO) com sensores posicionados, abrindo no RViz com a árvore de TF correta (print do view_frames); (2) um nó de odometria que integra velocidades de roda e publica /odom e a TF odom→base_link, testado no GEAR Lab contra a odometria do simulador (gráfico do erro).
---
@@ texto 30 | Modelos de locomoção
Cinemática é a geometria do movimento: dado o que as rodas fazem, como o robô se move (direta), e o contrário (inversa).

## Diferencial

Estado: (x, y, θ). Com velocidades das rodas ωe, ωd, raio r e distância entre rodas L:

```
v = r · (ωd + ωe) / 2
w = r · (ωd − ωe) / L
```

**Não holonômico**: não anda de lado. Para chegar a um ponto ao lado, precisa manobrar.

## Skid steer (LAFVIN 4WD)

Mesmo modelo do diferencial, mas as rodas **arrastam** para curvar. Na prática, use um **L efetivo** maior que o real (medido experimentalmente: mande girar 10 voltas e compare).

## Mecanum / omni (OSOYOO)

**Holonômico**: vx, vy e w independentes (MOV-01 tem a cinemática inversa). Ótimo para manobras; escorrega mais, odometria pior.

## Ackermann (carro)

Rodas da frente esterçam. Tem raio mínimo de curva. Modelo usado em carro autônomo e em competições como a F1TENTH.

## Atualizando a pose (integração)

A cada passo dt:

```python
x     += v * cos(theta) * dt
y     += v * sin(theta) * dt
theta += w * dt
```

Use o ponto médio do giro (θ + w·dt/2 no seno/cosseno) para menos erro, e normalize θ para [−π, π] com `atan2(sin θ, cos θ)`.

@@ texto 30 | Odometria: encoders e seus erros
## Encoder

Conta pulsos enquanto a roda gira. Com **N pulsos por volta** (já contando a redução):

```
distância_roda = 2π r · (pulsos / N)
```

Encoders de quadratura (dois sinais defasados) dizem também o **sentido**. No Arduino, leia com **interrupções** (`attachInterrupt`), senão perde pulso em alta velocidade.

## Erros sistemáticos (sempre puxam para o mesmo lado)

- Raio real diferente do nominal (pneu gasto, peso).
- L efetivo diferente do medido.
- Rodas de diâmetros ligeiramente diferentes.

Corrigem-se com **calibração**. Método clássico: o UMBmark (andar quadrados nos dois sentidos e medir o erro de fechamento).

## Erros não sistemáticos (aleatórios)

Escorregões, piso irregular, impacto. Não dá para calibrar: só **fundir com outro sensor**.

## Por que a odometria sempre "deriva"

O erro de ângulo é o pior: 1° de erro no rumo vira 17 cm de erro lateral depois de 10 m. Por isso:

- **IMU** (giroscópio) corrige o ângulo no curto prazo.
- **Lidar/câmera** com mapa (SLAM, MOV-04) corrige no longo prazo.
- O pacote `robot_localization` faz essa fusão com um **filtro de Kalman estendido (EKF)**.

## No ROS

- `/odom` (`nav_msgs/Odometry`): pose + velocidade + **covariância** (o quanto confiar).
- TF `odom → base_link`.

O frame `odom` é **contínuo** (não pula) mas deriva. O frame `map` (MOV-04) não deriva, mas pode pular quando a localização corrige.

@@ texto 35 | TF2: a árvore de frames
Todo sensor mede no **próprio** referencial: o lidar vê um obstáculo "1 m à frente **do lidar**". Para usar isso, você precisa saber onde o lidar está no robô, e onde o robô está no mundo. É isso que o **TF2** resolve.

## Os frames padrão (REP-105)

```
map → odom → base_footprint → base_link → camera_link → camera_optical_link
                                        → laser_link
                                        → roda_esq_link ...
```

- `map`: mundo fixo (vem da localização).
- `odom`: mundo contínuo (vem da odometria).
- `base_link`: o corpo do robô. Convenção: **x para frente, y para esquerda, z para cima**.
- Câmeras têm um frame "óptico" com **z para frente** (convenção de visão). Esquecer isso deixa a imagem girada no RViz.

## Estáticas × dinâmicas

- **Estáticas** (`/tf_static`): sensor parafusado no chassi. Publicadas pelo `robot_state_publisher` a partir da URDF.
- **Dinâmicas** (`/tf`): odometria, juntas que se mexem.

## Usando o TF no código

```python
from tf2_ros import Buffer, TransformListener
from tf2_geometry_msgs import do_transform_point

self.buffer = Buffer()
self.listener = TransformListener(self.buffer, self)
t = self.buffer.lookup_transform("base_link", "camera_link", rclpy.time.Time())
```

## Depurando

```bash
ros2 run tf2_tools view_frames          # gera PDF com a árvore
ros2 run tf2_ros tf2_echo odom base_link
```

Erros típicos: "frame does not exist" (ninguém publica), "extrapolation into the future" (relógios desencontrados; esqueceu `use_sim_time`?), dois nós publicando a mesma transformação (a árvore "pisca").

## Regra

Cada transformação tem **um único dono**. Uma árvore, sem ciclos.

@@ texto 35 | URDF e xacro: o robô descrito em texto
A **URDF** descreve o robô em XML: **links** (peças) e **joints** (como se ligam).

```xml
<link name="base_link">
  <visual>    <geometry><box size="0.20 0.13 0.05"/></geometry> </visual>
  <collision> <geometry><box size="0.20 0.13 0.05"/></geometry> </collision>
  <inertial>  <mass value="0.8"/> <inertia ixx="..." .../> </inertial>
</link>

<joint name="roda_esq_joint" type="continuous">
  <parent link="base_link"/> <child link="roda_esq_link"/>
  <origin xyz="0.04 0.0775 -0.005" rpy="0 0 0"/>
  <axis xyz="0 1 0"/>
</joint>
```

- **visual**: o que aparece. Pode ser malha (STL/DAE) exportada do CAD (CAD-01).
- **collision**: forma simples para física (caixas e cilindros são muito mais leves que malha).
- **inertial**: massa e inércia. Inércia errada = robô que voa ou treme no Gazebo.
- Joints: `fixed`, `continuous` (roda), `revolute` (com limites, braço), `prismatic` (linear).

## xacro: URDF sem repetição

```xml
<xacro:property name="raio_roda" value="0.0325"/>
<xacro:macro name="roda" params="nome y">
  ...
</xacro:macro>
<xacro:roda nome="esq" y="${separacao/2}"/>
<xacro:roda nome="dir" y="${-separacao/2}"/>
```

Variáveis, contas e macros. O `gear_rover.urdf.xacro` do GEAR Lab é um exemplo completo, com sensores e plugins do Gazebo comentados em português: use como modelo.

## Visualizar

```bash
xacro meu_robo.urdf.xacro > /tmp/r.urdf && check_urdf /tmp/r.urdf
ros2 launch urdf_tutorial display.launch.py model:=$PWD/meu_robo.urdf.xacro
```

O segundo abre RViz com sliders para mexer as juntas: ótimo para achar eixo invertido.

## Do RViz ao Gazebo

Para simular, acrescente nas tags `<gazebo>` os sensores e os plugins (DiffDrive, JointStatePublisher), e faça a ponte com `ros_gz_bridge`. Exatamente o que o `gear_sim` faz.

@@ quiz 10 | Fixação: cinemática e TF
? Rodas: ωe = 2 rad/s, ωd = 4 rad/s, r = 0,05 m, L = 0,2 m. Quanto vale w?
- 0,15 rad/s
* 0,5 rad/s
- 1,0 rad/s
- 2,0 rad/s
> w = r(ωd − ωe)/L = 0,05·2/0,2 = 0,5.

? Qual erro de odometria cresce mais rápido em distância percorrida?
* Erro no ângulo (rumo)
- Erro na velocidade
- Erro no tempo
- Todos iguais

? Qual a convenção de eixos do base_link?
- x para cima, y para frente
* x para frente, y para a esquerda, z para cima
- x para a direita, y para frente
- Depende do robô

? Diferença entre os frames odom e map?
- São iguais
* odom é contínuo mas deriva; map não deriva, mas pode pular quando a localização corrige
- map é só para drones
- odom é sempre mais preciso

? O robô "voa" ou treme ao nascer no Gazebo. Primeiro suspeito na URDF?
- A cor do material
* Massa/inércia irreais ou colisões se sobrepondo
- O nome dos links
- O tamanho da malha visual
