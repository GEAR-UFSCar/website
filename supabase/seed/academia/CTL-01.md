---
codigo: CTL-01
titulo: Controle PID na prática
nivel: Principal
area: Controle
pontos: 50
ordem: 12
requisito: ROS-01
descricao: O controlador que está em quase todo robô do mundo. Malha fechada, o que P, I e D fazem de verdade, sintonia, os problemas reais (saturação, windup, ruído na derivada) e implementação discreta em Python e C++, aplicada a velocidade de motor e a rumo.
criterio: Repositório com uma classe PID testada (pytest) com anti-windup, saturação e derivada filtrada; e um experimento (GEAR Lab ou kit real) controlando rumo ou velocidade, com gráficos de resposta ao degrau para pelo menos 3 sintonias diferentes e um parágrafo comparando sobressinal, tempo de acomodação e erro em regime.
---
@@ texto 30 | Malha fechada e o problema do controle
Você quer que algo **siga um valor desejado** (setpoint): velocidade da roda = 2 rad/s, rumo = 90°, altitude do drone = 1,5 m. O mundo atrapalha: carga, atrito, vento, bateria caindo.

```
setpoint ──► (−) ──erro──► CONTROLADOR ──u──► PLANTA (motor, robô) ──► saída
              ▲                                                   │
              └──────────────── sensor ◄──────────────────────────┘
```

- **Erro** = setpoint − medida.
- **u** = o comando (PWM, torque, velocidade angular).

## Por que não "liga/desliga"?

Controle bang-bang (erro > 0 → máximo, senão mínimo) oscila e castiga o atuador. O controle proporcional dá uma resposta **suave e proporcional** ao tamanho do erro.

## O que esperar de uma resposta ao degrau

Dê um setpoint novo de repente e observe:

- **Tempo de subida**: quão rápido chega perto.
- **Sobressinal (overshoot)**: quanto passa do alvo.
- **Tempo de acomodação**: até ficar, por exemplo, dentro de ±2%.
- **Erro em regime**: o que sobra depois que tudo assenta.

Todo ajuste de controle é uma **troca** entre esses números. Rápido demais oscila; suave demais é lento.

## Você já usou um controlador P

No exercício 04 do GEAR Lab: `w = −Kp · erro_horizontal`. E já viu o problema: Kp alto → zigue-zague. Agora vamos entender o porquê e consertar.

@@ texto 35 | P, I e D: o que cada termo faz
```
u(t) = Kp·e(t) + Ki·∫e dt + Kd·de/dt
```

## P: presente

Reage ao erro **agora**. Kp maior = mais rápido, mais sobressinal, e a partir de certo ponto **oscila**. Sozinho, costuma deixar **erro em regime**: quando o erro fica pequeno, o empurrão fica pequeno demais para vencer o atrito ou a carga.

## I: passado

Soma o erro ao longo do tempo. Mesmo um erro pequeno, se persistir, vai crescendo a integral até o comando vencê-lo. **Zera o erro em regime**. Exagerado: lento para "esquecer" e causa sobressinal grande.

## D: futuro

Olha a **taxa de variação** do erro. Se o erro está caindo rápido, o D freia antes de passar do alvo: **amortece** e reduz o sobressinal. Problema: derivar ruído de sensor amplifica o ruído. Por isso a derivada quase sempre é **filtrada**.

## Resumo do efeito ao AUMENTAR cada ganho

| | Subida | Sobressinal | Acomodação | Erro em regime |
|---|---|---|---|---|
| Kp | mais rápida | aumenta | pouco efeito | diminui |
| Ki | mais rápida | aumenta | aumenta | **elimina** |
| Kd | pouco efeito | **diminui** | diminui | nenhum |

(Tendências gerais; sistemas reais têm exceções.)

## Qual usar?

- **PI**: velocidade de motor (o mais comum na robótica).
- **PD**: posição/ângulo quando a planta já "integra" (comandar velocidade para chegar a uma posição).
- **PID**: quando precisa de tudo; drones usam PID em cascata por eixo.

@@ texto 35 | Implementação discreta (e os problemas reais)
O computador não faz contas contínuas: ele roda a cada **dt**. Uma implementação que funciona no mundo real:

