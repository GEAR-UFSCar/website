---
codigo: ELE-01
titulo: Eletrônica do zero
nivel: Fundamental
area: Eletrônica
pontos: 20
ordem: 12
descricao: Tensão, corrente, Lei de Ohm, os componentes que aparecem em todo robô, multímetro, protoboard e, principalmente, como não queimar nada (nem ninguém). Não precisa saber nada antes.
criterio: Foto ou vídeo de um circuito na protoboard com LED e botão (com resistor calculado), mais um texto curto com o cálculo do resistor e duas medições feitas com multímetro (tensão no LED e corrente do circuito), comparadas com o valor teórico.
---
@@ texto 25 | Tensão, corrente e resistência
Eletrônica parece mágica até você ter a analogia certa. A clássica é a **água num cano**:

| Grandeza | Símbolo | Unidade | Na analogia |
|---|---|---|---|
| Tensão | V | volt (V) | a pressão que empurra a água |
| Corrente | I | ampère (A) | quanta água passa por segundo |
| Resistência | R | ohm (Ω) | o quanto o cano é estreito |

## Lei de Ohm: a única fórmula que você vai usar todo dia

**V = R × I**  (e daí: I = V / R, R = V / I)

Exemplo: um resistor de 220 Ω ligado em 5 V deixa passar I = 5 / 220 ≈ 0,023 A = **23 mA**.

## Potência: o que esquenta (e queima)

**P = V × I**. Um motor que puxa 2 A em 6 V consome 12 W. Componentes têm potência máxima: o resistor comum de protoboard aguenta **0,25 W**. Passou disso, esquenta, fede e queima.

## Circuito precisa ser fechado

A corrente sai do **+** da fonte, passa pelos componentes e volta pelo **−** (o GND, terra). Sem caminho de volta, não passa nada. E **todos os GNDs de um robô precisam estar ligados juntos** (bateria, Arduino, driver do motor, sensor). Esquecer isso é a causa nº 1 de "o sensor dá leituras malucas".

## Série e paralelo

- **Série** (um atrás do outro): resistências somam; a corrente é a mesma em todos.
- **Paralelo** (lado a lado): a tensão é a mesma em todos; as correntes se dividem.

## Divisor de tensão

Dois resistores em série dividem a tensão: **Vsaída = Vin × R2 / (R1 + R2)**. Serve, por exemplo, para medir a tensão de uma bateria de 7,4 V com uma entrada de Arduino que só aguenta 5 V. O LAFVIN faz isso para medir a bateria.

## Contínua × alternada

Robôs usam **corrente contínua (DC)**: baterias e fontes. A tomada é alternada (AC, 127/220 V) e **perigosa**: na GEAR, ninguém mexe em circuito ligado na tomada.

@@ texto 30 | Os componentes de todo robô
## Resistor
Limita corrente. O valor vem nas faixas coloridas (ou meça com o multímetro, que é mais fácil). Valores comuns: 220 Ω, 1 kΩ, 10 kΩ.

## LED
Diodo que acende. Tem **polaridade**: a perna longa é o + (ânodo). Precisa **sempre** de resistor em série, senão puxa corrente demais e queima. Cálculo:

**R = (Vfonte − VLED) / I**. Com 5 V, LED vermelho (~2 V) e 15 mA: R = (5 − 2) / 0,015 = 200 Ω → use **220 Ω** (o valor comercial acima mais próximo).

## Diodo
Deixa a corrente passar num sentido só. Usado para proteger contra bateria ligada invertida e no "diodo de roda livre" de motores e relés.

## Capacitor
Um "reservatório" pequeno de energia. Estabiliza a alimentação perto de chips (capacitor de desacoplamento, 100 nF) e segura picos quando o motor liga. Os **eletrolíticos têm polaridade** e explodem se invertidos.

## Transistor como chave
Um pino do Arduino aguenta ~20 mA, e um motor precisa de centenas de mA a alguns A. O transistor (ou MOSFET) é uma **chave controlada**: corrente pequena no controle liga uma corrente grande na carga.

## Ponte H (driver de motor)
Quatro chaves que permitem girar o motor **nos dois sentidos** e controlar velocidade por PWM. O LAFVIN e o OSOYOO usam drivers prontos (como TB6612 ou L298N). Você vê isso na MOV-01.

## Sensores comuns na GEAR
- **HC-SR04**: ultrassom, mede distância (2 cm a 4 m).
- **Sensores de linha** (infravermelho): enxergam o chão claro/escuro.
- **IMU** (acelerômetro + giroscópio): inclinação e rotação.
- **Encoder**: conta voltas da roda.

## Regulador de tensão
Transforma a tensão da bateria numa tensão fixa e estável (5 V, 3,3 V) para a eletrônica. Mais na ELE-02.

@@ texto 30 | Protoboard e multímetro na prática
## Protoboard

