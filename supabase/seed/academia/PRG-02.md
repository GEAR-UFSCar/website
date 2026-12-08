---
codigo: PRG-02
titulo: Python para robótica
nivel: Fundamental
area: Programação
pontos: 30
ordem: 11
requisito: PRG-01
descricao: A linguagem que a GEAR usa para ROS 2, visão computacional e IA. Do primeiro print até classes, numpy e testes automáticos, sempre com exemplos de robô.
criterio: Link de um repositório com o módulo `robo_util.py` pedido na última lição (funções de conversão, classe FiltroMedia e cálculo de distância com numpy), testes com pytest passando e README mostrando como rodar.
---
@@ texto 30 | O básico: variáveis, tipos e decisões
Python foi escolhido pela robótica por um motivo simples: você escreve pouco e lê fácil. Abra um terminal, digite `python3` e teste tudo aqui (ou use um notebook no GEAR Lab).

## Variáveis e tipos

```python
velocidade = 0.15          # float (m/s)
rodas = 2                  # int
nome = "gear_rover"        # str
ligado = True              # bool
leituras = [0.42, 0.40, 0.38]            # list: ordenada, muda
config = {"kp": 1.2, "v_max": 0.5}       # dict: chave → valor
posicao = (1.0, 2.0)                     # tuple: não muda
```

Python descobre o tipo sozinho. `type(velocidade)` mostra qual é.

## Contas e f-strings

```python
distancia = 0.38
print(f"Obstáculo a {distancia * 100:.0f} cm")   # Obstáculo a 38 cm
7 // 2   # 3 (divisão inteira)     7 % 2   # 1 (resto)     2 ** 10  # 1024
```

## Decisões

```python
if distancia < 0.30:
    acao = "girar"
elif distancia < 0.60:
    acao = "desacelerar"
else:
    acao = "avançar"
```

**A indentação (os 4 espaços) é obrigatória**: é ela que diz o que está dentro do `if`. Misturar tab e espaço é o erro nº 1 de quem começa.

## Repetição

```python
for d in leituras:
    print(d)

for i in range(5):        # 0, 1, 2, 3, 4
    print("passo", i)

while bateria > 20:
    bateria -= 1
```

## Listas e dicionários no dia a dia

```python
leituras.append(0.35)        # adiciona
leituras[-1]                 # último
leituras[1:3]                # fatia: índices 1 e 2
len(leituras), min(leituras), sum(leituras) / len(leituras)
config["kp"] = 2.0           # muda valor
validas = [d for d in leituras if d > 0.02]   # list comprehension: filtra
```

## Pratique

Escreva um programa que recebe a lista `[0.5, 0.02, 0.31, 4.5, 0.28]` (leituras de um ultrassom de alcance 0,02 a 4 m), descarta as inválidas (fora do alcance) e imprime a menor válida e quantas foram descartadas.

@@ texto 30 | Funções, módulos e erros
## Funções: dar nome a um pedaço de lógica

```python
def cm_para_m(cm: float) -> float:
    """Converte centímetros para metros."""
    return cm / 100

def limitar(valor, minimo, maximo):
    return max(minimo, min(valor, maximo))

limitar(0.9, 0.0, 0.5)   # 0.5: nunca mandar o motor acima do limite
```

Os `: float` e `-> float` são **dicas de tipo**: o Python não obriga, mas o editor usa para te avisar de erros. Use.

Argumentos com valor padrão e por nome:

```python
def mover(v, w=0.0, duracao=1.0): ...
mover(0.2, duracao=3)
```

## Uma função, uma tarefa

A regra de ouro (que você vai ver nos exercícios do GEAR Lab): **separe a lógica da "encanação"**. A função `decidir(distancia)` não deve saber de ROS, de serial ou de tela. Ela recebe números e devolve números. Assim você testa sem robô.

## Módulos e import

Todo arquivo `.py` é um módulo:

```python
# robo_util.py
def cm_para_m(cm): return cm / 100

# main.py
from robo_util import cm_para_m
import math
math.pi, math.atan2(1, 1)
```

O truque do `if __name__ == "__main__":` faz um trecho só rodar quando você executa o arquivo diretamente, e não quando ele é importado.

## Erros: ler, entender, tratar

