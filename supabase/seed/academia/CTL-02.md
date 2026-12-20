---
codigo: CTL-02
titulo: Controle moderno: espaço de estados, LQR, Kalman e MPC
nivel: Avançada
area: Controle
pontos: 70
ordem: 13
requisito: CTL-01
descricao: Quando o PID não basta. Modelagem em espaço de estados, linearização, controlabilidade, LQR, estimação com filtro de Kalman e controle preditivo (MPC), com o pêndulo invertido e o robô móvel como exemplos e Python (numpy, scipy, python-control, CasADi) como ferramenta.
criterio: Notebook ou repositório com um sistema modelado em espaço de estados (pêndulo invertido sobre carrinho ou robô diferencial), um LQR e um MPC (com restrições) controlando a simulação, um filtro de Kalman estimando estados a partir de medidas ruidosas, e gráficos comparando LQR × MPC × PID sob as mesmas condições.
---
@@ texto 35 | Espaço de estados
O PID olha um erro de cada vez. Sistemas com várias variáveis acopladas (o ângulo do pêndulo depende da posição do carrinho, que depende da força...) pedem uma visão completa: o **estado**.

## Forma padrão (linear)

```
ẋ = A·x + B·u        (como o estado evolui)
y = C·x + D·u        (o que se mede)
```

- **x**: estado (ex.: posição, velocidade, ângulo, velocidade angular).
- **u**: entrada (força, tensão no motor).
- **A**: dinâmica natural; **B**: como a entrada age; **C**: o que os sensores veem.

## Linearização

O mundo é não linear (seno do ângulo do pêndulo). Em torno de um ponto de operação (pêndulo em pé, θ ≈ 0), aproxime: sen θ ≈ θ, cos θ ≈ 1. Funciona bem perto do ponto, mal longe dele.

## Estabilidade

Os **autovalores de A** dizem tudo: parte real negativa = estável; positiva = diverge. O pêndulo em pé tem um autovalor positivo: cai sozinho.

```python
import numpy as np
np.linalg.eigvals(A)
```

## Discretização

O computador age em passos de dt: `x[k+1] = Ad·x[k] + Bd·u[k]`. Use `scipy.signal.cont2discrete` em vez de aproximar à mão.

## Controlabilidade e observabilidade

- **Controlável**: dá para levar o estado a qualquer lugar com a entrada? (posto da matriz [B, AB, A²B, ...] = n)
- **Observável**: dá para descobrir o estado inteiro só pelas medidas? (posto de [C; CA; CA²; ...] = n)

Se não for controlável, nenhum controlador resolve. Se não for observável, nenhum estimador resolve. Confira antes de sintonizar qualquer coisa.

@@ texto 35 | LQR: o controlador ótimo por realimentação de estados
Com o estado completo, a lei de controle é simples: **u = −K·x**. A pergunta é que K escolher.

## O custo

O LQR (Linear Quadratic Regulator) escolhe o K que minimiza:

```
J = Σ ( xᵀ·Q·x  +  uᵀ·R·u )
```

- **Q** grande num estado = "quero esse estado perto de zero rápido".
- **R** grande = "economize atuador" (respostas mais suaves).

Você ajusta **o que importa** (pesos com significado físico), e não três ganhos às cegas. O K sai da equação de Riccati.

```python
import control as ct      # pip install control
K, S, E = ct.lqr(A, B, Q, R)       # E: autovalores da malha fechada
u = -K @ x
```

## Regra de Bryson (ponto de partida)

Q_ii = 1 / (desvio máximo aceitável do estado i)², R = 1 / (entrada máxima aceitável)².

## Rastrear uma referência

Para seguir um setpoint, controle o **erro** (x − x_ref) e some um feedforward; para eliminar erro em regime causado por perturbações, acrescente um estado com a **integral do erro** (LQI).

## Limitações

- Precisa do estado inteiro (daí o Kalman, na próxima lição).
- É linear: longe do ponto de linearização, pode falhar.
- **Não respeita restrições**: se o K pedir 50 N e o motor der 10, satura e a garantia de otimalidade some. Restrições explícitas são o assunto do MPC.

@@ texto 35 | Filtro de Kalman: estimar o que não se mede
Você mede a posição com ruído, mas o LQR quer posição **e velocidade**. Derivar a posição amplifica o ruído. O **filtro de Kalman** combina o modelo e as medidas de forma ótima (para sistemas lineares com ruído gaussiano).

## Os dois passos

```python
# PREVISÃO: o modelo diz para onde o estado deve ter ido
x = A @ x + B @ u
P = A @ P @ A.T + Qk                 # a incerteza cresce (Qk: ruído do processo)

# CORREÇÃO: a medida z puxa a estimativa
y = z - C @ x                        # inovação: o quanto a medida discorda
S = C @ P @ C.T + Rk                 # Rk: ruído do sensor
K = P @ C.T @ np.linalg.inv(S)       # ganho de Kalman
x = x + K @ y
P = (np.eye(n) - K @ C) @ P
```

