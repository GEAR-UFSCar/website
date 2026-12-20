---
codigo: VIS-02
titulo: Detecção de objetos com YOLO, do dataset ao robô
nivel: Principal
area: Visão Computacional
pontos: 60
ordem: 14
requisito: VIS-01
descricao: Visão com deep learning aplicada: como uma CNN enxerga, rodar YOLO pronto, montar e anotar um dataset próprio, treinar, medir com mAP e colocar em tempo real no robô (o pipeline do AI Rover da GEAR). Recomendado também ter feito IA-01.
criterio: Repositório com (1) dataset próprio de pelo menos 1 classe com 200+ imagens anotadas (link do dataset ou amostra), (2) treino de um YOLO com as métricas (mAP50, mAP50-95, precisão, revocação) e matriz de confusão, (3) a detecção rodando ao vivo comandando um robô (GEAR Lab ou kit), com medição de FPS e latência ponta a ponta.
---
@@ texto 30 | Como uma rede convolucional enxerga
Na VIS-01 você escolhia filtros à mão (Gaussiano, Canny). Uma **CNN** (rede neural convolucional) **aprende** os filtros a partir de exemplos.

## Camadas

- **Convolução**: vários kernels pequenos (3×3) varrem a imagem. Cada um vira um "detector" de algo.
- **Ativação** (ReLU): deixa a rede representar coisas não lineares.
- **Pooling/stride**: reduz a resolução, aumentando o "campo de visão" de cada neurônio.

Empilhando dezenas de camadas, surge uma hierarquia: as primeiras aprendem bordas; as do meio, texturas e partes (roda, olho); as finais, objetos inteiros.

## Classificar × detectar × segmentar

| Tarefa | Responde | Saída |
|---|---|---|
| Classificação | "tem uma garrafa?" | rótulo |
| **Detecção** | "onde estão as garrafas?" | caixas + classe + confiança |
| Segmentação | "quais pixels são garrafa?" | máscara por pixel |
| Pose | "onde estão as juntas da pessoa?" | pontos-chave |

Para robôs, **detecção** costuma ser o equilíbrio certo entre informação e custo.

## YOLO

"You Only Look Once": a rede olha a imagem **uma vez** e prevê todas as caixas juntas. Rápido o bastante para tempo real. Os modelos vêm em tamanhos (n, s, m, l, x): **n** (nano) roda até em CPU; **x** é o mais preciso e pesado.

## Transfer learning

Ninguém treina do zero. Você parte de um modelo **pré-treinado** no COCO (80 classes: pessoa, garrafa, carro...) e faz **ajuste fino** com as suas imagens. Com poucas centenas de imagens já sai algo útil.

@@ texto 25 | YOLO pronto em 10 linhas
Com a biblioteca **Ultralytics** (`pip install ultralytics`):

```python
from ultralytics import YOLO

modelo = YOLO("yolo11n.pt")                # baixa o modelo nano pré-treinado
res = modelo("foto.jpg", conf=0.4)[0]      # roda numa imagem
for caixa in res.boxes:
    cls = res.names[int(caixa.cls)]
    x1, y1, x2, y2 = caixa.xyxy[0].tolist()
    print(cls, float(caixa.conf), (x1 + x2) / 2)   # classe, confiança, centro x
res.show()
```

Ao vivo: `modelo.predict(source=0, show=True)` (webcam) ou passe frames que você já leu.

## Do YOLO ao comando do robô

O AI Rover da GEAR faz exatamente isto: lê o stream da ESP32-CAM, roda `yolo11n` procurando `bottle`, pega o centro da caixa e decide esquerda/direita/centro. Repare que é o **mesmo controle P** do exercício 04 do GEAR Lab, só trocando a origem do `cx`:

```python
cx = (x1 + x2) / 2
area = (x2 - x1) * (y2 - y1) / (largura * altura)
v, w = comando_seguir((cx, cy, area), largura)    # sua função do ex04
```

## Escolhas que importam

- **Confiança mínima** (`conf`): baixa demais = alarmes falsos; alta demais = perde o alvo de longe.
- **Classe**: filtre só o que interessa (`classes=[39]` para bottle no COCO).
- **Perdeu o alvo**: não reaja ao primeiro frame sem detecção. Espere uns 150–300 ms antes de considerar perdido (o AI Rover usa isso), senão o robô "engasga".

## Licença

O Ultralytics é **AGPL-3.0**: uso acadêmico e projeto aberto, tudo certo. Produto fechado/comercial precisa de licença deles. Vale saber antes de entrar numa startup (ou numa competição com regras de código aberto).

@@ texto 35 | Dataset próprio: a parte que decide tudo
Modelo bom com dataset ruim = modelo ruim. A maior parte do trabalho real está aqui.

## Coletar

- **Do próprio robô**, na câmera e na altura dele. Foto de celular de cima não ensina a rede a ver do chão.
- **Variedade**: iluminação (manhã, noite, lâmpada), fundos, distâncias, ângulos, objeto parcialmente escondido, borrado em movimento.
- **Exemplos negativos**: imagens **sem** o objeto, para a rede aprender o que não é.
- Extrair frames de vídeo é rápido, mas frames vizinhos são quase iguais: pegue 1 a cada N.

## Anotar

Ferramentas gratuitas: **CVAT**, **Label Studio** ou **Roboflow** (plano gratuito). Regras:

