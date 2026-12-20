---
codigo: ROS-02
titulo: ROS 2 intermediário: pacotes, launch, serviços e ações
nivel: Principal
area: ROS 2
pontos: 50
ordem: 10
requisito: ROS-01
descricao: Do "rodo um nó" para "monto um sistema". Pacotes Python e C++, launch files, parâmetros em YAML, serviços, ações, QoS, tempo simulado, rosbag e as ferramentas de depuração que você vai usar em todo projeto real.
criterio: Repositório com um pacote ROS 2 seu contendo: um launch que sobe pelo menos 3 nós com parâmetros vindos de YAML, um serviço e uma ação próprios (interfaces em pacote de interfaces), um nó em C++, e um rosbag curto gravado com o sistema rodando. README com rqt_graph e como reproduzir.
---
@@ texto 30 | Workspaces, pacotes e colcon
## Workspace

```
meu_ws/
  src/          ← seus pacotes (cada um com package.xml)
  build/ install/ log/   ← gerados pelo colcon (fora do git)
```

```bash
cd meu_ws && colcon build --symlink-install
source install/setup.bash
```

`--symlink-install` faz o Python e os launch files serem lidos direto de `src/`: edita e roda, sem recompilar (C++ sempre recompila).

## Criando pacotes

```bash
ros2 pkg create --build-type ament_python meu_pkg --dependencies rclpy std_msgs
ros2 pkg create --build-type ament_cmake meu_pkg_cpp --dependencies rclcpp std_msgs
```

- **package.xml**: nome, versão, dependências (`<depend>`, `<exec_depend>`). O `rosdep` lê isso para instalar o que falta: `rosdep install --from-paths src -y --ignore-src`.
- **setup.py** (Python): `entry_points` dizem quais executáveis existem; `data_files` instalam launch, config, URDF.
- **CMakeLists.txt** (C++): `add_executable`, `ament_target_dependencies`, `install(...)`.

## Overlay e underlay

O `/opt/ros/jazzy` é o **underlay**; seu workspace é um **overlay** por cima. Pacote com o mesmo nome no overlay ganha. Útil para consertar um pacote oficial sem esperar o release.

## Truques do colcon

```bash
colcon build --packages-select meu_pkg     # só um
colcon build --packages-up-to meu_pkg      # ele e as dependências
colcon test && colcon test-result --verbose
```

## Erro clássico

"Package not found" logo depois de criar um pacote: faltou `colcon build` **e** `source install/setup.bash` neste terminal.

@@ texto 35 | Launch files e parâmetros em YAML
Subir 6 nós em 6 terminais não escala. O **launch** sobe o sistema inteiro com um comando.

```python
# launch/sistema.launch.py
from launch import LaunchDescription
from launch.actions import DeclareLaunchArgument
from launch.substitutions import LaunchConfiguration
from launch_ros.actions import Node
from ament_index_python.packages import get_package_share_directory
import os

def generate_launch_description():
    cfg = os.path.join(get_package_share_directory("meu_pkg"), "config", "params.yaml")
    return LaunchDescription([
        DeclareLaunchArgument("sim", default_value="true"),
        Node(package="meu_pkg", executable="desvio", parameters=[cfg, {"use_sim_time": LaunchConfiguration("sim")}]),
        Node(package="meu_pkg", executable="visao", remappings=[("imagem", "/camera/image_raw")]),
    ])
```

```yaml
# config/params.yaml
desvio:                 # nome do nó
  ros__parameters:
    limiar_perto: 0.30
    limiar_livre: 0.50
```

```bash
ros2 launch meu_pkg sistema.launch.py sim:=false
```

## O que dá para fazer no launch

- **Remapping**: o nó espera `imagem`, você liga em `/camera/image_raw` sem tocar no código.
- **Namespaces**: dois robôs iguais (`/robo1/cmd_vel`, `/robo2/cmd_vel`).
- **Incluir outros launch** (`IncludeLaunchDescription`), condições (`IfCondition`), eventos.
- O launch do `gear_sim` no GEAR Lab usa quase tudo isso: leia `src/gear_sim/launch/sim.launch.py`.

