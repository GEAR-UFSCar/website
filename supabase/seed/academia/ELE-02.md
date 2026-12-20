---
codigo: ELE-02
titulo: Eletrônica de robôs: energia, motores e placas
nivel: Principal
area: Eletrônica
pontos: 40
ordem: 16
requisito: ELE-01
descricao: O que faz um robô funcionar fora da bancada: baterias e BMS, reguladores (linear e buck), drivers de motor e ruído, níveis lógicos, aterramento, proteções e a primeira placa de circuito impresso no KiCad.
criterio: Esquemático e PCB no KiCad (repositório com os arquivos e PDFs) da eletrônica de um robô simples (bateria, proteção contra inversão, regulador, driver de motor, conector para microcontrolador e sensores), com uma planilha de orçamento de corrente justificando bateria, regulador e trilhas.
---
@@ texto 30 | Baterias e orçamento de energia
## Química

| Tipo | Tensão/célula | Uso |
|---|---|---|
| Li-ion (18650) | 3,7 V nominal (4,2 cheia, ~3,0 vazia) | kits (LAFVIN), robôs médios |
| LiPo | 3,7 V nominal | drones e robôs que precisam de muita corrente |
| LiFePO4 | 3,2 V nominal | mais segura e durável, menos densa |
| NiMH (pilha AA recarregável) | 1,2 V | kits simples |

**S** = células em série: uma LiPo 3S tem 11,1 V nominal (12,6 V cheia).

## Capacidade e descarga

- **mAh**: quanto aguenta. 2200 mAh ≈ 2,2 A por 1 h.
- **C**: corrente máxima de descarga. 2200 mAh 25C → até 55 A. Drones usam isso; robôs de chão raramente.

## Orçamento de corrente (faça antes de comprar)

| Item | Corrente típica | Pico |
|---|---|---|
| 2 motores DC com redução | 2 × 250 mA | 2 × 1,2 A (travado) |
| Raspberry Pi 5 | 1–2 A em 5 V | 3+ A |
| ESP32 com Wi-Fi | 150 mA | 300+ mA |
| Servo pequeno | 100 mA | 700 mA |

Some os **picos que podem acontecer juntos** para dimensionar regulador e fios; use a **média** para estimar autonomia (com margem de ~30%).

## BMS

O **Battery Management System** protege contra sobrecarga, descarga profunda, sobrecorrente e curto, e equilibra as células. Packs de 18650 em série **precisam** de BMS. Sem ele, um curto vira incêndio.

## Medindo a bateria pelo código

Divisor de tensão na entrada analógica (ELE-01) e um alarme no firmware: abaixo do limite, o robô avisa e para. O LAFVIN faz isso.

@@ texto 30 | Reguladores e distribuição de energia
A bateria varia (12,6 V cheia → 10 V quase vazia) e os circuitos querem tensão **fixa**.

## Linear (LDO, ex.: AMS1117)

Joga a diferença fora como **calor**: P = (Vin − Vout) × I. De 12 V para 5 V a 1 A são **7 W** de calor: queima. Bom só para pouca corrente ou diferença pequena (5 V → 3,3 V para um sensor).

## Chaveado (buck, ex.: LM2596, MP1584, módulos de 5 V/3 A)

Converte com 85–95% de eficiência. É o padrão para alimentar Raspberry/Jetson a partir da bateria. Gera algum ruído de alta frequência: capacitores na saída e layout curto ajudam.

## Arquitetura de alimentação de um robô

```
Bateria ─ fusível ─ chave ─┬─ drivers de motor (tensão da bateria)
                           ├─ buck 5 V ── Raspberry / ESP32
                           └─ (LDO 3,3 V a partir do 5 V, se precisar)
GND de tudo ligado num ponto comum (estrela)
```

## Proteções que custam centavos

- **Fusível** (ou polifusível) logo depois da bateria.
- **Proteção contra inversão**: diodo em série (simples, perde ~0,7 V) ou **MOSFET P** (quase sem perda).
- **Chave geral** acessível: em competição é obrigatória, e no laboratório salva placa.

## Ruído dos motores

Motores geram picos que derrubam a tensão e **resetam o microcontrolador** no momento em que arrancam (sintoma clássico: "o robô reinicia quando acelera"). Remédios:

- Alimentação da lógica **separada** (regulador dedicado) ou bem filtrada.
- Capacitor eletrolítico grande (100–1000 µF) perto do driver.
- Capacitor cerâmico de 100 nF nos terminais do motor.
- Fios de motor curtos e trançados, longe dos sinais.

@@ texto 30 | Drivers de motor, níveis lógicos e sinais
## Escolhendo um driver

