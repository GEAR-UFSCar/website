---
codigo: MOV-02
titulo: Projeto de Validação: do simulador ao chão
nivel: Fundamental
area: Robótica Móvel
pontos: 60
ordem: 16
requisito: ROS-01
descricao: O fechamento da formação Fundamental. Você resolve o desafio do labirinto no GEAR Lab e leva o mesmo comportamento para um kit real, documentando como um projeto da GEAR. Recomendado depois de ROS-01 e MOV-01.
criterio: Repositório com (1) o pacote ROS 2 que resolve o labirinto no GEAR Lab, com vídeo; (2) o código que roda o mesmo comportamento de desvio em um kit real (LAFVIN ou OSOYOO), com vídeo; (3) README com arquitetura (diagrama da FSM), como rodar, resultados (tentativas, tempo, colisões) e uma seção "o que mudou do simulador para o real".
---
@@ texto 20 | O desafio
## Parte 1: simulador

No GEAR Lab, mundo **labirinto** (`gear sim mundo:=labirinto`): o `gear_rover` nasce num canto e precisa **encontrar a bola âmbar e parar encostado nela**, sem bater nas paredes.

## Parte 2: robô real

Pegue um kit pelo Inventário e faça o mesmo **comportamento de desvio** (o do ex03) funcionar de verdade: o robô explora uma área com caixas, sem bater, por pelo menos 2 minutos. Bônus: parar ao ver um objeto de cor específica (precisa de câmera: ESP32-CAM ou celular como webcam).

## Por que esse projeto

Ele junta tudo da Fundamental: Linux e Git (PRG-01), Python (PRG-02), eletrônica e Arduino (ELE-01, EMB-01), os kits (MOV-01) e ROS 2 (ROS-01). E força o passo mais importante da robótica: **sair do simulador**.

## Regras do jogo

- Pode (e deve) reaproveitar suas funções dos exercícios.
- Pode trabalhar em dupla, mas cada um comprova com seu repositório e sabe explicar todo o código.
- Pergunte no mural e nas reuniões. Copiar sem entender não passa na Avaliação Técnica.

## Prazo sugerido

3 a 4 semanas, junto com as reuniões da formação.

@@ texto 30 | Arquitetura: uma FSM de três estados
Antes de codar, desenhe. A arquitetura sugerida:

```
           vê a bola (área > mínimo)
 EXPLORAR ─────────────────────────► SEGUIR
    ▲                                  │   │
    │ perdeu a bola por > 2 s          │   │ área > AREA_ALVO
    └──────────────────────────────────┘   ▼
                                         CHEGOU (para)
```

- **EXPLORAR**: o seu `decidir()` do ex03 (desvio com histerese).
- **SEGUIR**: o seu `comando_seguir()` do ex04, **mas** com o ultrassom ainda vigiando: obstáculo muito perto → volta a explorar.
- **CHEGOU**: zera o /cmd_vel e registra o tempo.

## Estrutura do pacote

```
src/meu_labirinto/
  meu_labirinto/
    estados.py      ← lógica pura: transições e comandos (testável!)
    no.py           ← ROS: assina /ultrassom e /camera, publica /cmd_vel
  test/test_estados.py
  package.xml, setup.py
```

Crie com `ros2 pkg create --build-type ament_python meu_labirinto` dentro de `src/` e rode `gear build`.

## Dois sensores, uma decisão

O ultrassom chega a ~15 Hz e a câmera também, mas em momentos diferentes. Padrão simples e robusto: cada callback **só guarda** a última leitura; um **timer** a 10 Hz lê as duas, decide e publica. Assim a decisão acontece num lugar só, com ritmo fixo.

```python
def ao_ler_ultrassom(self, msg): self.distancia = msg.range
def ao_ver_imagem(self, msg):    self.alvo = processar(msg)
def tick(self):                  # timer a 10 Hz
    v, w, self.estado = decidir(self.estado, self.distancia, self.alvo, self.agora())
```

## Labirinto tem truque

Só desviar pode fazer o robô andar em círculos no mesmo corredor. Ideias: girar sempre para o mesmo lado (**regra da mão na parede**), girar um ângulo aleatório, ou lembrar há quanto tempo está no mesmo estado. Teste e documente o que funcionou.

