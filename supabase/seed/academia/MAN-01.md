---
codigo: MAN-01
titulo: Manipulação robótica: cinemática e MoveIt 2
nivel: Avançada
area: Manipulação
pontos: 70
ordem: 14
requisito: MOV-03
descricao: Braços robóticos do zero ao planejamento de movimento. Juntas e transformações homogêneas, cinemática direta (DH), cinemática inversa analítica e numérica, Jacobiano e singularidades, planejamento com MoveIt 2 e uma introdução a pegar objetos com visão.
criterio: Repositório com (1) cinemática direta e inversa numérica implementadas do zero para um braço de 3+ juntas, testadas contra a FK; (2) um braço simulado (ex.: UR5e, Panda ou um modelo seu) no MoveIt 2 executando um pick-and-place com obstáculo na cena via código (MoveItPy ou move_group), com vídeo.
---
@@ texto 35 | Juntas, elos e transformações homogêneas
Um manipulador é uma corrente de **elos** ligados por **juntas** (revolutas, que giram, ou prismáticas, que deslizam). Cada junta é um **grau de liberdade (DOF)**. Para posicionar e orientar uma ferramenta livremente no espaço, são necessários **6 DOF**; braços de 7 DOF (redundantes) têm folga para desviar de obstáculos.

## Pose = posição + orientação

Rotação no 3D: matriz 3×3 **R** (ortonormal), ângulos de Euler (roll, pitch, yaw: intuitivos, mas sofrem de gimbal lock) ou **quatérnios** (o que o ROS usa nas mensagens: sem singularidades, fáceis de interpolar).

## Transformação homogênea

Junta rotação e translação numa matriz 4×4:

```
T = | R  p |        ponto no frame B → frame A:  [pA; 1] = T_AB · [pB; 1]
    | 0  1 |
```

Compor = multiplicar: **T_base_ferramenta = T_base_1 · T_1_2 · ... · T_n_ferramenta**. É a mesma ideia da árvore de TF (MOV-03), só que agora você faz a conta.

```python
import numpy as np
def rot_z(t):
    c, s = np.cos(t), np.sin(t)
    return np.array([[c, -s, 0, 0], [s, c, 0, 0], [0, 0, 1, 0], [0, 0, 0, 1]])
def trans(x, y, z):
    T = np.eye(4); T[:3, 3] = [x, y, z]; return T
```

## Espaço de juntas × espaço cartesiano

- **Juntas**: q = (q₁, ..., qₙ), o que os motores controlam.
- **Cartesiano**: a pose da garra, o que a tarefa pede ("pegue o copo ali").

Cinemática é a tradução entre os dois.

@@ texto 35 | Cinemática direta
Dado q, onde está a garra? Basta compor as transformações de cada junta.

## Convenção de Denavit–Hartenberg (DH)

Cada elo é descrito por 4 parâmetros (θ, d, a, α), e a transformação entre frames consecutivos tem sempre a mesma forma:

```
T_i = Rot_z(θ_i) · Trans_z(d_i) · Trans_x(a_i) · Rot_x(α_i)
```

Para uma junta revoluta, θ_i é a variável (q_i). A tabela DH de robôs comerciais vem no manual.

## Exemplo: braço planar de 2 elos

```python
def fk_planar(q1, q2, L1=0.3, L2=0.25):
    x = L1 * np.cos(q1) + L2 * np.cos(q1 + q2)
    y = L1 * np.sin(q1) + L2 * np.sin(q1 + q2)
    return x, y, q1 + q2            # posição e orientação da garra
```

## Na prática

Você raramente escreve DH à mão em projeto: a **URDF** (MOV-03) já descreve a cadeia, e bibliotecas (KDL, Pinocchio, a própria MoveIt) calculam FK a partir dela. Mas implementar uma vez do zero é o que faz a IK e o Jacobiano fazerem sentido.

## Espaço de trabalho

O conjunto de pontos que a garra alcança. No braço planar: um anel entre |L1 − L2| e L1 + L2. Tarefa fora do espaço de trabalho não tem solução, por melhor que seja o algoritmo.

@@ texto 40 | Cinemática inversa, Jacobiano e singularidades
Dada a pose desejada da garra, que q leva até lá? Difícil porque pode haver **nenhuma, uma, várias ou infinitas** soluções (cotovelo para cima ou para baixo).

## Analítica

Fórmulas fechadas, para braços simples ou com estrutura especial (punho esférico). No planar de 2 elos, pela lei dos cossenos:

```python
def ik_planar(x, y, L1=0.3, L2=0.25, cotovelo=+1):
    c2 = (x**2 + y**2 - L1**2 - L2**2) / (2 * L1 * L2)
    if abs(c2) > 1: return None                       # fora do alcance
    q2 = cotovelo * np.arccos(c2)
    q1 = np.arctan2(y, x) - np.arctan2(L2 * np.sin(q2), L1 + L2 * np.cos(q2))
    return q1, q2
```

