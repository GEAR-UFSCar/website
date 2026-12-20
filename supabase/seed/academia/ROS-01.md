---
codigo: ROS-01
titulo: ROS 2 no GEAR Lab
nivel: Fundamental
area: ROS 2
pontos: 40
ordem: 15
requisito: PRG-02
conteudo_url: https://codespaces.new/GEAR-UFSCar/gear-lab
descricao: O coração da formação técnica. Você programa o gear_rover (gêmeo digital do LAFVIN 2WD) num laboratório de ROS 2 + Gazebo que roda no navegador, de graça. Nós, tópicos, /cmd_vel, sensores, máquina de estados e visão, com 4 exercícios corrigidos automaticamente.
criterio: Link do SEU repositório do GEAR Lab (criado a partir do template) em que o workflow "Correção GEAR", na aba Actions, mostra ex01, ex02, ex03 e ex04 aprovados, mais um vídeo curto (gravação de tela) do ex03 rodando no simulador.
---
@@ texto 20 | Montando o seu laboratório
O **GEAR Lab** é a nossa versão gratuita de plataformas como o The Construct: um Linux com ROS 2 Jazzy, Gazebo e um caderno de aulas, tudo no navegador. Não precisa instalar nada nem ter computador potente.

## Passo a passo (uma vez só)

1. Tenha uma conta no GitHub (PRG-01) e peça o **GitHub Education** com o e-mail `@estudante.ufscar.br`: aumenta suas horas grátis de 120 para 180 core-hours por mês.
2. Abra `github.com/GEAR-UFSCar/gear-lab` → **Use this template → Create a new repository** na **sua conta pessoal** (organizações não têm horas grátis).
3. No seu repositório novo: **Code → Codespaces → ··· → New with options** → máquina **4-core** (2-core serve para as primeiras aulas).
4. Espere montar e siga o arquivo `COMECE_AQUI.md` que abre sozinho.

O botão **Abrir no GEAR Lab** desta página cria um Codespace direto do template. Funciona, mas o ideal é o passo 2: com o repositório seu, cada `git push` corrige seus exercícios automaticamente.

## As 4 janelas

| Janela | Onde | Para quê |
|---|---|---|
| Aulas | aba PORTS → porta 8888 | os notebooks com teoria e células executáveis |
| Simulação | porta 6080 (senha `gear`) | desktop Linux com Gazebo e RViz |
| Terminal | VS Code → Terminal | comandos `gear` e seus nós |
| Editor | VS Code | o código dos exercícios |

## Comandos que você vai usar o tempo todo

```bash
gear sim            # sobe a simulação (gear sim leve = mais rápido)
gear teleop         # dirige pelo teclado
gear check ex03     # corrige o exercício 03
gear run ex03       # roda o seu código no robô simulado
gear parar          # mata a simulação travada
```

## ⚠️ Horas grátis

Com 4-core você tem ~45 h/mês (com Education). **Pare o Codespace** ao terminar (github.com/codespaces → ··· → Stop) e não deixe vários criados.

**Ficou sem horas?** O mesmo ambiente roda no seu PC com Docker (veja o README do gear-lab) ou nos computadores do laboratório.

## Como estudar esta competência

As lições daqui são o **mapa**: explicam o porquê. A mão na massa está nos notebooks do lab (aulas 00 a 06). Faça os dois em paralelo.

@@ texto 30 | Nós, tópicos e mensagens
## A ideia central

No ROS, o software de um robô não é um programa gigante: são vários programas pequenos (**nós**) que trocam **mensagens** por canais com nome (**tópicos**).

- Nó da câmera **publica** imagens em `/camera/image_raw`.
- Seu nó de visão **assina** esse tópico, decide e **publica** comandos em `/cmd_vel`.
- O nó do motor assina `/cmd_vel` e gira as rodas.

Ninguém conhece ninguém: cada um só conhece o **nome e o tipo** do tópico. Amanhã você troca a visão por cor por um YOLO e nada mais muda. Esse desacoplamento é o superpoder do ROS.

## Ferramentas de linha de comando