| Driver | Tecnologia | Comentário |
|---|---|---|
| L298N | bipolar | barato, **perde ~2 V** e esquenta; ok para aprender |
| TB6612FNG | MOSFET | eficiente, até ~1,2 A contínuo por canal |
| DRV8833 / DRV8871 | MOSFET | pequenos e eficientes |
| BTS7960 / VNH5019 | MOSFET de potência | motores grandes (10+ A) |
| ESC | — | motores brushless (drones, robôs rápidos) |

Dimensione pela **corrente de pico (motor travado)**, não pela nominal.

## Frequência de PWM

O PWM padrão do Arduino (~490 Hz) faz o motor "chiar" e dá torque irregular em baixa velocidade. Drivers MOSFET aceitam 20 kHz (acima do audível). Na ESP32, a função `ledc` configura frequência e resolução.

## Níveis lógicos

- Sinal de **3,3 V** entrando em placa de 5 V: muitas vezes funciona (lê como HIGH), mas confira o datasheet (VIH).
- Sinal de **5 V** entrando em 3,3 V (ESP32, Raspberry): **queima**. Use divisor (para sinais lentos) ou conversor de nível bidirecional (I2C).

## Pull-up, pull-down e desacoplamento

- Toda entrada precisa de estado definido (pull-up/down, EMB-01).
- Todo chip precisa de **100 nF entre VCC e GND, colado no pino**: absorve os picos de corrente da própria lógica. Esquecer isso gera falhas aleatórias difíceis de achar.

## Aterramento

GND não é "zero ideal": corrente grande passando num fio de GND fino cria tensão nele. Se o GND do motor e o do sensor dividem o mesmo trecho de fio, o sensor "vê" o motor. Ligação em **estrela** (cada bloco com seu fio até um ponto comum) e trilhas de GND largas resolvem.

@@ texto 35 | Primeira PCB no KiCad
Protoboard e jumper soltam com a vibração do robô. Para algo que vai para competição, faça uma **placa de circuito impresso**. O **KiCad** é gratuito e profissional.

## Fluxo

1. **Esquemático**: componentes e ligações lógicas. Use símbolos de bibliotecas (e de fabricantes).
2. **ERC** (Electrical Rules Check): pega pino solto, saída ligada em saída.
3. **Footprints**: o "desenho no cobre" de cada componente (furo passante é mais fácil de soldar na mão que SMD pequeno).
4. **Layout**: posicionar componentes e desenhar trilhas.
5. **DRC** (Design Rules Check) com as regras do fabricante.
6. **Gerbers**: arquivos que o fabricante usa.

## Regras de layout para robô

- **Largura de trilha pela corrente**: use uma calculadora (o KiCad tem). Na prática, para 2–3 A em cobre de 1 oz, trilhas de ~1–1,5 mm ou mais; para sinais, 0,25 mm basta.
- Separe a região de **potência** (bateria, driver, motores) da de **sinal**.
- Plano de GND (camada inteira de cobre ligada ao GND) na placa de 2 camadas.
- Capacitor de desacoplamento **colado** em cada chip.
- **Conectores com trava** (JST-XH, bornes) e polarizados: nada de conector que encaixa invertido.
- Furos de fixação e serigrafia clara (nome de cada conector e a polaridade).

## Fabricação

Fabricantes chineses fazem 5 placas de 2 camadas por poucos dólares + frete (prazo de 2 a 4 semanas). Planeje a encomenda junto com o pedido de compras da GEAR. Para um protótipo rápido, **placa perfurada** soldada à mão também é válida.

## Para ir além

Documentação e tutoriais oficiais em kicad.org (seção "Getting Started").

@@ quiz 10 | Fixação: eletrônica de robôs
? Regulador linear de 12 V para 5 V fornecendo 1 A dissipa quanto?
- 1 W
- 5 W
* 7 W
- 12 W
> P = (12 − 5) × 1 = 7 W de calor.

? O robô reinicia quando os motores arrancam. Causa mais provável?
- Bug no código
* Queda de tensão/ruído dos motores na alimentação da lógica
- Wi-Fi fraco
- Bateria cheia demais

? Uma LiPo 3S totalmente carregada tem aproximadamente:
- 3,7 V
- 11,1 V
* 12,6 V
- 14,8 V

? Para que serve o capacitor de 100 nF colado no pino de alimentação de um chip?
* Desacoplamento: absorve os picos de corrente locais e estabiliza a alimentação
- Aumentar a tensão
- Proteger contra inversão
- Medir a corrente

? Ao escolher um driver de motor, qual corrente usar como referência?
- A corrente média em vazio
* A corrente de pico com o motor travado
- A corrente da bateria
- 20 mA