- Caixa **justa** ao objeto, sempre do mesmo jeito.
- Anote **todos** os objetos da classe na imagem. Um esquecido ensina a rede a ignorar.
- Escreva um guia de anotação de uma página se mais de uma pessoa anotar.

## Formato YOLO

Uma linha por objeto, em `.txt` com o mesmo nome da imagem:

```
classe  x_centro  y_centro  largura  altura      ← tudo normalizado de 0 a 1
0       0.512     0.634     0.120    0.250
```

E um `data.yaml`:

```yaml
path: dataset
train: images/train
val: images/val
names: {0: cone_gear}
```

## Dividir sem trapacear

~80% treino, ~20% validação (e um teste separado se der). **Imagens da mesma sequência de vídeo não podem cair em conjuntos diferentes**: a validação fica artificialmente boa e o robô falha no mundo real. Separe por sessão de gravação.

@@ texto 30 | Treinar e avaliar
```python
from ultralytics import YOLO
modelo = YOLO("yolo11n.pt")
modelo.train(data="data.yaml", epochs=100, imgsz=640, batch=16, patience=20)
```

Sem GPU? O **Google Colab** gratuito resolve para datasets desse tamanho. Os resultados ficam em `runs/detect/train/`.

## Lendo as métricas

- **Precisão**: das detecções feitas, quantas estavam certas (poucos falsos positivos).
- **Revocação (recall)**: dos objetos que existiam, quantos foram achados (poucos falsos negativos).
- **IoU**: sobreposição entre a caixa prevista e a real (interseção / união).
- **mAP50**: precisão média considerando acerto com IoU ≥ 0,5. **mAP50-95**: média com IoU de 0,5 a 0,95 (exige caixa mais justa).
- **Matriz de confusão**: quais classes a rede confunde entre si.

## Curvas

Perda de treino caindo e a de validação **subindo** = **overfitting**: a rede decorou o treino. Mais dados, mais variedade, aumento de dados (*augmentation*, que o Ultralytics já faz), ou modelo menor.

## O que o robô precisa

Pense na métrica que importa para a **tarefa**. Para desviar de pessoas, revocação alta (não pode deixar de ver ninguém). Para "pegar a garrafa certa", precisão alta. Ajuste `conf` olhando a curva precisão × revocação.

## Analise os erros

Abra as imagens em que a rede errou. Quase sempre revelam algo do dataset (falta de fundo escuro, de objeto pequeno, anotação inconsistente). Corrigir o dataset rende mais que mexer em hiperparâmetro.

@@ texto 30 | Tempo real: latência, deploy e otimização
## Latência ponta a ponta

O que importa para o robô não é o FPS da rede, é o tempo entre **o mundo mudar** e **a roda reagir**:

```
captura → transmissão (Wi-Fi!) → decodificar → inferência → decisão → comando → motor
```

Meça cada etapa com timestamps. No AI Rover, o stream da ESP32-CAM pelo Wi-Fi costuma pesar mais que a própria rede.

## Truques que funcionam

- **Modelo menor** (n em vez de s) e **imgsz menor** (320 em vez de 640): muito mais rápido, um pouco menos preciso.
- **Sempre o frame mais recente**: descarte frames acumulados no buffer; processar frame velho é reagir ao passado.
- **Threads**: uma lê a câmera, outra roda a rede, outra manda comandos (arquitetura do AI Rover).
- **Throttling de comando**: não mande o mesmo comando 30 vezes por segundo para o robô.

## Exportar e acelerar

```python
modelo.export(format="onnx")        # roda com ONNX Runtime em CPU
modelo.export(format="engine")      # TensorRT em placas NVIDIA Jetson
modelo.export(format="openvino")    # CPUs Intel
```

**Quantização** (FP16, INT8) reduz tamanho e acelera, com pequena perda de precisão: meça antes e depois.

## Onde rodar

| Onde | Quando |
|---|---|
| PC/notebook pela rede | protótipo; Wi-Fi é o gargalo |
| Raspberry Pi 5 (CPU) | modelos nano, poucos FPS |
| Jetson (Orin Nano) | tempo real de verdade, embarcado |
| ESP32-S3 | só modelos minúsculos (TinyML), não YOLO comum |

## No ROS 2

Um nó assina `/camera/image_raw`, roda o modelo e publica `vision_msgs/Detection2DArray`. Outro nó decide. Separado assim, dá para trocar o detector sem mexer no controle.

@@ quiz 10 | Fixação: YOLO
? O modelo tem precisão alta e revocação baixa. O que acontece no robô?
- Vê objetos que não existem
* Quase não erra quando detecta, mas deixa de ver muitos objetos reais
- Funciona perfeitamente
- Fica lento

? Validação ótima, robô real péssimo. Causa provável?
* Frames quase iguais da mesma gravação caíram no treino e na validação, e/ou o dataset não parece com a câmera do robô
- O mAP está mal calculado
- Faltou GPU
- O modelo é grande demais

? O que significa IoU de 0,5?
- 50% de confiança
* A caixa prevista e a real se sobrepõem em metade da área da união
- Metade das imagens acertou
- Erro de 0,5 pixel

? Para reduzir a latência ponta a ponta no AI Rover, a primeira coisa a medir é:
- O número de épocas do treino
* Cada etapa do caminho (captura, Wi-Fi, inferência, comando) com timestamps
- A cor do objeto
- O tamanho do dataset

? Curva de validação subindo enquanto a de treino cai indica:
- Underfitting
* Overfitting
- Learning rate perfeito
- Dataset grande demais