```bash
ros2 node list                        # quem está rodando
ros2 topic list -t                    # tópicos e tipos
ros2 topic echo /cmd_vel              # espia mensagens
ros2 topic hz /ultrassom              # frequência
ros2 topic pub --once /cmd_vel geometry_msgs/msg/Twist "{linear: {x: 0.1}}"
ros2 interface show sensor_msgs/msg/Range   # estrutura de um tipo
ros2 run rqt_graph rqt_graph          # desenho do grafo
```

## Anatomia de um nó em Python

```python
import rclpy
from rclpy.node import Node
from std_msgs.msg import String

class NoOla(Node):
    def __init__(self):
        super().__init__("ola_gear")
        self.pub = self.create_publisher(String, "/gear/ola", 10)   # 10 = fila
        self.create_timer(1.0, self.publicar)                       # a cada 1 s

    def publicar(self):
        self.pub.publish(String(data="GEAR!"))

def main():
    rclpy.init()
    rclpy.spin(NoOla())    # fica chamando os callbacks
```

**Callbacks** são funções que o ROS chama quando algo acontece (timer venceu, mensagem chegou). Mesma regra do Arduino: callback **não pode demorar** nem ter `sleep`.

## Parâmetros

Configurações mudadas na hora de rodar, sem editar código:

```bash
gear run ex01 --ros-args -p nome:=Ana
```

## No lab

**Aula 02** + **exercício 01** (`gear check ex01`). Depois, leia o `no.py` do ex01 linha por linha: é o molde de todos os nós que você vai escrever.

@@ texto 30 | Movimento: /cmd_vel e cinemática diferencial
## O contrato universal de robô móvel

Todo robô móvel no ROS recebe ordens pelo tópico `/cmd_vel`, mensagem `geometry_msgs/Twist`. Um robô diferencial usa dois campos:

- `linear.x` = **v** (m/s, para frente)
- `angular.z` = **w** (rad/s, **positivo = esquerda**, regra da mão direita com z para cima)

## Da ordem às rodas

Com **L** = distância entre as rodas e **r** = raio da roda:

```
w_esquerda = (v − w·L/2) / r
w_direita  = (v + w·L/2) / r
```

Girar parado (v = 0) = rodas em sentidos opostos. É o que o plugin DiffDrive do Gazebo faz, e o que o firmware do LAFVIN faria se recebesse v e w.

## Odometria

Integrando as rotações das rodas, o robô **estima** onde está (tópico `/odom`). É uma estimativa que **acumula erro**: escorregão, roda que não é perfeitamente redonda, aceleração limitada. Depois de alguns metros, já está errada.

## Malha aberta

O exercício 02 manda o robô andar um quadrado calculando **tempos** (reta = lado/v, giro = (π/2)/w). Funciona mais ou menos e nunca fecha perfeito. Essa frustração é proposital: é a motivação para sensores e malha fechada.

## Unidades: SI sempre

O ROS usa metros, segundos, radianos (REP-103). Nada de cm ou graus em mensagem. Converta na borda (no driver), nunca no meio.

## No lab

**Aula 03** + **exercício 02**. Rode `gear sim`, depois `gear run ex02`, e responda para você mesmo: por que o quadrado não fechou?

@@ texto 30 | Sensores, malha fechada e máquina de estados
## Malha fechada

Medir o mundo e corrigir o comando continuamente. O exercício 03 usa o ultrassom (o HC-SR04 simulado publica `sensor_msgs/Range` em `/ultrassom`) para desviar de obstáculos.

## Máquina de estados (FSM)

O robô está sempre em **um** estado, e regras dizem quando trocar:

```
         distância < 0,30 m
 AVANÇAR ─────────────────► GIRAR
    ▲                          │
    └──────────────────────────┘
         distância > 0,50 m
```

Simples, previsível, fácil de depurar e de explicar para a banca de uma competição. A maioria dos robôs de competição é, no fundo, uma FSM bem feita.

## Histerese