## Parâmetros dentro do nó

```python
self.declare_parameter("limiar_perto", 0.30)
lp = self.get_parameter("limiar_perto").value
```

Mudar ao vivo: `ros2 param set /desvio limiar_perto 0.4`. Para o nó reagir, registre um callback com `add_on_set_parameters_callback`.

## Regra

Número mágico no código vira parâmetro. Quem ajusta o robô na competição não deveria precisar recompilar.

@@ texto 35 | Serviços e ações
Tópico é **fluxo contínuo** (sensores, comandos). Mas às vezes você quer **pedir algo e ter resposta**.

| | Tópico | Serviço | Ação |
|---|---|---|---|
| Padrão | publica/assina | pedido → resposta | objetivo → feedback... → resultado |
| Duração | contínuo | rápido | longo, cancelável |
| Exemplo | /scan, /cmd_vel | "resete a odometria" | "navegue até (2, 3)" |

## Interfaces próprias

Crie um pacote **só de interfaces** (ament_cmake), com `msg/`, `srv/` e `action/`:

```
# srv/DefinirModo.srv
string modo
---
bool ok
string mensagem
```

```
# action/Girar.action
float64 angulo        # objetivo
---
float64 erro_final    # resultado
---
float64 restante      # feedback
```

No `CMakeLists.txt`: `rosidl_generate_interfaces(${PROJECT_NAME} "srv/DefinirModo.srv" "action/Girar.action")`.

## Servidor de serviço (Python)

```python
from meu_pkg_interfaces.srv import DefinirModo

self.create_service(DefinirModo, "definir_modo", self.ao_pedir_modo)

def ao_pedir_modo(self, req, resp):
    resp.ok = req.modo in ("explorar", "seguir")
    resp.mensagem = "feito" if resp.ok else "modo desconhecido"
    return resp
```

Chamar pelo terminal: `ros2 service call /definir_modo meu_pkg_interfaces/srv/DefinirModo "{modo: explorar}"`.

## Cuidado: deadlock

Chamar um serviço **de dentro de um callback** e esperar a resposta com `spin_until_future_complete` trava o nó (o executor está ocupado no seu callback). Use `call_async` com callback de resposta, ou um executor multithread com grupos de callback.

## Ações

Use `rclpy.action.ActionServer`. O cliente manda o objetivo, recebe feedback periódico e pode **cancelar**. É assim que o Nav2 recebe "vá até ali" (MOV-04). Exemplo oficial: tutorial "Writing an action server and client (Python)" na documentação do ROS 2.

@@ texto 30 | C++ no ROS 2 (o essencial)
Python é ótimo para prototipar e para IA. **C++** entra quando importam desempenho e latência: drivers, controle a 1 kHz, processamento de nuvem de pontos. O Nav2 e o MoveIt são C++.

```cpp
#include <rclcpp/rclcpp.hpp>
#include <geometry_msgs/msg/twist.hpp>
#include <sensor_msgs/msg/range.hpp>

class Desvio : public rclcpp::Node {
public:
  Desvio() : Node("desvio_cpp") {
    limiar_ = declare_parameter("limiar_perto", 0.30);
    pub_ = create_publisher<geometry_msgs::msg::Twist>("cmd_vel", 10);
    sub_ = create_subscription<sensor_msgs::msg::Range>(
      "ultrassom", 10, [this](sensor_msgs::msg::Range::SharedPtr msg) {
        geometry_msgs::msg::Twist cmd;
        if (msg->range < limiar_) cmd.angular.z = 1.5; else cmd.linear.x = 0.15;
        pub_->publish(cmd);
      });
  }
private:
  double limiar_;
  rclcpp::Publisher<geometry_msgs::msg::Twist>::SharedPtr pub_;
  rclcpp::Subscription<sensor_msgs::msg::Range>::SharedPtr sub_;
};

int main(int argc, char ** argv) {
  rclcpp::init(argc, argv);
  rclcpp::spin(std::make_shared<Desvio>());
  rclcpp::shutdown();
}
```

