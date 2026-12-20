---
codigo: VIS-01
titulo: Visão computacional com OpenCV
nivel: Principal
area: Visão Computacional
pontos: 40
ordem: 13
requisito: PRG-02
descricao: Visão clássica, que roda em qualquer computador e é a base para entender a visão com IA: imagem como matriz, espaços de cor, filtros, bordas, morfologia, contornos, marcadores ArUco e calibração de câmera.
criterio: Repositório com um nó ROS 2 (ou script) que detecta e segue um objeto ou marcador ArUco numa câmera (GEAR Lab ou webcam), publicando a posição do alvo; inclui a calibração da sua câmera (matriz K e distorção, com o erro de reprojeção) e vídeo mostrando a detecção com as etapas intermediárias (máscara, contornos).
---
@@ texto 30 | Imagem é uma matriz
Para o computador, uma imagem colorida é um array numpy de **altura × largura × 3**, com valores de 0 a 255.

```python
import cv2
img = cv2.imread("foto.jpg")          # BGR! (não RGB)
img.shape                              # (480, 640, 3)
b, g, r = img[100, 200]                # pixel linha 100, coluna 200
cinza = cv2.cvtColor(img, cv2.COLOR_BGR2GRAY)
```

O OpenCV usa **BGR** por razões históricas. Mostrar com matplotlib (que espera RGB) deixa tudo azulado: converta com `COLOR_BGR2RGB`.

## Espaços de cor

- **BGR/RGB**: como a câmera entrega. Ruim para segmentar por cor (muda com a luz).
- **HSV**: matiz, saturação, valor. Bom para segmentar por cor (GEAR Lab ex04).
- **Lab**: perceptualmente uniforme; bom para comparar cores.
- **Cinza**: quando a cor não importa (bordas, features, ArUco). Um terço dos dados, mais rápido.

## Câmera ao vivo

```python
cap = cv2.VideoCapture(0)               # webcam
while True:
    ok, frame = cap.read()
    if not ok: break
    cv2.imshow("camera", frame)
    if cv2.waitKey(1) & 0xFF == ord("q"): break
```

No ROS, a imagem chega como `sensor_msgs/Image` e vira numpy com o `cv_bridge` (como no ex04 do GEAR Lab). Para a ESP32-CAM do AI Rover, o stream MJPEG é lido por HTTP.

## Resolução × velocidade

Processar 1920×1080 custa ~27× mais que 320×240. Para controlar um robô, **320×240 a 30 fps** costuma valer mais que 1080p a 3 fps. Reduza com `cv2.resize` antes de processar.

@@ texto 35 | Filtros, bordas e morfologia
## Suavização (tirar ruído)

```python
borrada = cv2.GaussianBlur(img, (5, 5), 0)    # ruído geral
mediana = cv2.medianBlur(img, 5)              # ruído "sal e pimenta"
```

Um filtro é uma **convolução**: uma janela (kernel) passa pela imagem fazendo uma média ponderada. Guarde essa ideia: é exatamente o que uma rede neural convolucional aprende sozinha (VIS-02).

## Limiarização (threshold)

```python
_, bin_ = cv2.threshold(cinza, 0, 255, cv2.THRESH_BINARY + cv2.THRESH_OTSU)   # limiar automático
adapt = cv2.adaptiveThreshold(cinza, 255, cv2.ADAPTIVE_THRESH_GAUSSIAN_C, cv2.THRESH_BINARY, 31, 5)
mask = cv2.inRange(hsv, (5, 120, 120), (22, 255, 255))   # por faixa de cor
```

O adaptativo lida com **iluminação desigual** (sombra numa parte da pista): é o que salva seguidor de linha por câmera.

## Bordas

```python
bordas = cv2.Canny(cinza, 50, 150)
```

Canny acha onde a intensidade muda bruscamente. Com `cv2.HoughLinesP` você extrai **linhas retas** das bordas: faixas de pista, quinas de parede.

## Morfologia: limpar a máscara

```python
k = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (5, 5))
limpa = cv2.morphologyEx(mask, cv2.MORPH_OPEN, k)     # remove pontinhos soltos
limpa = cv2.morphologyEx(limpa, cv2.MORPH_CLOSE, k)   # fecha buracos
```

- **Erosão** encolhe as regiões brancas; **dilatação** expande.
- **Abertura** (erode → dilata) tira ruído pequeno; **fechamento** (dilata → erode) tapa buracos.

## Ajuste ao vivo

Faça sliders com `cv2.createTrackbar` para os limiares HSV e veja a máscara mudar em tempo real. Economiza horas de tentativa e erro.

@@ texto 30 | Contornos, blobs e features
## Contornos: de pixels a objetos