Por que **dois** limiares (0,30 para entrar, 0,50 para sair)? Com um só, o ruído do sensor bem no limite faz o robô trocar de estado dezenas de vezes por segundo ("tremer"). A faixa entre os dois limiares absorve o ruído. Termostato de geladeira faz a mesma coisa.

## Leituras ruins

- **NaN**: leitura quebrada → pare por segurança.
- **Infinito**: nada à frente → caminho livre.

Tratar o caso ruim **explicitamente** é o que separa um robô de demonstração de um robô confiável.

## Lógica separada da "encanação"

A função `decidir(distancia, estado) → (v, w, novo_estado)` é Python puro, sem ROS. Por isso o corretor testa sem simulador, e a mesma lógica vai para o Arduino do LAFVIN quase linha por linha.

## No lab

**Aula 04** + **exercício 03**. Experimente depois: limiares iguais; `V_FRENTE = 0.4`; o mundo do labirinto (`gear sim mundo:=labirinto`).

@@ texto 30 | Visão: da imagem ao comando
## O pipeline

```
câmera → BGR → HSV → máscara (cor-alvo = 1) → centroide → controle P → /cmd_vel
```

É o mesmo pipeline do AI Rover da GEAR, só que com visão "clássica" no lugar do YOLO.

## Por que HSV

Em RGB, a mesma cor muda inteira com a luz. Em HSV, o **H** (matiz) quase não muda, então filtrar por H é robusto. O âmbar da GEAR (#FF7A2F) tem H ≈ 11 na escala do OpenCV (0 a 179).

## Centroide

Média das colunas (cx) e linhas (cy) dos pixels acesos na máscara. A **área** (fração de pixels acesos) diz se o alvo está perto.

## Controle proporcional (P)

```
erro = (cx − largura/2) / (largura/2)     # −1 (esquerda) a +1 (direita)
w    = −Kp · erro                          # alvo à esquerda → girar à esquerda
v    = V_MAX · (1 − area / AREA_ALVO)      # mais perto → mais devagar
```

Kp alto demais = **oscilação** (zigue-zague). Esse é o gancho para o PID completo da CTL-01.

## Separar percepção de controle

Troque `centroide_mascara()` pelo centro da caixa do YOLO e `comando_seguir()` continua idêntico. É assim que se projeta sistema que evolui sem reescrever tudo.

## No lab

**Aula 05** + **exercício 04**. Veja a máscara ao vivo: `ros2 run rqt_image_view rqt_image_view /gear/mascara`. Arraste a bola no Gazebo e veja o robô ir atrás.

## Fechando a competência

Com os 4 exercícios aprovados no seu repositório, grave o ex03 rodando e envie a comprovação. A **aula 06** do lab já aponta o caminho para o Projeto de Validação (MOV-02).

@@ quiz 15 | Fixação: ROS 2
? Num sistema ROS, como o nó de visão manda o robô andar?
- Chamando uma função do nó do motor
* Publicando mensagens Twist no tópico /cmd_vel, que o nó do motor assina
- Escrevendo num arquivo compartilhado
- Pela serial direto

? Qual comando mostra as mensagens que passam por um tópico?
- ros2 node list
- ros2 topic hz
* ros2 topic echo
- ros2 interface show

? No /cmd_vel, angular.z = +1.0 faz o robô:
* Girar para a esquerda (anti-horário visto de cima)
- Girar para a direita
- Andar 1 m para frente
- Subir

? Por que a FSM do desvio usa dois limiares (0,30 e 0,50)?
- Para o robô andar mais rápido
* Histerese: evita trocar de estado sem parar por causa do ruído perto do limite
- Porque o sensor tem duas leituras
- Não há motivo

? Por que filtrar cor em HSV e não em RGB?
- HSV ocupa menos memória
* O matiz (H) muda pouco com a iluminação, então a máscara fica mais robusta
- A câmera só entrega HSV
- RGB não tem a cor laranja

? A odometria diz que o robô voltou à origem, mas ele está a 20 cm dela. Isso é:
- Bug certo no código
* Normal: odometria acumula erro (escorregamento, aceleração, imprecisões)
- Problema na câmera
- Impossível