## Intuição

O ganho K equilibra confiança: sensor muito ruidoso (Rk grande) → K pequeno → confia mais no modelo. Modelo ruim (Qk grande) → K grande → confia mais na medida.

## Sintonia

Rk vem da ficha técnica do sensor ou de medir parado (variância das leituras). Qk é mais "arte": quanto o modelo erra. Teste e olhe a inovação: ela deveria parecer ruído branco, sem tendência.

## Não linear

- **EKF** (estendido): lineariza a cada passo com Jacobianos. É o do `robot_localization` (MOV-03) e o EKF2 do PX4 (DRN-01).
- **UKF**: propaga pontos sigma em vez de linearizar; melhor com não linearidades fortes.
- **Filtro de partículas**: distribuições quaisquer (o AMCL, MOV-04).

## Princípio da separação

Para sistemas lineares, você pode projetar o LQR e o Kalman separadamente e juntá-los (**LQG**). Na prática, deixe o estimador mais rápido que o controlador.

@@ texto 40 | MPC: controle preditivo com restrições
A cada passo, o **MPC** (Model Predictive Control):

1. Usa o modelo para **prever** os próximos N passos (horizonte).
2. Resolve uma **otimização**: a sequência de entradas que minimiza o custo **respeitando restrições** (|u| ≤ u_max, velocidade máxima, não sair da pista).
3. Aplica **só a primeira** entrada.
4. No passo seguinte, mede de novo e repete (horizonte deslizante).

## Formulação típica

```
min  Σₖ (xₖ − x_ref)ᵀ·Q·(xₖ − x_ref) + uₖᵀ·R·uₖ   (k = 0..N−1)  + custo terminal
s.a. xₖ₊₁ = f(xₖ, uₖ)
     u_min ≤ uₖ ≤ u_max
     restrições de estado
```

## Por que usar

- **Restrições de verdade**: limites de motor, de velocidade, de aceleração entram no problema, em vez de serem cortados depois.
- **Antecipação**: vê a curva chegando e freia antes.
- Lida com modelos não lineares e múltiplas entradas e saídas.

## O custo

Resolver uma otimização a cada passo exige computação. Para robôs móveis a 20–50 Hz com horizonte curto, um notebook ou um Jetson dão conta.

## Ferramentas

- **CasADi** (Python/C++): monta e resolve MPC não linear com o solver IPOPT; o mais usado em pesquisa.
- **acados**: MPC em tempo real, gera código C rápido (drones, carros de corrida).
- **do-mpc**: interface amigável sobre o CasADi.
- No **Nav2**, o controlador **MPPI** é um MPC por amostragem (simula milhares de trajetórias aleatórias e pondera as melhores), sem precisar de solver.

## MPC para robô diferencial (esboço com CasADi)

```python
import casadi as ca
opti = ca.Opti()
X = opti.variable(3, N + 1)           # x, y, θ ao longo do horizonte
U = opti.variable(2, N)               # v, w
for k in range(N):
    x, u = X[:, k], U[:, k]
    prox = x + dt * ca.vertcat(u[0] * ca.cos(x[2]), u[0] * ca.sin(x[2]), u[1])
    opti.subject_to(X[:, k + 1] == prox)
opti.subject_to(opti.bounded(0, U[0, :], 0.3))
opti.subject_to(opti.bounded(-1.5, U[1, :], 1.5))
opti.subject_to(X[:, 0] == x_atual)   # x_atual: parâmetro atualizado a cada passo
opti.minimize(ca.sumsqr(X[:2, :] - ref) + 0.1 * ca.sumsqr(U))
opti.solver("ipopt")
```

Na versão para rodar em loop, declare `x_atual` e `ref` como `opti.parameter`, use warm start com a solução anterior e meça o tempo de solução.

@@ quiz 10 | Fixação: controle moderno
? Os autovalores de A têm um com parte real positiva. O sistema em malha aberta é:
- Estável
* Instável
- Marginalmente estável sempre
- Não dá para saber

? No LQR, aumentar R faz o controlador:
* Usar menos o atuador, com respostas mais suaves e lentas
- Usar mais o atuador
- Ignorar o estado
- Ficar instável

? No filtro de Kalman, o sensor ficou muito mais ruidoso (Rk maior). O ganho K tende a:
- Aumentar
* Diminuir, confiando mais no modelo
- Não mudar
- Ficar negativo

? Qual a principal vantagem do MPC sobre o LQR?
- É mais simples de implementar
* Trata restrições (limites de entrada e de estado) explicitamente e antecipa o futuro pelo horizonte
- Não precisa de modelo
- Roda mais rápido

? No MPC de horizonte deslizante, quantas entradas da sequência otimizada são aplicadas?
- Todas
* Só a primeira; depois mede e otimiza de novo
- A última
- Metade
