---
codigo: MEC-01
titulo: Mecânica para robôs: motores, transmissão e estrutura
nivel: Principal
area: Mecânica
pontos: 40
ordem: 17
descricao: Escolher o motor certo pela conta e não pelo chute. Torque, potência, redução, tipos de motor (DC, servo, passo, brushless), transmissões, materiais, fixações e impressão 3D funcional para robótica.
criterio: Memorial de cálculo (PDF ou Markdown no repositório) dimensionando os motores de um robô definido por você (massa, velocidade, rampa e aceleração desejadas), com escolha justificada de motor e redução a partir de datasheets reais, e uma peça mecânica do robô impressa e testada (fotos + o que mudou entre versões).
---
@@ texto 30 | Torque, potência e redução
## Torque

"Força de girar": força × braço. Uma roda de raio r empurrando com força F exige torque **τ = F × r**. Unidade: N·m (datasheets às vezes usam kgf·cm: 1 kgf·cm ≈ 0,098 N·m).

## Potência

**P = τ × ω** (ω em rad/s). Rotação: rpm × 2π / 60 = rad/s.

## A curva do motor DC

Um motor DC tem uma reta torque × velocidade:

- **Em vazio**: velocidade máxima, torque zero.
- **Travado (stall)**: torque máximo, velocidade zero, **corrente máxima** (e esquentando).
- Potência máxima no meio (metade da velocidade, metade do torque).
- Eficiência máxima bem mais perto da velocidade em vazio.

**Regra prática**: opere entre 20% e 40% do torque de stall. Perto do stall o motor cozinha.

## Redução

Engrenagens com razão **N** multiplicam o torque por N (menos perdas) e dividem a velocidade por N:

```
τ_saída ≈ τ_motor × N × η          ω_saída = ω_motor / N
```

**η** (eficiência) de caixas de engrenagens plásticas baratas pode ficar em 50–70%. Motores DC giram rápido demais para roda direta; por isso os kits usam motores com caixa de redução (as amarelas, tipicamente ~1:48).

@@ texto 35 | Dimensionando o motor de um robô
Exemplo completo: robô de **3 kg**, rodas de **r = 0,05 m**, 2 motores, quer andar a **0,8 m/s**, subir rampa de **10°** e acelerar a **1 m/s²**.

## 1. Forças

- Resistência ao rolamento: F_rr = Crr × m × g ≈ 0,02 × 3 × 9,81 ≈ **0,6 N**
- Rampa: F_r = m × g × sen(10°) ≈ 3 × 9,81 × 0,174 ≈ **5,1 N**
- Aceleração: F_a = m × a = 3 × 1 = **3 N**

Pior caso (acelerando na rampa): **≈ 8,7 N** no total.

## 2. Torque por roda

τ_total = F × r = 8,7 × 0,05 ≈ 0,44 N·m → **0,22 N·m por motor** (2 motores).

Com fator de segurança de 1,5–2: **~0,4 N·m por motor**, e esse valor deve ficar longe do stall (veja a regra dos 20–40%).

## 3. Velocidade da roda

ω = v / r = 0,8 / 0,05 = 16 rad/s ≈ **153 rpm** (escolha um motor com ~200 rpm em vazio, para ter margem com carga).

## 4. Potência

P = τ × ω ≈ 0,22 × 16 ≈ **3,5 W por motor** no pior caso.

## 5. Ir ao datasheet

Procure um motor com redução que entregue ~200 rpm em vazio e que, a ~0,4 N·m, ainda esteja longe do stall e dentro da corrente que seu driver aguenta (ELE-02). Confira a tensão (6 V, 12 V) compatível com a bateria.

Faça numa planilha: muda a massa ou a rampa e tudo se recalcula. É exatamente o memorial da comprovação.