No `CMakeLists.txt`:

```cmake
add_executable(desvio_cpp src/desvio.cpp)
ament_target_dependencies(desvio_cpp rclcpp geometry_msgs sensor_msgs)
install(TARGETS desvio_cpp DESTINATION lib/${PROJECT_NAME})
```

## O que estudar de C++ moderno

`auto`, referências, `std::shared_ptr`/`unique_ptr`, lambdas, `std::vector`. Se você sabe Python orientado a objetos, chega lá em poucas semanas com prática.

## Componentes

Em C++ dá para rodar vários nós no **mesmo processo** (composição) e trocar mensagens sem copiar memória. Importa para câmera e lidar em alta taxa.

@@ texto 30 | QoS, tempo e depuração
## QoS: o "contrato de entrega"

Cada publisher/subscriber tem uma **Quality of Service**:

- **Reliability**: `RELIABLE` (reenvia até chegar) × `BEST_EFFORT` (perdeu, perdeu). Sensores costumam usar best effort: melhor a leitura nova do que a velha reenviada.
- **Durability**: `TRANSIENT_LOCAL` guarda a última mensagem para quem chegar depois (o `robot_description` e mapas usam isso).
- **History/Depth**: quantas mensagens guardar na fila.

**Incompatível = silêncio**: assinante RELIABLE num publisher BEST_EFFORT **não recebe nada**, sem erro óbvio. `ros2 topic info -v /topico` mostra o QoS dos dois lados. No Python: `from rclpy.qos import qos_profile_sensor_data`.

## Tempo

- Em simulação, todos os nós usam o relógio do simulador: parâmetro `use_sim_time:=true` e tópico `/clock`.
- Use sempre `self.get_clock().now()`, **nunca** `time.time()`, para o código funcionar igual em sim e no real (e com rosbag).

## rosbag: gravar e reproduzir

```bash
ros2 bag record /ultrassom /camera/image_raw /cmd_vel -o teste1
ros2 bag info teste1
ros2 bag play teste1 --clock     # repete, publicando o relógio gravado
```

Gravou uma falha no robô real? Agora você depura **em casa**, repetindo o mesmo cenário quantas vezes quiser. Indispensável em competição.

## Caixa de ferramentas de depuração

- `ros2 doctor` → checa o ambiente.
- `rqt_graph` → quem fala com quem.
- `rqt_console` → logs de todos os nós, com filtro por nível.
- `ros2 topic hz/bw/delay` → frequência, banda, atraso.
- **Foxglove** ou **PlotJuggler** → gráficos de qualquer campo ao longo do tempo.
- Logs com nível: `self.get_logger().debug/info/warn/error(...)` e `--ros-args --log-level debug`.

## Comunicação entre máquinas

Mesma rede + mesmo `ROS_DOMAIN_ID` = os nós se enxergam (DDS descobre sozinho). Wi-Fi de universidade costuma bloquear multicast: em robô real, use um roteador dedicado.

@@ quiz 10 | Fixação: ROS 2 intermediário
? Você quer pedir "resete a odometria" e saber se deu certo. Qual mecanismo?
- Tópico
* Serviço
- Ação
- Parâmetro

? "Navegue até (2, 3)", com progresso e possibilidade de cancelar, é:
- Um serviço
- Um tópico
* Uma ação
- Um launch

? Seu assinante não recebe nada, mas `ros2 topic echo` mostra mensagens. Suspeito nº 1?
- O nó travou
* QoS incompatível (ex.: assinante RELIABLE e publisher BEST_EFFORT)
- Falta source
- O tópico está vazio

? Por que usar get_clock().now() em vez de time.time()?
* Para seguir o relógio da simulação/rosbag quando use_sim_time está ativo
- É mais rápido
- time.time() não existe em Python 3
- Para ter mais casas decimais

? Para que serve o remapping no launch?
- Mudar o tipo de mensagem
* Ligar o tópico que o nó espera a outro nome sem mudar o código
- Duplicar o nó
- Gravar um rosbag