## Jacobiano

Relaciona velocidades: **ẋ = J(q) · q̇** (como mexer as juntas move a garra). Cada coluna diz o efeito de uma junta.

## Numérica (funciona para qualquer braço)

Itere: calcule o erro de pose, converta em correção de juntas pelo Jacobiano, repita.

```python
for _ in range(100):
    erro = alvo - fk(q)
    if np.linalg.norm(erro) < 1e-4: break
    J = jacobiano(q)
    lam = 0.01                                          # amortecimento
    dq = J.T @ np.linalg.solve(J @ J.T + lam**2 * np.eye(len(erro)), erro)
    q = q + dq
```

Isso é **mínimos quadrados amortecidos** (Levenberg–Marquardt). Também respeite os limites das juntas.

## Singularidades

Configurações em que J perde posto (braço totalmente esticado, juntas alinhadas): alguma direção de movimento fica impossível, e perto delas a IK pede velocidades de junta enormes. O amortecimento (λ) evita a explosão. Medida útil: a **manipulabilidade** √det(J·Jᵀ) indo a zero avisa que a singularidade está chegando.

## Na prática

Solvers prontos: **KDL**, **TRAC-IK** (mais robusto), **bio_ik**, **pick_ik** (o padrão recente na MoveIt 2).

@@ texto 35 | MoveIt 2: planejar e executar
O **MoveIt 2** é a plataforma de manipulação do ROS 2: cinemática, planejamento sem colisão, controle de trajetória e percepção.

## Começando

```bash
sudo apt install ros-jazzy-moveit
# siga o tutorial oficial: moveit.picknik.ai → "Getting Started" e "Your First C++ MoveIt Project"
```

Os tutoriais usam o braço **Panda** já configurado. Para um braço seu, o **MoveIt Setup Assistant** gera a configuração a partir da URDF (grupos de juntas, poses nomeadas, matriz de colisões entre elos).

## As peças

- **Planning scene**: o mundo como o MoveIt o vê (robô + objetos de colisão + octomap da câmera de profundidade).
- **Planejadores**: OMPL (RRTConnect, amostragem, rápido e geral), Pilz (movimentos industriais: linha reta, circular), STOMP/CHOMP (otimização de trajetória).
- **Controle**: o `ros2_control` executa a trajetória planejada (no Gazebo ou no robô real).

## Pick-and-place (roteiro)

1. Adicione a mesa e o objeto na planning scene.
2. **Pré-pegada**: mova para uma pose acima do objeto.
3. **Aproximação** em linha reta (planejamento cartesiano).
4. Feche a garra e **anexe** o objeto ao elo da garra (para o planejamento considerar o objeto carregado).
5. Levante, mova para o destino desviando do obstáculo, solte e desanexe.
6. Recue.

O **MoveIt Task Constructor** organiza esses estágios e gera várias soluções candidatas.

## Com visão

A câmera (VIS-01/VIS-02) detecta o objeto → a pose sai em coordenadas da câmera → TF converte para a base do braço → MoveIt planeja a pegada. Calibração mão-olho (hand-eye) garante que a câmera e o braço concordem sobre onde as coisas estão.

## Na GEAR

O inventário ainda não tem braço, então o caminho é simulação (Panda, UR5e) e, depois, um braço de servos inteligentes impresso em 3D (CAD-01, MEC-01): ótimo projeto para a trilha de Projetos.

@@ quiz 10 | Fixação: manipulação
? Quantos graus de liberdade são necessários para posicionar E orientar livremente uma ferramenta no espaço 3D?
- 3
- 4
* 6
- 7

? Por que o ROS usa quatérnios nas mensagens de orientação?
* Evitam as singularidades (gimbal lock) dos ângulos de Euler e são fáceis de compor e interpolar
- Ocupam menos memória que 3 ângulos
- São mais fáceis de ler
- O C++ exige

? O braço está totalmente esticado e a IK numérica pede velocidades de junta enormes. O que está acontecendo?
- Bug no controlador
* Proximidade de uma singularidade (o Jacobiano está perdendo posto)
- O objeto está pesado
- Os limites de junta estão errados

? Na cinemática inversa, quantas soluções podem existir?
- Sempre exatamente uma
* Nenhuma, uma, várias ou infinitas
- Sempre duas
- Sempre infinitas

? Por que "anexar" o objeto à garra na planning scene do MoveIt?
* Para o planejador considerar o objeto carregado ao evitar colisões
- Para o objeto ficar mais leve
- Para a câmera ver o objeto
- Para fechar a garra