Quando dá erro, Python mostra o **traceback**. Leia **de baixo para cima**: a última linha diz o que aconteceu (`ZeroDivisionError`, `KeyError: 'kp'`...), as de cima dizem onde.

```python
try:
    valor = float(texto_da_serial)
except ValueError:
    valor = None          # chegou lixo pela serial: ignora essa leitura
```

Trate só o erro que você **sabe resolver**. `except:` pegando tudo esconde bugs.

## Arquivos

```python
with open("log.csv", "a") as f:
    f.write(f"{tempo},{distancia}\n")
```

O `with` garante que o arquivo fecha, mesmo se der erro no meio.

@@ texto 30 | Classes: modelando o robô
Classe é um molde que junta **dados** (atributos) e **comportamentos** (métodos). Todo nó ROS 2 em Python é uma classe, então vale entender bem.

```python
class Motor:
    def __init__(self, nome: str, v_max: float = 1.0):
        self.nome = nome          # atributos: o estado do objeto
        self.v_max = v_max
        self.velocidade = 0.0

    def definir(self, v: float):
        self.velocidade = max(-self.v_max, min(v, self.v_max))

    def __repr__(self):
        return f"Motor({self.nome}, v={self.velocidade:.2f})"

esq = Motor("esquerdo", v_max=0.5)
esq.definir(0.8)
print(esq)          # Motor(esquerdo, v=0.50)
```

- `__init__` roda quando o objeto nasce.
- `self` é "este objeto". Todo método recebe ele primeiro.

## Um exemplo que você vai usar: filtro de média móvel

Sensores mentem um pouco a cada leitura (ruído). Uma média das últimas N leituras suaviza:

```python
from collections import deque

class FiltroMedia:
    def __init__(self, n: int = 5):
        self.janela = deque(maxlen=n)   # guarda só as N últimas

    def atualizar(self, valor: float) -> float:
        self.janela.append(valor)
        return sum(self.janela) / len(self.janela)
```

## Herança: o padrão do ROS 2

```python
from rclpy.node import Node

class MeuNo(Node):                 # MeuNo "é um" Node
    def __init__(self):
        super().__init__("meu_no") # chama o __init__ do Node
```

Você herda tudo que o `Node` sabe fazer (criar publishers, timers...) e só escreve o que é seu. É exatamente o que aparece no exercício 01 do GEAR Lab.

## Dataclass: classe só de dados

```python
from dataclasses import dataclass

@dataclass
class Pose:
    x: float
    y: float
    theta: float = 0.0
```

Gera `__init__` e `__repr__` sozinho.

@@ texto 30 | numpy: contas com muitos números de uma vez
Imagem de câmera, leitura de lidar e pesos de rede neural são **arrays de números**. Fazer `for` em cada número é lento; o **numpy** faz a conta no array inteiro, em C, centenas de vezes mais rápido.

```python
import numpy as np

leituras = np.array([0.5, 0.02, 0.31, 4.5, 0.28])
leituras * 100                          # todas em cm, sem for
validas = leituras[(leituras >= 0.02) & (leituras <= 4.0)]   # filtro por máscara
validas.min(), validas.mean(), validas.std()
```

## Formas (shape) e eixos

```python
img = np.zeros((240, 320, 3), dtype=np.uint8)   # altura × largura × canais (imagem)
img.shape          # (240, 320, 3)
img[100, 50]       # pixel da linha 100, coluna 50
img[:, :, 2]       # só o canal 2
img[0:120, :]      # metade de cima
```

Imagem no OpenCV é **linha primeiro** (y), depois coluna (x). Confundir isso é bug clássico.

## Álgebra útil em robótica

```python
p = np.array([1.0, 2.0])
alvo = np.array([4.0, 6.0])
np.linalg.norm(alvo - p)          # distância: 5.0
np.arctan2(*(alvo - p)[::-1])     # ângulo até o alvo (rad)

theta = np.pi / 2
R = np.array([[np.cos(theta), -np.sin(theta)],
              [np.sin(theta),  np.cos(theta)]])
R @ p                              # gira o ponto 90°  (@ = multiplicação de matrizes)
```

## Criando arrays

`np.zeros`, `np.ones`, `np.arange(0, 1, 0.1)`, `np.linspace(0, 2*np.pi, 100)`. E para gráficos, `matplotlib`:

```python
import matplotlib.pyplot as plt
t = np.linspace(0, 5, 200)
plt.plot(t, np.exp(-t) * np.cos(4 * t)); plt.xlabel("t (s)"); plt.show()
```

## Para ir além

- Tutorial oficial do numpy para iniciantes: numpy.org/doc/stable/user/absolute_beginners.html
- Tutorial oficial de Python em português: docs.python.org/pt-br/3/tutorial

@@ texto 35 | Ambiente, bibliotecas e testes automáticos
## Ambiente virtual: cada projeto com suas bibliotecas

```bash
python3 -m venv .venv          # cria
source .venv/bin/activate      # ativa (o prompt ganha "(.venv)")
pip install numpy pytest       # instala SÓ aqui
pip freeze > requirements.txt  # registra versões para os outros
```

Ponha `.venv/` no `.gitignore`. Quem clonar roda `pip install -r requirements.txt`.

> No ROS 2 as dependências vêm de outro jeito (pacotes `apt` e `rosdep`), e o próprio Ubuntu 24.04 bloqueia `pip install` fora de um venv. Por isso: venv para projetos Python soltos, `apt`/`rosdep` dentro do ROS.

## Testes: o robô não pode ser o seu depurador

Testar no robô é caro: bateria, tempo, risco de bater. Teste a **lógica** antes, com o `pytest`. É exatamente como o corretor do GEAR Lab funciona.

```python
# test_robo_util.py
import pytest
from robo_util import limitar, FiltroMedia

def test_limitar_corta_acima_do_maximo():
    assert limitar(0.9, 0.0, 0.5) == 0.5

def test_filtro_media_suaviza():
    f = FiltroMedia(n=3)
    f.atualizar(1.0); f.atualizar(2.0)
    assert f.atualizar(3.0) == pytest.approx(2.0)
```

Rode `pytest -q`. Cada função que começa com `test_` é um teste. Use `pytest.approx` para comparar floats (0,1 + 0,2 não é exatamente 0,3 no computador!).

## Estilo

- Nomes claros: `distancia_obstaculo`, não `d2`.
- Siga a PEP 8 (o padrão de estilo do Python). Uma ferramenta como o `ruff` aponta e corrige sozinha: `pip install ruff && ruff check .`

## Projeto da comprovação: `robo_util.py`

Crie um repositório com:

1. `cm_para_m(cm)` e `graus_para_rad(g)`.
2. `limitar(valor, minimo, maximo)`.
3. Classe `FiltroMedia(n)` com `atualizar(valor) -> media`.
4. `distancia(p, q)` usando numpy (pontos 2D).
5. `menor_valida(leituras, minimo, maximo)` que devolve a menor leitura válida ou `None`.
6. Um `test_robo_util.py` com pelo menos um teste por função, todos passando.
7. README com "como instalar e rodar os testes".

Mande o link na comprovação. A revisão vai clonar e rodar `pytest`.

@@ quiz 10 | Fixação: Python
? O que `[d for d in leituras if d > 0.02]` faz?
- Ordena as leituras
* Cria uma lista nova só com as leituras maiores que 0,02
- Apaga as leituras menores que 0,02 da lista original
- Dá erro de sintaxe

? Por que separar `decidir(distancia)` do código que lê o sensor e manda o comando?
- Porque Python não deixa uma função fazer duas coisas
* Para testar a lógica sem robô e reaproveitá-la (simulador, robô real, outro sensor)
- Para o código rodar mais rápido
- Não há motivo, é só estilo

? Numa imagem numpy `img` com shape (240, 320, 3), o que é `img[10, 200]`?
* O pixel da linha 10, coluna 200 (os 3 canais)
- O pixel da coluna 10, linha 200
- Os valores do canal 10
- Erro: índice fora da imagem
> Linha (y) primeiro, coluna (x) depois.

? Por que `assert 0.1 + 0.2 == 0.3` falha e como testar isso?
- É um bug do Python; não dá para testar
* Floats têm erro de arredondamento; use pytest.approx
- Precisa converter para int
- Basta usar `is` em vez de `==`

? Num nó ROS 2, o que `super().__init__("meu_no")` faz?
- Cria um novo processo
* Chama o construtor da classe Node, de quem a sua classe herda
- Importa o ROS
- Publica uma mensagem