A placa branca cheia de furos onde você monta circuito **sem solda**.

- As **linhas longas das bordas** (marcadas + e −) são ligadas no comprimento: use para alimentação.
- No meio, cada **coluna de 5 furos** é ligada entre si; o vão central separa os dois lados (é onde o chip encaixa).
- Erro clássico: as duas pernas de um componente na mesma coluna de 5 = curto, ele não faz nada.

## Multímetro: o instrumento que mais resolve problema

**Medir tensão (V⎓)**: ponta preta no COM, vermelha no V. Mede **em paralelo**: encoste nos dois pontos com o circuito ligado.

**Medir corrente (A)**: mude a ponta vermelha para o borne de A ou mA e meça **em série**: você abre o circuito e o multímetro vira parte dele. ⚠️ Medir corrente com as pontas encostadas direto na bateria é um curto: queima o fusível do multímetro (ou pior).

**Medir resistência (Ω)**: com o circuito **desligado**.

**Continuidade (o bip)**: apita se dois pontos estão ligados. É a função mais usada para achar fio rompido e solda fria.

## Rotina de diagnóstico ("o robô não liga")

1. Bateria carregada? Meça a tensão.
2. Chega tensão no Arduino/driver? Meça no pino de alimentação.
3. GND comum? Continuidade entre os GNDs.
4. Fio solto? Continuidade fio a fio.

Medir antes de trocar peça economiza tempo e dinheiro.

## Pratique (é a comprovação)

Monte na protoboard: 5 V → botão → resistor → LED → GND.

1. Calcule o resistor para ~15 mA.
2. Meça a tensão no LED aceso.
3. Meça a corrente (multímetro em série).
4. Compare com o teórico e explique a diferença (dica: o resistor tem tolerância e a fonte nem sempre dá 5,00 V).

Peça os componentes e o multímetro pelo inventário da GEAR no site (empréstimo).

@@ texto 20 | Segurança: baterias, curto e ESD
Isso não é burocracia: é o que impede incêndio no laboratório.

## Baterias de lítio (Li-ion 18650 e LiPo)

Elas guardam **muita** energia num espaço pequeno. Em curto, entregam dezenas de ampères: esquenta fio, derrete plástico, pode pegar fogo.

- **Nunca** deixe as pontas de uma bateria ou dos fios dela soltas e próximas.
- **Nunca** carregue sem supervisão nem com carregador que não seja o certo.
- Bateria **estufada**, amassada ou quente demais: pare de usar e avise a diretoria. Não fure, não jogue no lixo comum.
- Descarregar abaixo de ~3,0 V por célula estraga a bateria. Desligue o robô ao terminar.
- Guarde e carregue LiPo em **saco antichamas**.

## Curto-circuito

Curto é quando a corrente acha um caminho sem resistência (fio + encostando no −). Antes de ligar qualquer circuito novo:

1. Confira a polaridade (vermelho = +, preto = −).
2. Teste continuidade entre + e − da alimentação: **não pode apitar**.
3. Ligue e observe por alguns segundos: cheiro, calor ou fumaça = desliga na hora.

## Eletricidade estática (ESD)

Chips podem morrer com uma faísca que você nem sente. Toque numa parte metálica aterrada antes de pegar placas e segure-as pelas bordas.

## Solda (quando chegar lá)

Ferro a ~350 °C. Local ventilado, suporte do ferro sempre, óculos, e **lave as mãos** depois (estanho com chumbo).

## Regra da GEAR

Na dúvida, **não ligue**. Peça para alguém da formação Principal ou Avançada olhar. Ninguém vai rir de você por perguntar; muita gente já queimou placa por não perguntar.

@@ quiz 10 | Fixação: eletrônica
? Um LED (2 V) vai ser alimentado com 5 V a 15 mA. Qual resistor?
- 33 Ω
* 200 Ω (use 220 Ω)
- 2 kΩ
- Não precisa de resistor
> R = (5 − 2) / 0,015 = 200 Ω.

? Como se mede corrente com multímetro?
- Em paralelo, encostando nos dois lados do componente
* Em série: abrindo o circuito e colocando o multímetro no caminho
- Com o circuito desligado
- No modo de continuidade

? O sensor dá leituras malucas e o Arduino é alimentado por uma bateria diferente da do sensor. Primeiro suspeito?
* Falta de GND comum entre as partes
- O sensor está com defeito
- O código está errado
- A bateria é forte demais

? Por que não ligar um motor direto num pino do Arduino?
- Porque o motor é de corrente alternada
* O pino fornece ~20 mA e o motor precisa de muito mais; precisa de transistor ou driver
- Porque o motor não tem polaridade
- Pode ligar, só fica mais lento

? Uma LiPo está estufada. O que fazer?
- Usar até o fim da carga e depois descartar
- Furar para tirar o ar
* Parar de usar, isolar em local seguro e avisar a diretoria
- Colocar na geladeira