@@ texto 30 | Sim2real: o que muda no robô de verdade
O código que funciona perfeito no Gazebo **vai** falhar no chão. Isso não é fracasso: é engenharia. Os suspeitos de sempre:

| No simulador | No real |
|---|---|
| Sensor com ruído pequeno e bem-comportado | Leituras 0 (sem eco), picos, superfícies que absorvem o som |
| Motores idênticos | Um lado mais forte; robô puxa para um lado |
| Latência quase zero | Serial/Wi-Fi atrasam dezenas de ms |
| Bateria eterna | Tensão cai, o robô fica mais lento ao longo do teste |
| Atrito previsível | Piso liso escorrega, tapete trava |

## Como levar a lógica para o kit

Duas arquiteturas válidas:

1. **Tudo no Arduino**: traduza `decidir()` para C++ (estados num `enum`, `millis()` no lugar do relógio, EMB-01). Mais simples e sem atraso.
2. **Cérebro no PC**: seu nó/script Python decide e manda comandos pelo protocolo JSON (MOV-01) via serial ou TCP pela ESP32. É o caminho do AI Rover e o que escala para visão e ROS.

## Ajustes que quase sempre precisam

- Limiares maiores (o robô real freia mais devagar).
- Filtro nas leituras (mediana das últimas 3 elimina picos do HC-SR04).
- Velocidade mínima acima da zona morta dos motores.
- **Failsafe**: sem leitura válida por 300 ms → para.

## Anote tudo

Cada mudança e o resultado. Essa tabela vira a seção "simulador × real" do README, e é a parte que a revisão mais valoriza: mostra que você entendeu o que aconteceu.

@@ texto 25 | Documentar como a GEAR documenta
Projeto sem documentação morre quando você se forma. O README do Projeto de Validação deve ter:

## 1. O que é (3 linhas)
Problema, solução, resultado. Com um GIF ou vídeo logo no começo.

## 2. Como rodar
Comandos exatos, do clone ao robô andando. Peça para um colega seguir sem sua ajuda: onde ele travar, está faltando passo.

## 3. Arquitetura
Diagrama da FSM e dos nós/tópicos (pode ser o `rqt_graph`). Por que escolheu essa arquitetura.

## 4. Resultados com números
Não "funcionou bem". Algo como: "10 tentativas no labirinto: 8 sucessos, tempo médio 74 s, 3 colisões leves". Número é o que permite comparar versões e convencer uma banca.

## 5. Simulador × real
O que quebrou, por quê, como você resolveu.

## 6. Limitações e próximos passos
Seja honesto. "Falha em superfícies de tecido porque o ultrassom não recebe eco" é uma ótima frase de README.

## Depois da comprovação

Aprovado o Projeto de Validação, você está pronto para a **Avaliação Técnica** e a **escolha de trilha** (Competição, Pesquisa ou Projetos). As competências do nível Principal estão liberadas: escolha as que combinam com a trilha que você quer.

@@ quiz 10 | Fixação: projeto de validação
? Por que usar um timer para decidir, em vez de decidir dentro do callback de cada sensor?
* Para decidir num ritmo fixo, num lugar só, com as últimas leituras dos dois sensores
- Porque callbacks não podem publicar mensagens
- Para economizar bateria
- Porque o timer é mais preciso que o sensor

? O robô real puxa para a direita, mas no Gazebo andava reto. Explicação mais provável?
- Bug no código de desvio
* Diferença real entre os motores (malha aberta); o simulador tem motores idênticos
- O Gazebo está desatualizado
- O ultrassom está invertido

? Qual destas frases é a melhor para a seção de resultados?
- "O robô funcionou muito bem na maioria das vezes."
* "8 de 10 tentativas com sucesso, tempo médio de 74 s, 3 colisões leves."
- "Funcionou."
- "Ficou ótimo, recomendo."

? O HC-SR04 real dá picos esporádicos de leitura. Solução simples?
- Ignorar o sensor
* Filtro de mediana das últimas leituras
- Aumentar a velocidade
- Trocar por um sensor mais caro