```python
class PID:
    def __init__(self, kp, ki, kd, u_min, u_max, tau_d=0.02):
        self.kp, self.ki, self.kd = kp, ki, kd
        self.u_min, self.u_max, self.tau_d = u_min, u_max, tau_d
        self.integral = 0.0
        self.d_filtrada = 0.0
        self.medida_anterior = None

    def atualizar(self, setpoint, medida, dt):
        erro = setpoint - medida

        # D sobre a MEDIDA (evita o "chute" quando o setpoint muda de repente)
        # e passada por um filtro passa-baixa de 1ª ordem
        if self.medida_anterior is None:
            self.medida_anterior = medida
        d_bruta = -(medida - self.medida_anterior) / dt
        alfa = dt / (self.tau_d + dt)
        self.d_filtrada += alfa * (d_bruta - self.d_filtrada)
        self.medida_anterior = medida

        u_sem_i = self.kp * erro + self.kd * self.d_filtrada
        u = u_sem_i + self.ki * self.integral

        # saturação + anti-windup: só integra se não estiver saturado
        # (ou se integrar ajuda a sair da saturação)
        if self.u_min < u < self.u_max or (u >= self.u_max and erro < 0) or (u <= self.u_min and erro > 0):
            self.integral += erro * dt
        return max(self.u_min, min(u, self.u_max))
```

## Os três problemas que a teoria esquece

1. **Saturação**: o PWM vai até 255, não até infinito. Comando maior que isso é ignorado.
2. **Windup**: durante a saturação, a integral continua crescendo. Quando o sistema finalmente chega ao alvo, a integral gigante o empurra muito além. **Anti-windup** (acima: congelar a integral) resolve.
3. **Ruído na derivada**: derive a **medida** (não o erro) e filtre.

## dt de verdade

Meça o dt real a cada ciclo (`millis()` no Arduino, `get_clock().now()` no ROS). Assumir dt fixo quando o loop atrasa distorce I e D.

## Ângulos

Erro de rumo precisa de **wrap**: de 179° para −179° o erro é 2°, não 358°. Use `atan2(sin(e), cos(e))`.

## Frequência

O loop de controle precisa ser bem mais rápido que a dinâmica: velocidade de motor 100–1000 Hz, rumo de robô 20–50 Hz.

@@ texto 30 | Sintonia
## Método manual (o que mais se usa)

1. Zere Ki e Kd.
2. Aumente Kp até a resposta ficar rápida com um pouco de oscilação; volte para ~metade.
3. Aumente Kd até a oscilação amortecer.
4. Aumente Ki devagar até o erro em regime sumir sem sobressinal exagerado.
5. Repita com **degraus de verdade** e **gráfico**: ajuste sem gráfico é chute.

## Ziegler–Nichols (ponto de partida)

Com Ki = Kd = 0, suba Kp até a saída oscilar com amplitude constante. Anote esse **Ku** e o período **Tu**:

```
Kp = 0,6·Ku     Ki = 1,2·Ku/Tu     Kd = 0,075·Ku·Tu
```

Gera um controle agressivo; quase sempre precisa suavizar depois.

## Ferramentas

- **GEAR Lab**: publique setpoint e medida e veja no PlotJuggler/rqt_plot. Um controle de rumo (girar até θ desejado usando a odometria) é um ótimo primeiro experimento.
- **Kit real**: imprima `tempo,setpoint,medida,u` na serial e plote (Serial Plotter ou Python + matplotlib).

## Cascata

Controles aninhados: o externo (posição/rumo, mais lento) gera o setpoint do interno (velocidade da roda, mais rápido). Sintonize **de dentro para fora**. É assim nos drones (ângulo → taxa angular → motores) e em bons robôs móveis.

## Feedforward

Se você sabe aproximadamente quanto PWM dá quanta velocidade, mande isso direto (`u = kff · setpoint + PID`). O PID só corrige o resto: resposta mais rápida e menos trabalho para o I.

## Projeto da comprovação

Implemente a classe, teste com pytest (ex.: saturação respeitada, anti-windup não deixa a integral crescer saturado, erro zero em regime numa planta simulada simples) e rode 3 sintonias num experimento, com gráficos.

@@ quiz 10 | Fixação: PID
? Qual termo elimina o erro em regime permanente?
- P
* I
- D
- Nenhum

? O robô oscila em volta do rumo desejado. O que tende a ajudar?
- Aumentar Kp
* Aumentar Kd (ou reduzir Kp)
- Aumentar Ki
- Diminuir a frequência do loop

? O que é windup?
* A integral cresce enquanto o atuador está saturado e depois causa um sobressinal enorme
- O motor esquenta
- O sensor perde leituras
- O dt fica negativo

? Por que derivar a medida em vez do erro?
- É mais preciso
* Evita um pico enorme no comando quando o setpoint muda de repente
- O erro não pode ser derivado
- Para economizar memória

? Rumo atual 179°, desejado −179°. Qual é o erro correto?
- −358°
* 2° (com wrap do ângulo)
- 358°
- 0°