@@ texto 30 | Tipos de motor
| Motor | Controle | Bom para | Cuidado |
|---|---|---|---|
| **DC escovado + redução** | PWM + ponte H, encoder para malha fechada | rodas de robôs pequenos e médios | escovas gastam; precisa de encoder para precisão |
| **Servo de hobby** | pulso de posição | girar sensor, garras, juntas leves | pouca precisão, plástico; servo "360" não tem posição |
| **Servo inteligente** (Dynamixel, Feetech) | barramento digital, posição e torque | braços e humanoides | mais caro |
| **Passo (stepper)** | pulsos (driver A4988, TMC2209) | impressoras 3D, eixos de precisão | perde passo com carga; consome corrente mesmo parado |
| **Brushless (BLDC)** | ESC | drones, robôs rápidos, alto desempenho | precisa de ESC; baixa velocidade exige controle FOC |

## Encoder

Sem encoder o motor DC é "cego". Com ele você fecha a malha de velocidade (CTL-01) e tem odometria (MOV-03). Ao comprar, prefira motores que já vêm com encoder de quadratura.

## Backlash (folga)

Engrenagens têm folga: ao inverter o sentido, o eixo de saída "anda em vão" um pouco. Atrapalha controle de posição. Caixas planetárias e harmônicas têm menos folga (e custam mais).

@@ texto 35 | Estrutura, fixação e impressão 3D funcional
## Materiais

| Material | Prós | Contras |
|---|---|---|
| **PLA** (impressão) | fácil de imprimir, rígido | amolece ~55 °C (carro no sol!), quebradiço |
| **PETG** | mais tenaz, aguenta mais calor | fios ("stringing"), menos rígido |
| **ABS/ASA** | resistente e aguenta calor | empena, precisa de impressora fechada |
| **Nylon / com fibra (CF)** | muito resistente | difícil de imprimir, desgasta bico |
| **MDF / acrílico (corte a laser)** | placas planas rápidas | acrílico trinca em furo apertado |
| **Alumínio (perfil, chapa)** | rígido e leve | exige ferramentas |

## Imprimindo peças que aguentam

- **Orientação**: a peça é fraca **entre camadas**. Imprima de forma que o esforço não "descasque" as camadas.
- **Perímetros** (paredes) dão mais resistência que preenchimento: 3–4 paredes com 20–40% de infill é um bom começo.
- **Furos**: o furo sai menor que o desenhado. Desenhe +0,2–0,3 mm, ou fure depois com broca.
- **Porcas**: use **insertos de latão** aplicados com ferro de solda, ou bolsões para porca sextavada. Parafuso direto no plástico espana.
- **Tolerâncias de encaixe**: 0,2–0,4 mm de folga entre peças que se encaixam (teste na sua impressora com uma peça de calibração).

## Fixação

- Parafusos métricos M3 são o padrão da robótica pequena.
- Vibração solta parafuso: trava-rosca fraca (azul) ou porca com nylon (parlock).
- Eixo de motor em roda: use cubo com parafuso no chanfro (D-shaft), não só pressão.

## Iterar

A primeira versão de qualquer peça vai errar. Imprima, teste, anote, ajuste. Documente as versões (v1 quebrou aqui → v2 com nervura): é o que a comprovação pede.

@@ quiz 10 | Fixação: mecânica
? Uma redução de 1:30 com eficiência de 70% faz o torque de saída ficar:
- 30 vezes menor
* Cerca de 21 vezes maior
- 30 vezes maior, exatamente
- Igual

? Robô de 2 kg numa rampa de 30° (sen 30° = 0,5), g ≈ 10. Força só da rampa?
- 2 N
* 10 N
- 20 N
- 5 N
> F = m·g·sen θ = 2 × 10 × 0,5.

? Por que não operar o motor DC perto do stall?
* Corrente máxima e aquecimento: o motor (e o driver) sofrem e a eficiência é baixa
- Ele gira rápido demais
- O encoder para de funcionar
- O torque some

? Qual motor é mais indicado para girar uma garra até um ângulo, com pouca carga?
- Brushless com ESC
* Servo
- DC sem encoder
- Passo sem driver

? Peça em PLA vai ficar num robô exposto ao sol de verão. Risco?
- Nenhum
* Deformar: o PLA amolece por volta de 55 °C
- Ficar mais rígido
- Conduzir eletricidade