```python
contornos, _ = cv2.findContours(limpa, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
for c in contornos:
    area = cv2.contourArea(c)
    if area < 200: continue                          # ignora ruído
    x, y, w, h = cv2.boundingRect(c)
    M = cv2.moments(c); cx, cy = M["m10"]/M["m00"], M["m01"]/M["m00"]
    (xc, yc), raio = cv2.minEnclosingCircle(c)
    circularidade = 4 * 3.1416 * area / cv2.arcLength(c, True) ** 2   # 1 = círculo perfeito
```

Melhor que o centroide da máscara inteira do ex04: você separa **vários objetos**, filtra por tamanho e forma (é uma bola? um cone?) e escolhe o maior.

## Features: pontos reconhecíveis

Detectores como **ORB** (rápido e livre) acham cantos e descrevem a vizinhança de cada um. Comparando descritores entre duas imagens, você:

- reconhece um objeto conhecido de qualquer ângulo;
- mede o movimento da câmera entre frames (**odometria visual**, base do SLAM visual).

```python
orb = cv2.ORB_create(500)
kp1, d1 = orb.detectAndCompute(img1, None)
kp2, d2 = orb.detectAndCompute(img2, None)
pares = cv2.BFMatcher(cv2.NORM_HAMMING, crossCheck=True).match(d1, d2)
```

## Quando a visão clássica basta (e quando não)

Basta: ambiente controlado, alvo com cor/forma marcante, marcadores. Não basta: "detecte pessoas", "ache qualquer garrafa" em cenário variado. Aí entra o deep learning (VIS-02).

@@ texto 35 | ArUco e calibração: medir o mundo com a câmera
## Marcadores ArUco

Quadrados preto-e-branco com um código. O OpenCV acha, identifica (ID) e calcula a **pose 3D** do marcador em relação à câmera. Muito usados em competição (inclusive de drones, para pouso) e para marcar posições no laboratório.

```python
dic = cv2.aruco.getPredefinedDictionary(cv2.aruco.DICT_4X4_50)
det = cv2.aruco.ArucoDetector(dic, cv2.aruco.DetectorParameters())
cantos, ids, _ = det.detectMarkers(cinza)
cv2.aruco.drawDetectedMarkers(img, cantos, ids)
```

Gere e imprima marcadores com `cv2.aruco.generateImageMarker(dic, id, 200)`. A API do ArUco mudou na versão 4.7 do OpenCV: tutoriais antigos usam funções que não existem mais.

## Modelo de câmera (pinhole)

Um ponto 3D (X, Y, Z) no frame da câmera cai no pixel:

```
u = fx · X/Z + cx        v = fy · Y/Z + cy
```

A **matriz intrínseca K** guarda fx, fy (distância focal em pixels) e cx, cy (centro óptico). As lentes ainda **distorcem** (retas viram curvas nas bordas): coeficientes de distorção.

## Calibração

Fotografe um tabuleiro de xadrez impresso em 15–25 posições diferentes (perto, longe, inclinado, nos cantos da imagem):

```python
ok, cantos = cv2.findChessboardCorners(cinza, (9, 6))
# ...junte pontos 3D (grade conhecida) e 2D (cantos achados) de todas as fotos...
erro, K, dist, rvecs, tvecs = cv2.calibrateCamera(obj_pts, img_pts, cinza.shape[::-1], None, None)
```

**Erro de reprojeção** abaixo de ~0,5 px é uma boa calibração. No ROS existe o pacote `camera_calibration` com interface pronta.

## O que a calibração destrava

- Pose de ArUco em metros (`cv2.solvePnP`).
- Converter pixel em direção real: "o alvo está 12° à esquerda".
- Estéreo, SLAM visual e medir distância com câmera.

@@ quiz 10 | Fixação: OpenCV
? Você mostrou uma imagem do OpenCV com matplotlib e ficou tudo azulado. Por quê?
* O OpenCV usa BGR e o matplotlib espera RGB
- A câmera está com defeito
- Faltou normalizar para 0–1
- O arquivo é JPEG

? Para tirar pontinhos brancos soltos de uma máscara, qual operação?
* Abertura (erosão seguida de dilatação)
- Fechamento
- Canny
- Threshold de Otsu

? Iluminação desigual estraga a limiarização da pista. Melhor opção?
- Threshold global fixo
* Threshold adaptativo
- Aumentar a resolução
- Converter para BGR

? O que a matriz intrínseca K contém?
- A posição da câmera no robô
* Distância focal em pixels e centro óptico
- As cores médias da imagem
- Os IDs dos marcadores

? Calibração com erro de reprojeção de 3 px. O que fazer?
- Está ótima
* Refazer com mais fotos e mais variadas (ângulos, distâncias, cantos da imagem)
- Aumentar o brilho da tela
- Ignorar a distorção
