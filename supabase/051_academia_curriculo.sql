-- =============================================================================
-- GEAR — Academia: currículo do zero ao avançado (GERADO — não edite à mão)
-- Rodar no SQL Editor, DEPOIS de 050_duas_etapas.sql. Pode rodar mais de uma
-- vez. Não apaga nem muda dado que já existe.
--
-- Gerado por scripts/gerar-sql-academia.mjs a partir de supabase/seed/academia/.
-- 26 competências (7 Fundamental, 12 Principal, 7 Avançada), 136 lições (26 quizzes).
--
--   1. Área "Programação" entra no CHECK de modulos.area (Linux, Git, Python).
--   2. Carga das competências e lições. SÓ INSERE o que falta: competência pelo
--      código, lição pelo título dentro da competência. Correção feita pelo
--      site sobrevive a reaplicar; lição feita por membro nunca é apagada.
--   3. "Recomendado antes" só onde ninguém escolheu outro pelo site.
--
-- Os 9 módulos antigos (sem código) continuam como estão: a tela já os
-- esconde como legado, e as comprovações antigas seguem valendo.
-- =============================================================================

-- 1. ÁREA "PROGRAMAÇÃO" --------------------------------------------------------
-- O CHECK nasceu inline na 043, com nome gerado pelo Postgres; acha pelo conteúdo.
do $$
declare c text;
begin
  for c in
    select conname from pg_constraint
    where conrelid = 'public.modulos'::regclass and contype = 'c'
      and pg_get_constraintdef(oid) like '%Manipula%'
  loop
    execute format('alter table public.modulos drop constraint %I', c);
  end loop;
end
$$;
alter table public.modulos add constraint modulos_area_valida
  check (area is null or area in ('Programação', 'IA', 'Visão Computacional', 'Sistemas Embarcados', 'Robótica Móvel', 'Eletrônica', 'Mecânica', 'Controle', 'CAD', 'ROS 2', 'Aprendizado por Reforço', 'Drones', 'Manipulação'));

-- 2. COMPETÊNCIAS E LIÇÕES -----------------------------------------------------
-- PRG-01 · Linux, terminal e Git do zero (Fundamental, 6 lições)
insert into public.modulos (codigo, titulo, nivel, area, pontos, ordem, descricao, criterio_aceite, conteudo_url, duracao_estimada)
values ('PRG-01', 'Linux, terminal e Git do zero', 'Fundamental', 'Programação', 20, 10, 'O ponto de partida de todo mundo. Nenhum conhecimento prévio: você sai sabendo andar no terminal do Linux e versionar código com Git e GitHub, que é como todo projeto da GEAR é feito.', 'Link de um repositório público seu no GitHub com README explicando o que ele é, pelo menos 3 commits com mensagens descritivas e 1 pull request feito de um branch e mesclado na main.', null, 150)
on conflict (codigo) do nothing;
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 1, 'Por que robótica roda em Linux', 'texto', $licao$Se você nunca usou Linux, tudo bem: quase todo mundo que entra na GEAR começa assim. Mas vale entender **por que** a gente insiste nele.

## O robô não tem tela

Um robô de verdade roda num computador embarcado (Raspberry Pi, Jetson, um mini-PC), quase sempre **sem monitor**. Você conversa com ele por um terminal, via rede (SSH). E o sistema que domina esse mundo é o Linux: é leve, gratuito, roda em qualquer placa e dá controle total.

## O ROS 2 nasceu em Linux

O ROS 2, o "sistema nervoso" dos robôs que a gente usa (você vai conhecê-lo na ROS-01), tem suporte de primeira classe no **Ubuntu**. Funciona em Windows e macOS, mas com mais atrito. Por isso a GEAR padroniza: **Ubuntu 24.04 + ROS 2 Jazzy**.

## E se meu computador é Windows ou Mac?

Você **não precisa formatar nada**. Três caminhos, do mais fácil ao mais "raiz":

1. **GEAR Lab no navegador** (recomendado para começar): um Linux completo rodando na nuvem, de graça, pelo GitHub Codespaces. É o que a ROS-01 usa.
2. **WSL2** no Windows: um Ubuntu de verdade dentro do Windows. Bom para o dia a dia.
3. **Dual boot**: instalar Ubuntu ao lado do Windows. Melhor desempenho, mais trabalho.

## O que você vai aprender nesta competência

- Navegar no terminal sem medo (pastas, arquivos, permissões, processos).
- Versionar código com **Git**: salvar histórico, voltar atrás, trabalhar em equipe.
- Usar o **GitHub**: repositórios, branches, pull requests. É lá que mora todo o código da GEAR (`github.com/GEAR-UFSCar`).

> **Combinado:** ninguém aprende terminal lendo. Abra um terminal (WSL, Codespaces ou Linux) e digite cada comando das próximas lições.$licao$, $licao$[]$licao$::jsonb, 15
from public.modulos m
where m.codigo = 'PRG-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Por que robótica roda em Linux');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 2, 'Terminal essencial: andar, ler e mexer em arquivos', 'texto', $licao$O terminal é uma conversa: você digita um comando, ele responde. A estrutura quase sempre é:

```
comando  -opções  argumentos
ls       -la      /home
```

## Onde estou e o que tem aqui

| Comando | O que faz | Exemplo |
|---|---|---|
| `pwd` | mostra a pasta atual | `pwd` → `/home/ana` |
| `ls` | lista arquivos | `ls -la` mostra ocultos e detalhes |
| `cd` | muda de pasta | `cd projetos`, `cd ..` (volta), `cd ~` (casa) |
| `mkdir` | cria pasta | `mkdir -p gear/testes` |
| `touch` | cria arquivo vazio | `touch notas.txt` |

**Caminho absoluto** começa com `/` (`/home/ana/gear`). **Relativo** parte de onde você está (`gear/testes`). O `~` é a sua pasta pessoal.

## Ler e mexer em arquivos

| Comando | O que faz |
|---|---|
| `cat arq` | mostra o arquivo inteiro |
| `less arq` | lê com rolagem (`q` sai) |
| `head -n 20 arq` / `tail -f log` | começo / fim (e `-f` acompanha ao vivo) |
| `cp a b` / `mv a b` / `rm a` | copia / move ou renomeia / apaga |
| `nano arq` | editor simples dentro do terminal |

⚠️ `rm` **não tem lixeira**. `rm -rf pasta` apaga tudo sem perguntar. Pense duas vezes.

## Procurar coisas

- `grep "erro" log.txt`: linhas com "erro". Com `-r` procura em pastas inteiras, com `-n` mostra o número da linha.
- `find . -name "*.py"`: acha arquivos pelo nome.

## Juntando comandos

- `|` (pipe) manda a saída de um para o outro: `ls | grep .py`
- `>` grava num arquivo (sobrescreve), `>>` acrescenta: `echo "oi" > a.txt`

## Atalhos que salvam a vida

- **Tab** completa nomes. Use sempre, evita erro de digitação.
- **↑** repete comandos anteriores; **Ctrl+R** busca no histórico.
- **Ctrl+C** interrompe o programa que está rodando.
- `comando --help` ou `man comando` explicam qualquer comando.

## Pratique (10 min)

1. Crie `~/gear/pratica`, entre nela e crie `notas.txt` com `echo "primeira linha" > notas.txt`.
2. Acrescente uma segunda linha com `>>` e confira com `cat`.
3. Copie para `backup.txt`, liste com `ls -la` e apague o backup.
4. Descubra quantas linhas tem `/etc/passwd` com `cat /etc/passwd | wc -l`.$licao$, $licao$[]$licao$::jsonb, 30
from public.modulos m
where m.codigo = 'PRG-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Terminal essencial: andar, ler e mexer em arquivos');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 3, 'Permissões, processos e pacotes', 'texto', $licao$Três assuntos que aparecem toda vez que algo "não funciona" num robô.

## Permissões

Rode `ls -l` e veja algo como `-rwxr-xr--`. São três grupos de três letras: **dono**, **grupo** e **outros**; cada um pode ter `r` (ler), `w` (escrever) e `x` (executar).

- Script que não roda com "Permission denied"? Falta o `x`: `chmod +x meu_script.sh`.
- Porta serial do Arduino (`/dev/ttyUSB0`) recusando acesso? Seu usuário precisa estar no grupo `dialout`: `sudo usermod -aG dialout $USER` (e sair e entrar de novo na sessão).

**`sudo`** executa como administrador (root). Use só quando precisa (instalar pacote, mexer no sistema), nunca "por via das dúvidas".

## Processos

Cada programa rodando é um **processo** com um número (PID). Nós do ROS são processos.

- `ps aux | grep ros`: lista processos com "ros" no nome.
- `htop`: painel ao vivo de CPU e memória (`q` sai).
- `kill PID` pede para encerrar; `kill -9 PID` força.
- `comando &` roda em segundo plano; `jobs` e `fg` trazem de volta.

## Instalando programas

No Ubuntu, o gerenciador de pacotes é o `apt`:

```bash
sudo apt update              # atualiza a lista do que existe
sudo apt install htop tree   # instala
```

Bibliotecas Python vão com `pip` dentro de um ambiente virtual (você vê isso na PRG-02).

## Variáveis de ambiente

São configurações "no ar" do terminal. `echo $HOME`, `echo $PATH`. O ROS depende muito delas: o famoso `source /opt/ros/jazzy/setup.bash` só **preenche variáveis** para o terminal saber onde está o ROS. Abriu terminal novo? Precisa do `source` de novo (ou coloque no `~/.bashrc`, que roda em todo terminal novo).

## SSH: entrar no robô

```bash
ssh gear@192.168.0.42
```

Abre um terminal **dentro** de outra máquina pela rede. É assim que se programa um robô sem tela.$licao$, $licao$[]$licao$::jsonb, 25
from public.modulos m
where m.codigo = 'PRG-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Permissões, processos e pacotes');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 4, 'Git: salvar o histórico do seu código', 'texto', $licao$Já salvou arquivos como `codigo_final_v2_AGORA_VAI.py`? O Git resolve isso: ele guarda **fotos** (commits) do projeto inteiro ao longo do tempo, e você volta a qualquer uma.

## Configuração (uma vez só)

```bash
git config --global user.name "Seu Nome"
git config --global user.email "seu@email"
```

## O ciclo do dia a dia

```bash
git init                     # transforma a pasta num repositório (ou: git clone URL)
git status                   # O QUE MUDOU? Rode isso o tempo todo
git add arquivo.py           # escolhe o que vai na próxima foto (git add . = tudo)
git commit -m "Adiciona leitura do ultrassom"   # tira a foto
git log --oneline            # histórico
```

Pense em três lugares: a **pasta de trabalho** (o que você edita), a **área de preparação** (o que o `add` separou) e o **histórico** (os commits).

## Mensagens de commit que prestam

Escreva o que o commit **faz**, no imperativo: "Corrige divisão por zero no PID", e não "mudanças" nem "asdf". Daqui a 3 meses, você (ou quem herdar seu projeto na GEAR) vai agradecer.

## Desfazer coisas

- `git diff`: o que mudou e ainda não foi para o `add`.
- `git restore arquivo.py`: descarta mudanças não salvas num arquivo.
- `git revert <commit>`: cria um commit que desfaz outro (seguro, não reescreve história).

## .gitignore

Arquivo que diz ao Git o que **não** versionar: `build/`, `__pycache__/`, `.env` (senhas!). **Nunca** faça commit de senha ou chave de API. Mesmo apagando depois, ela fica no histórico.

## Pratique

Na pasta `~/gear/pratica` da lição anterior: `git init`, faça 3 commits com mudanças diferentes em `notas.txt` e veja tudo com `git log --oneline`.

## Para ir além

- Livro **Pro Git**, em português e de graça: git-scm.com/book/pt-br
- Jogo para treinar branches: learngitbranching.js.org$licao$, $licao$[]$licao$::jsonb, 35
from public.modulos m
where m.codigo = 'PRG-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Git: salvar o histórico do seu código');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 5, 'GitHub, branches e pull requests: trabalhar em equipe', 'texto', $licao$Git é a ferramenta; o **GitHub** é o lugar na internet onde os repositórios moram e onde a equipe colabora. A GEAR fica em `github.com/GEAR-UFSCar`.

## Conectar seu repositório ao GitHub

1. Crie um repositório vazio no GitHub (botão **New**).
2. No terminal:

```bash
git remote add origin https://github.com/seu-usuario/pratica.git
git push -u origin main
```

Daí em diante: `git push` envia seus commits, `git pull` traz os dos outros.

> **Dica:** peça o **GitHub Education** com o e-mail `@estudante.ufscar.br`. É grátis e aumenta suas horas de Codespaces (o GEAR Lab).

## Branches: linhas paralelas de trabalho

A `main` é o código que **funciona**. Para qualquer mudança, crie um branch:

```bash
git switch -c feature/ultrassom-nao-bloqueante
# ...edita, add, commit...
git push -u origin feature/ultrassom-nao-bloqueante
```

Assim você experimenta à vontade sem quebrar o que os outros usam.

## Pull request (PR): pedir para juntar

No GitHub aparece o botão **Compare & pull request**. O PR é uma conversa: você descreve o que mudou e por quê, alguém revisa, comenta linha a linha, e quando estiver bom, **merge**. É exatamente o fluxo de revisão das tarefas da GEAR.

## Conflitos não são o fim do mundo

Se duas pessoas mudaram a mesma linha, o Git para e marca o arquivo assim:

```
<<<<<<< HEAD
distancia_minima = 0.30
=======
distancia_minima = 0.25
>>>>>>> outra-branch
```

Você escolhe o que fica, apaga as marcas, faz `add` e `commit`. Pronto.

## README: a porta de entrada

Todo repositório precisa de um `README.md` dizendo **o que é, como rodar e quem fez**. Repositório sem README é repositório que ninguém usa.

## Comprovação desta competência

Faça exatamente o que o critério pede: um repositório público seu, com README, 3 ou mais commits bem escritos e **um PR feito a partir de um branch e mesclado**. Pode ser qualquer coisa: suas anotações do terminal, um script, uma receita de bolo em Markdown. O que vale é o fluxo.$licao$, $licao$[]$licao$::jsonb, 35
from public.modulos m
where m.codigo = 'PRG-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'GitHub, branches e pull requests: trabalhar em equipe');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 6, 'Fixação: terminal e Git', 'quiz', $licao$Responda sem consultar. Errou? Leia a explicação e volte na lição.$licao$, $licao$[{"pergunta":"Você está em /home/ana/gear e roda `cd ..`. Onde você fica?","opcoes":["/home/ana/gear/..","/home/ana","/home","Na pasta pessoal (~)"],"correta":1,"explicacao":"`..` é a pasta \"pai\" da atual."},{"pergunta":"Seu script `rodar.sh` dá \"Permission denied\". O que resolve?","opcoes":["sudo rodar.sh","chmod +x rodar.sh","rm rodar.sh e criar de novo","git add rodar.sh"],"correta":1,"explicacao":"Falta a permissão de execução (x). sudo não é a resposta para tudo."},{"pergunta":"Qual a diferença entre `>` e `>>`?","opcoes":["`>` sobrescreve o arquivo; `>>` acrescenta no final","`>` acrescenta; `>>` sobrescreve","São iguais","`>>` é só para arquivos grandes"],"correta":0},{"pergunta":"Você abriu um terminal novo e `ros2` diz \"command not found\". Causa mais provável?","opcoes":["O ROS foi desinstalado","Faltou o `source` do setup do ROS nesse terminal","Precisa reiniciar o computador","Falta sudo"],"correta":1,"explicacao":"Cada terminal novo começa sem as variáveis do ROS, a menos que o source esteja no ~/.bashrc."},{"pergunta":"Qual é a sequência certa para salvar uma mudança no histórico do Git?","opcoes":["git commit → git add → git push","git add → git commit → (git push para enviar ao GitHub)","git push → git add → git commit","git save"],"correta":1},{"pergunta":"Para que serve um branch?","opcoes":["Para apagar commits antigos","Para trabalhar numa mudança sem mexer na main até ela estar pronta","Para enviar o código ao GitHub","É o mesmo que um commit"],"correta":1},{"pergunta":"Você fez commit de uma senha e depois apagou o arquivo em outro commit. A senha está segura?","opcoes":["Sim, o arquivo foi apagado","Não: ela continua no histórico; troque a senha","Sim, se o repositório for privado"],"correta":1,"explicacao":"Tudo o que entra num commit fica no histórico. Trate como vazada."}]$licao$::jsonb, 10
from public.modulos m
where m.codigo = 'PRG-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Fixação: terminal e Git');

-- PRG-02 · Python para robótica (Fundamental, 6 lições)
insert into public.modulos (codigo, titulo, nivel, area, pontos, ordem, descricao, criterio_aceite, conteudo_url, duracao_estimada)
values ('PRG-02', 'Python para robótica', 'Fundamental', 'Programação', 30, 11, 'A linguagem que a GEAR usa para ROS 2, visão computacional e IA. Do primeiro print até classes, numpy e testes automáticos, sempre com exemplos de robô.', 'Link de um repositório com o módulo `robo_util.py` pedido na última lição (funções de conversão, classe FiltroMedia e cálculo de distância com numpy), testes com pytest passando e README mostrando como rodar.', null, 165)
on conflict (codigo) do nothing;
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 1, 'O básico: variáveis, tipos e decisões', 'texto', $licao$Python foi escolhido pela robótica por um motivo simples: você escreve pouco e lê fácil. Abra um terminal, digite `python3` e teste tudo aqui (ou use um notebook no GEAR Lab).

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

Escreva um programa que recebe a lista `[0.5, 0.02, 0.31, 4.5, 0.28]` (leituras de um ultrassom de alcance 0,02 a 4 m), descarta as inválidas (fora do alcance) e imprime a menor válida e quantas foram descartadas.$licao$, $licao$[]$licao$::jsonb, 30
from public.modulos m
where m.codigo = 'PRG-02'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'O básico: variáveis, tipos e decisões');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 2, 'Funções, módulos e erros', 'texto', $licao$## Funções: dar nome a um pedaço de lógica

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

O `with` garante que o arquivo fecha, mesmo se der erro no meio.$licao$, $licao$[]$licao$::jsonb, 30
from public.modulos m
where m.codigo = 'PRG-02'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Funções, módulos e erros');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 3, 'Classes: modelando o robô', 'texto', $licao$Classe é um molde que junta **dados** (atributos) e **comportamentos** (métodos). Todo nó ROS 2 em Python é uma classe, então vale entender bem.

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

Gera `__init__` e `__repr__` sozinho.$licao$, $licao$[]$licao$::jsonb, 30
from public.modulos m
where m.codigo = 'PRG-02'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Classes: modelando o robô');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 4, 'numpy: contas com muitos números de uma vez', 'texto', $licao$Imagem de câmera, leitura de lidar e pesos de rede neural são **arrays de números**. Fazer `for` em cada número é lento; o **numpy** faz a conta no array inteiro, em C, centenas de vezes mais rápido.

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
- Tutorial oficial de Python em português: docs.python.org/pt-br/3/tutorial$licao$, $licao$[]$licao$::jsonb, 30
from public.modulos m
where m.codigo = 'PRG-02'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'numpy: contas com muitos números de uma vez');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 5, 'Ambiente, bibliotecas e testes automáticos', 'texto', $licao$## Ambiente virtual: cada projeto com suas bibliotecas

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

Mande o link na comprovação. A revisão vai clonar e rodar `pytest`.$licao$, $licao$[]$licao$::jsonb, 35
from public.modulos m
where m.codigo = 'PRG-02'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Ambiente, bibliotecas e testes automáticos');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 6, 'Fixação: Python', 'quiz', $licao$$licao$, $licao$[{"pergunta":"O que `[d for d in leituras if d > 0.02]` faz?","opcoes":["Ordena as leituras","Cria uma lista nova só com as leituras maiores que 0,02","Apaga as leituras menores que 0,02 da lista original","Dá erro de sintaxe"],"correta":1},{"pergunta":"Por que separar `decidir(distancia)` do código que lê o sensor e manda o comando?","opcoes":["Porque Python não deixa uma função fazer duas coisas","Para testar a lógica sem robô e reaproveitá-la (simulador, robô real, outro sensor)","Para o código rodar mais rápido","Não há motivo, é só estilo"],"correta":1},{"pergunta":"Numa imagem numpy `img` com shape (240, 320, 3), o que é `img[10, 200]`?","opcoes":["O pixel da linha 10, coluna 200 (os 3 canais)","O pixel da coluna 10, linha 200","Os valores do canal 10","Erro: índice fora da imagem"],"correta":0,"explicacao":"Linha (y) primeiro, coluna (x) depois."},{"pergunta":"Por que `assert 0.1 + 0.2 == 0.3` falha e como testar isso?","opcoes":["É um bug do Python; não dá para testar","Floats têm erro de arredondamento; use pytest.approx","Precisa converter para int","Basta usar `is` em vez de `==`"],"correta":1},{"pergunta":"Num nó ROS 2, o que `super().__init__(\"meu_no\")` faz?","opcoes":["Cria um novo processo","Chama o construtor da classe Node, de quem a sua classe herda","Importa o ROS","Publica uma mensagem"],"correta":1}]$licao$::jsonb, 10
from public.modulos m
where m.codigo = 'PRG-02'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Fixação: Python');

-- ELE-01 · Eletrônica do zero (Fundamental, 5 lições)
insert into public.modulos (codigo, titulo, nivel, area, pontos, ordem, descricao, criterio_aceite, conteudo_url, duracao_estimada)
values ('ELE-01', 'Eletrônica do zero', 'Fundamental', 'Eletrônica', 20, 12, 'Tensão, corrente, Lei de Ohm, os componentes que aparecem em todo robô, multímetro, protoboard e, principalmente, como não queimar nada (nem ninguém). Não precisa saber nada antes.', 'Foto ou vídeo de um circuito na protoboard com LED e botão (com resistor calculado), mais um texto curto com o cálculo do resistor e duas medições feitas com multímetro (tensão no LED e corrente do circuito), comparadas com o valor teórico.', null, 115)
on conflict (codigo) do nothing;
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 1, 'Tensão, corrente e resistência', 'texto', $licao$Eletrônica parece mágica até você ter a analogia certa. A clássica é a **água num cano**:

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

Robôs usam **corrente contínua (DC)**: baterias e fontes. A tomada é alternada (AC, 127/220 V) e **perigosa**: na GEAR, ninguém mexe em circuito ligado na tomada.$licao$, $licao$[]$licao$::jsonb, 25
from public.modulos m
where m.codigo = 'ELE-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Tensão, corrente e resistência');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 2, 'Os componentes de todo robô', 'texto', $licao$## Resistor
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
Transforma a tensão da bateria numa tensão fixa e estável (5 V, 3,3 V) para a eletrônica. Mais na ELE-02.$licao$, $licao$[]$licao$::jsonb, 30
from public.modulos m
where m.codigo = 'ELE-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Os componentes de todo robô');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 3, 'Protoboard e multímetro na prática', 'texto', $licao$## Protoboard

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

Peça os componentes e o multímetro pelo inventário da GEAR no site (empréstimo).$licao$, $licao$[]$licao$::jsonb, 30
from public.modulos m
where m.codigo = 'ELE-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Protoboard e multímetro na prática');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 4, 'Segurança: baterias, curto e ESD', 'texto', $licao$Isso não é burocracia: é o que impede incêndio no laboratório.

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

Na dúvida, **não ligue**. Peça para alguém da formação Principal ou Avançada olhar. Ninguém vai rir de você por perguntar; muita gente já queimou placa por não perguntar.$licao$, $licao$[]$licao$::jsonb, 20
from public.modulos m
where m.codigo = 'ELE-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Segurança: baterias, curto e ESD');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 5, 'Fixação: eletrônica', 'quiz', $licao$$licao$, $licao$[{"pergunta":"Um LED (2 V) vai ser alimentado com 5 V a 15 mA. Qual resistor?","opcoes":["33 Ω","200 Ω (use 220 Ω)","2 kΩ","Não precisa de resistor"],"correta":1,"explicacao":"R = (5 − 2) / 0,015 = 200 Ω."},{"pergunta":"Como se mede corrente com multímetro?","opcoes":["Em paralelo, encostando nos dois lados do componente","Em série: abrindo o circuito e colocando o multímetro no caminho","Com o circuito desligado","No modo de continuidade"],"correta":1},{"pergunta":"O sensor dá leituras malucas e o Arduino é alimentado por uma bateria diferente da do sensor. Primeiro suspeito?","opcoes":["Falta de GND comum entre as partes","O sensor está com defeito","O código está errado","A bateria é forte demais"],"correta":0},{"pergunta":"Por que não ligar um motor direto num pino do Arduino?","opcoes":["Porque o motor é de corrente alternada","O pino fornece ~20 mA e o motor precisa de muito mais; precisa de transistor ou driver","Porque o motor não tem polaridade","Pode ligar, só fica mais lento"],"correta":1},{"pergunta":"Uma LiPo está estufada. O que fazer?","opcoes":["Usar até o fim da carga e depois descartar","Furar para tirar o ar","Parar de usar, isolar em local seguro e avisar a diretoria","Colocar na geladeira"],"correta":2}]$licao$::jsonb, 10
from public.modulos m
where m.codigo = 'ELE-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Fixação: eletrônica');

-- EMB-01 · Arduino na prática (Fundamental, 5 lições)
insert into public.modulos (codigo, titulo, nivel, area, pontos, ordem, descricao, criterio_aceite, conteudo_url, duracao_estimada)
values ('EMB-01', 'Arduino na prática', 'Fundamental', 'Sistemas Embarcados', 30, 13, 'Programar o microcontrolador que está dentro dos kits da GEAR, entendendo de verdade o que acontece: pinos digitais e analógicos, PWM, comunicação serial e o erro mais comum de todos, o código que trava esperando.', 'Vídeo curto e link do código (repositório) de um sketch NÃO bloqueante (sem delay no loop) que lê o HC-SR04, acende um LED proporcional à proximidade via PWM e imprime a distância na serial a 10 Hz, enquanto pisca outro LED a 1 Hz sem engasgar.', null, 130)
on conflict (codigo) do nothing;
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 1, 'O que é um microcontrolador', 'texto', $licao$Um **microcontrolador** é um computador inteiro num chip: processador, memória e pinos que conversam com o mundo físico. O Arduino Uno usa um ATmega328P: 16 MHz e **2 KB de RAM** (sim, dois mil bytes). O LAFVIN e o OSOYOO têm um Arduino dentro (Uno ou Mega2560).

## Computador × microcontrolador

| | Raspberry Pi / PC | Arduino |
|---|---|---|
| Sistema operacional | Linux | nenhum: só o seu programa |
| Liga em | ~30 s | instantâneo |
| Bom para | visão, ROS, IA | ler sensores e acionar motores com tempo preciso |

Num robô sério, os dois trabalham juntos: o computador decide, o microcontrolador executa. É a arquitetura do AI Rover da GEAR (PC com YOLO → ESP32 → Arduino → motores).

## Estrutura de um sketch

```cpp
const int LED = 13;

void setup() {            // roda uma vez, ao ligar
  pinMode(LED, OUTPUT);
  Serial.begin(115200);
}

void loop() {             // roda para sempre, o mais rápido possível
  digitalWrite(LED, HIGH);
  delay(500);
  digitalWrite(LED, LOW);
  delay(500);
}
```

A linguagem é C++ com algumas facilidades. Você programa na **Arduino IDE** ou no **PlatformIO** (VS Code), mais profissional e que a GEAR recomenda para projetos.

## Gravando

1. Placa e porta certas (Ferramentas → Placa/Porta).
2. Upload. No Linux, se a porta recusar: `sudo usermod -aG dialout $USER` (PRG-01) e saia/entre da sessão.
3. Abra o **Monitor Serial** na mesma velocidade do `Serial.begin`.

## Sem simulador? Use o Wokwi

**wokwi.com** simula Arduino e ESP32 no navegador, com LEDs, botões, HC-SR04 e servo. Perfeito para treinar antes de pegar o kit emprestado.$licao$, $licao$[]$licao$::jsonb, 25
from public.modulos m
where m.codigo = 'EMB-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'O que é um microcontrolador');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 2, 'Pinos digitais, analógicos e PWM', 'texto', $licao$## Digital: liga ou desliga

```cpp
pinMode(7, OUTPUT);  digitalWrite(7, HIGH);   // 5 V no pino 7
pinMode(2, INPUT_PULLUP);
bool apertado = digitalRead(2) == LOW;          // botão ligado ao GND
```

**Pull-up**: um pino de entrada "solto" lê lixo (flutua). O `INPUT_PULLUP` liga um resistor interno ao 5 V; o botão puxa para GND quando apertado. Por isso a lógica fica invertida (LOW = apertado).

**Bounce**: um botão mecânico "quica" e gera vários cliques em milissegundos. Ignore mudanças por ~20 ms depois de uma transição (debounce).

## Analógico: ler valores intermediários

```cpp
int bruto = analogRead(A0);              // 0 a 1023 (10 bits)
float volts = bruto * 5.0 / 1023.0;
```

Serve para potenciômetro, sensor de luz, tensão da bateria (com divisor, ELE-01).

## PWM: "meio ligado"

O Arduino não gera 2,5 V de verdade. Ele liga e desliga o pino muito rápido; a **proporção de tempo ligado** (duty cycle) define a média.

```cpp
analogWrite(9, 128);    // ~50% do tempo ligado (0 a 255)
```

Só funciona nos pinos marcados com `~`. É assim que se controla **brilho de LED e velocidade de motor** (pelo driver). No firmware do LAFVIN, a velocidade de 0 a 255 que você manda é exatamente esse duty cycle.

## Servo

```cpp
#include <Servo.h>
Servo s;  s.attach(10);  s.write(90);   // ângulo em graus
```

O servo recebe um pulso de 1 a 2 ms a cada 20 ms e se posiciona sozinho. O LAFVIN usa um para girar o ultrassom.$licao$, $licao$[]$licao$::jsonb, 30
from public.modulos m
where m.codigo = 'EMB-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Pinos digitais, analógicos e PWM');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 3, 'O erro de todo iniciante: delay() trava o robô', 'texto', $licao$Olhe este código. Parece inocente:

```cpp
void loop() {
  float d = lerDistancia();     // ~20 ms esperando o eco
  if (d < 20) pararMotores();
  piscarLed();                  // delay(500) dentro
}
```

Enquanto o `delay(500)` roda, **o Arduino não faz mais nada**. Se um obstáculo aparecer nesse meio segundo, o robô bate. Isso tem nome: **código bloqueante**.

## Caso real na GEAR

Mapeando o firmware original do LAFVIN, achamos exatamente isso: a leitura do ultrassom usa `pulseIn` (espera até ~19 ms) e ainda chama `delay(60)` no final; e mover o servo chama `delay(500)`. Por isso o robô original "engasga" quando gira o sensor. Saber ler isso é o que separa quem copia exemplo de quem projeta sistema.

## A solução: millis() e máquina de estados

`millis()` devolve há quantos ms o Arduino ligou. Em vez de **esperar**, você **confere se já deu a hora**:

```cpp
unsigned long ultimoPisca = 0, ultimaLeitura = 0;
bool ledLigado = false;

void loop() {
  unsigned long agora = millis();

  if (agora - ultimoPisca >= 500) {        // a cada 500 ms
    ultimoPisca = agora;
    ledLigado = !ledLigado;
    digitalWrite(13, ledLigado);
  }

  if (agora - ultimaLeitura >= 100) {      // a cada 100 ms (10 Hz)
    ultimaLeitura = agora;
    float d = lerDistancia();
    Serial.println(d);
  }
  // o loop volta aqui em microssegundos: sempre atento
}
```

Cada tarefa tem seu "relógio". O `loop` vira um **escalonador**: roda milhares de vezes por segundo e cada tarefa só age quando chega a vez dela.

Use `unsigned long` e a conta `agora - anterior >= intervalo`: assim funciona mesmo quando o `millis()` "dá a volta" (depois de ~49 dias).

## E o pulseIn?

Ainda bloqueia até ~25 ms. Para quase todo projeto da GEAR isso é aceitável a 10 Hz. Em projetos exigentes, use bibliotecas como **NewPing** (com o modo por timer) ou interrupções.

## Regra para levar para a vida

**Nada no `loop()` pode demorar muito.** Precisa esperar algo? Guarde o estado e volte depois. É a mesma ideia dos callbacks do ROS 2 e das máquinas de estado que você vai usar no GEAR Lab.$licao$, $licao$[]$licao$::jsonb, 35
from public.modulos m
where m.codigo = 'EMB-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'O erro de todo iniciante: delay() trava o robô');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 4, 'Serial e o HC-SR04', 'texto', $licao$## Serial: o seu printf e o seu canal com o PC

```cpp
Serial.begin(115200);
Serial.print("dist_cm=");  Serial.println(d, 1);
```

Os dois lados precisam usar a **mesma velocidade** (baud rate). Velocidade errada = caracteres estranhos.

Para **receber** comandos sem travar:

```cpp
if (Serial.available()) {
  char c = Serial.read();
  if (c == 'w') andarFrente();
}
```

O protocolo do LAFVIN vai além: manda **JSON** delimitado por `{` e `}` (ex.: `{"N":102,"D1":1,"D2":150}`) e o Arduino monta o pacote caractere a caractere, sem bloquear. Você vê isso na MOV-01.

A **Serial Plotter** da Arduino IDE desenha gráficos se você imprimir números separados por vírgula: ótima para ver ruído de sensor.

## HC-SR04 passo a passo

1. Pulso de 10 µs no **TRIG**.
2. O sensor emite 8 pulsos de ultrassom (40 kHz).
3. O **ECHO** fica em HIGH pelo tempo de ida e volta do som.
4. Distância = tempo × velocidade do som / 2.

```cpp
float lerDistanciaCm() {
  digitalWrite(TRIG, LOW);  delayMicroseconds(2);
  digitalWrite(TRIG, HIGH); delayMicroseconds(10);
  digitalWrite(TRIG, LOW);
  unsigned long us = pulseIn(ECHO, HIGH, 25000UL);   // timeout: ~4 m
  if (us == 0) return -1;                             // sem eco: inválida
  return us * 0.0343 / 2.0;                           // 343 m/s
}
```

## Pegadinhas do HC-SR04

- **Timeout = 0**: sem eco (longe demais, superfície inclinada ou macia). Trate como "inválido", não como "0 cm"!
- **Cone de ~15°**: enxerga o objeto mais próximo dentro do cone, não só o que está bem na frente.
- Dois sensores disparando juntos se atrapalham.
- Caso real GEAR: um LAFVIN respondia sempre 0. O multímetro mostrou o pino ECHO sempre em LOW: fio/sensor danificado, não código. **Meça antes de reescrever código.**

## Projeto da comprovação

Junte tudo: HC-SR04 a 10 Hz na serial, LED com brilho (PWM) maior quanto mais perto, e outro LED piscando a 1 Hz sem nenhum engasgo. **Proibido `delay()` no loop.** Pode fazer no Wokwi ou no kit.$licao$, $licao$[]$licao$::jsonb, 30
from public.modulos m
where m.codigo = 'EMB-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Serial e o HC-SR04');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 5, 'Fixação: Arduino', 'quiz', $licao$$licao$, $licao$[{"pergunta":"Por que `delay(500)` no loop é perigoso num robô?","opcoes":["Gasta muita bateria","Durante o delay o Arduino não lê sensores nem reage a nada","Queima o pino do LED","Não é perigoso"],"correta":1,"explicacao":"Código bloqueante: o robô fica \"cego\" enquanto espera."},{"pergunta":"`analogWrite(9, 64)` faz o quê?","opcoes":["Coloca 64 V no pino 9","Gera PWM com ~25% do tempo ligado no pino 9","Lê o valor analógico do pino 9","Liga o pino 9 por 64 ms"],"correta":1},{"pergunta":"O HC-SR04 retornou 0 (timeout do pulseIn). Como tratar?","opcoes":["Obstáculo colado no sensor: parar","Como leitura inválida (sem eco), e não como distância zero","Reiniciar o Arduino","Somar 2 cm"],"correta":1},{"pergunta":"Qual a forma correta de agendar uma tarefa a cada 100 ms sem bloquear?","opcoes":["delay(100) no fim do loop","if (millis() - ultima >= 100) { ultima = millis(); tarefa(); }","while (millis() < 100) {}","Usar um for de 100 voltas"],"correta":1},{"pergunta":"Para que serve o INPUT_PULLUP num botão?","opcoes":["Evita o pino \"flutuar\" lendo lixo quando o botão está solto","Aumenta a corrente do botão","Inverte o 5 V para 0 V","Faz o debounce sozinho"],"correta":0}]$licao$::jsonb, 10
from public.modulos m
where m.codigo = 'EMB-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Fixação: Arduino');

-- MOV-01 · Os kits da GEAR: LAFVIN e OSOYOO por dentro (Fundamental, 5 lições)
insert into public.modulos (codigo, titulo, nivel, area, pontos, ordem, descricao, criterio_aceite, conteudo_url, duracao_estimada)
values ('MOV-01', 'Os kits da GEAR: LAFVIN e OSOYOO por dentro', 'Fundamental', 'Robótica Móvel', 30, 14, 'Desmontar mentalmente os robôs do inventário (LAFVIN 2WD e 4WD, OSOYOO Mecanum) para entender como um robô móvel funciona de ponta a ponta: energia, motores, ponte H, sensores, firmware e o protocolo de comandos. Inclui a cinemática das rodas mecanum.', 'Vídeo do kit (pego por empréstimo no inventário) cumprindo um percurso combinado com a revisão (ex.: quadrado de 1 m e volta) comandado por você via serial ou TCP usando o protocolo JSON, mais um texto curto explicando que comandos mandou e por que o percurso não fechou perfeito.', null, 130)
on conflict (codigo) do nothing;
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 1, 'Anatomia de um robô móvel', 'texto', $licao$Todo robô móvel, do LAFVIN ao rover de Marte, tem as mesmas cinco partes:

```
ENERGIA → CÉREBRO → ATUAÇÃO → movimento
              ↑
          SENSORES  ←  mundo
```

## Nos kits da GEAR

| Parte | LAFVIN 2WD / 4WD | OSOYOO Mecanum |
|---|---|---|
| Energia | 2 baterias 18650 (≈ 7,4 V) | bateria de lítio do kit |
| Cérebro | Arduino (Uno) | Arduino Mega2560 |
| Atuação | 2 ou 4 motores DC com redução + driver (ponte H) | 4 motores + 4 rodas mecanum |
| Sensores | ultrassom HC-SR04 num servo, seguidor de linha, tensão da bateria, receptor IR | conforme o kit (linha, ultrassom) |
| Comunicação | serial (USB/Bluetooth/ESP32), controle IR | serial / Bluetooth |

## Motor DC com redução

O motor sozinho gira rápido e com pouca força. A **caixa de redução** (as engrenagens amarelas) troca velocidade por **torque**. Inverter a polaridade inverte o sentido de giro. Velocidade se controla com PWM (EMB-01).

## Três formas de "dirigir"

- **Diferencial (2WD)**: duas rodas independentes + uma roda boba. Gira no próprio eixo. É o `gear_rover` do GEAR Lab.
- **Skid steer (4WD)**: quatro rodas, os dois lados como esteiras. Para curvar, as rodas **arrastam** no chão: gasta mais energia e a odometria erra mais.
- **Mecanum**: rodas com roletes a 45°. Anda **para qualquer lado** sem girar (omnidirecional).

Os dois primeiros recebem o mesmo comando: velocidade linear **v** e angular **w** (você vê isso no GEAR Lab). O mecanum recebe um terceiro: velocidade lateral.

## Antes de pegar um kit

Pegue pelo **Inventário** do site (empréstimo com prazo). Confira as baterias com o multímetro, faça o teste do curto (ELE-01) e devolva carregado e completo.$licao$, $licao$[]$licao$::jsonb, 25
from public.modulos m
where m.codigo = 'MOV-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Anatomia de um robô móvel');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 2, 'Ponte H: como o Arduino manda nos motores', 'texto', $licao$Um pino do Arduino entrega ~20 mA; um motor desses puxa centenas de mA (e mais de 1 A travado). Quem faz a ponte é o **driver de motor**, construído em volta de uma **ponte H**.

## A ideia

Quatro chaves em forma de H com o motor no meio:

```
 V+ ──┬────────┬──
     S1        S3
      ├──(M)───┤
     S2        S4
 GND ─┴────────┴──
```

- S1 e S4 fechadas → corrente num sentido → motor gira para frente.
- S3 e S2 fechadas → sentido contrário → motor gira para trás.
- S1 e S2 juntas → **curto direto da bateria** (o driver impede isso; seu código também deveria).

## Na prática: os pinos de controle

A maioria dos drivers tem, para cada motor, dois pinos de **direção** e um de **velocidade (PWM)**:

```cpp
void motorEsquerdo(int vel) {            // -255 a 255
  digitalWrite(IN1, vel >= 0);
  digitalWrite(IN2, vel < 0);
  analogWrite(PWM_A, abs(vel));
}
```

Alguns drivers (e kits) usam variações: um pino de direção só, ou um pino "STBY" que precisa estar em HIGH para o driver funcionar. **Leia o esquema do seu kit** (vem no material do fabricante) antes de escrever código.

## Por que o robô não anda reto?

Mesmo com o mesmo PWM, dois motores nunca giram igual: tolerância de fabricação, atrito, bateria. Em malha aberta o robô **sempre** puxa para um lado. Soluções, em ordem de sofisticação:

1. Compensar no código (um fator de correção por motor).
2. Medir a rotação com **encoder** e corrigir com **PID** (CTL-01).
3. Usar um giroscópio (IMU) para manter o rumo.

## Zona morta

Abaixo de um certo PWM (tipicamente 40–80 de 255) o motor **não vence o atrito** e não gira, só zumbe. Mapeie isso no seu kit: é a velocidade mínima útil.$licao$, $licao$[]$licao$::jsonb, 30
from public.modulos m
where m.codigo = 'MOV-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Ponte H: como o Arduino manda nos motores');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 3, 'O firmware do LAFVIN e o protocolo de comandos', 'texto', $licao$A GEAR mapeou o firmware original do LAFVIN (projeto AI Rover). Ele é um bom exemplo de arquitetura em camadas:

```
SmartRobotCar_Main.ino   → setup/loop mínimos + watchdog de 2 s
RobotController          → estado geral e modo de operação
├── MotorDriverSystem    → motores + sensores (ultrassom, linha, tensão)
├── FunctionModeManager  → modos: Manual, Seguir Linha, Desviar, Seguir Alvo, Standby
└── CommunicationInterface → serial, IR, parser de comandos
```

**Watchdog**: se o programa travar por mais de 2 s, o chip reinicia sozinho. Segurança básica.

## O protocolo: JSON pela serial

Cada comando é um objeto JSON entre `{` e `}`, lido sem bloquear e interpretado com a biblioteca ArduinoJson:

```json
{"N": 102, "H": "001", "D1": 1, "D2": 150}
```

- **N**: número do comando · **H**: identificador (o robô devolve, para você saber a que respondeu) · **D1, D2**: parâmetros.

| N | O que faz | Parâmetros |
|---|---|---|
| 100 | Standby (para tudo) | — |
| 101 | Troca de modo | D1: 1 = seguir linha, 2 = desviar, 3 = seguir alvo |
| 102 | Controle manual (joystick) | D1: direção 1–9, D2: velocidade |
| 5 | Servo para ângulo absoluto | D1: qual servo, D2: ângulo |
| 6 | Servo, giro relativo | D1: qual servo, D2: passo |

## Mandando comandos do PC em Python

```python
import json, time, serial   # pip install pyserial

robo = serial.Serial("/dev/ttyUSB0", 9600, timeout=0.1)   # confira a velocidade do seu firmware
def enviar(n, **d):
    robo.write(json.dumps({"N": n, "H": "gear", **d}).encode())

enviar(102, D1=1, D2=120)   # anda (direção 1 = frente no mapeamento do firmware)
time.sleep(1.0)
enviar(100)                 # para
```

Confira a velocidade da serial e o significado exato de cada direção (1–9) **no código do seu kit**: firmwares de lotes diferentes mudam detalhes.

## Pensando como engenheiro

Esse protocolo é o "contrato" entre o cérebro de alto nível (PC, ROS, YOLO) e o de baixo nível (Arduino). Contrato bom tem: formato fixo, resposta de confirmação, e o robô **para sozinho** se parar de receber comandos (heartbeat/failsafe). Você vai projetar isso na EMB-02.$licao$, $licao$[]$licao$::jsonb, 35
from public.modulos m
where m.codigo = 'MOV-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'O firmware do LAFVIN e o protocolo de comandos');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 4, 'Mecanum: andar de lado', 'texto', $licao$A roda mecanum tem roletes inclinados a 45°. Cada roda empurra o robô **na diagonal**, e combinando as quatro, as componentes se somam ou se cancelam.

## As três velocidades

- **vx**: para frente
- **vy**: para a esquerda (lateral)
- **w**: giro

## Cinemática inversa (o que cada roda deve fazer)

Com as rodas montadas no padrão "X" visto de cima (o mais comum):

```
roda_frente_esq  = vx − vy − k·w
roda_frente_dir  = vx + vy + k·w
roda_tras_esq    = vx + vy − k·w
roda_tras_dir    = vx − vy + k·w
```

com **k = (largura + comprimento) / 2** do robô (metade da distância entre rodas somada nos dois eixos). Os sinais exatos dependem de como as rodas foram montadas: **teste cada movimento isolado** e ajuste.

## Os movimentos básicos

| Movimento | FE | FD | TE | TD |
|---|---|---|---|---|
| Frente | + | + | + | + |
| Lateral esquerda | − | + | + | − |
| Girar anti-horário | − | + | − | + |
| Diagonal frente-esquerda | 0 | + | + | 0 |

## Normalização

Se a conta der uma roda acima do máximo (ex.: 300 de 255), **divida todas pelo mesmo fator** em vez de cortar só aquela: assim a direção do movimento se mantém.

```python
def normalizar(rodas, maximo=255):
    maior = max(abs(r) for r in rodas)
    return rodas if maior <= maximo else [r * maximo / maior for r in rodas]
```

## Na GEAR

Os OSOYOO Mecanum são a base do "Mecanum Football" (desafio da GEAR) e de projetos como o `OSOYOO-Mecanum-Line-Navigator` no GitHub da organização. Mecanum escorrega mais que roda comum: a odometria erra bastante, e piso liso piora.$licao$, $licao$[]$licao$::jsonb, 30
from public.modulos m
where m.codigo = 'MOV-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Mecanum: andar de lado');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 5, 'Fixação: kits e locomoção', 'quiz', $licao$$licao$, $licao$[{"pergunta":"Num robô diferencial, como ele gira no próprio eixo?","opcoes":["Só a roda esquerda gira","As duas rodas giram em sentidos opostos","As duas rodas giram no mesmo sentido, uma mais rápida","Ele não consegue"],"correta":1},{"pergunta":"O que acontece se o código fechar as duas chaves do mesmo lado da ponte H?","opcoes":["O motor gira mais rápido","Curto direto da bateria (pode queimar o driver)","O motor freia suavemente","Nada"],"correta":1},{"pergunta":"O robô puxa para a direita com o mesmo PWM nos dois motores. Melhor solução de longo prazo?","opcoes":["Trocar as baterias","Aumentar o PWM","Medir a rotação com encoders e corrigir com controle em malha fechada","Andar sempre devagar"],"correta":2},{"pergunta":"No protocolo do LAFVIN, qual comando faz o robô entrar no modo de desviar de obstáculos?","opcoes":["{\"N\":100}","{\"N\":101,\"D1\":2}","{\"N\":102,\"D1\":2}","{\"N\":5,\"D1\":2}"],"correta":1},{"pergunta":"Para o mecanum andar de lado para a esquerda, as rodas fazem (FE, FD, TE, TD):","opcoes":["(+, +, +, +)","(−, +, +, −)","(−, +, −, +)","(+, −, −, +)"],"correta":1,"explicacao":"As diagonais se cancelam na frente e somam na lateral."},{"pergunta":"A cinemática deu uma roda em 300 (máximo 255). O que fazer?","opcoes":["Cortar só essa roda para 255","Escalar todas pelo mesmo fator (255/300)","Ignorar o comando","Zerar essa roda"],"correta":1}]$licao$::jsonb, 10
from public.modulos m
where m.codigo = 'MOV-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Fixação: kits e locomoção');

-- ROS-01 · ROS 2 no GEAR Lab (Fundamental, 6 lições)
insert into public.modulos (codigo, titulo, nivel, area, pontos, ordem, descricao, criterio_aceite, conteudo_url, duracao_estimada)
values ('ROS-01', 'ROS 2 no GEAR Lab', 'Fundamental', 'ROS 2', 40, 15, 'O coração da formação técnica. Você programa o gear_rover (gêmeo digital do LAFVIN 2WD) num laboratório de ROS 2 + Gazebo que roda no navegador, de graça. Nós, tópicos, /cmd_vel, sensores, máquina de estados e visão, com 4 exercícios corrigidos automaticamente.', 'Link do SEU repositório do GEAR Lab (criado a partir do template) em que o workflow "Correção GEAR", na aba Actions, mostra ex01, ex02, ex03 e ex04 aprovados, mais um vídeo curto (gravação de tela) do ex03 rodando no simulador.', 'https://codespaces.new/GEAR-UFSCar/gear-lab', 155)
on conflict (codigo) do nothing;
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 1, 'Montando o seu laboratório', 'texto', $licao$O **GEAR Lab** é a nossa versão gratuita de plataformas como o The Construct: um Linux com ROS 2 Jazzy, Gazebo e um caderno de aulas, tudo no navegador. Não precisa instalar nada nem ter computador potente.

## Passo a passo (uma vez só)

1. Tenha uma conta no GitHub (PRG-01) e peça o **GitHub Education** com o e-mail `@estudante.ufscar.br`: aumenta suas horas grátis de 120 para 180 core-hours por mês.
2. Abra `github.com/GEAR-UFSCar/gear-lab` → **Use this template → Create a new repository** na **sua conta pessoal** (organizações não têm horas grátis).
3. No seu repositório novo: **Code → Codespaces → ··· → New with options** → máquina **4-core** (2-core serve para as primeiras aulas).
4. Espere montar e siga o arquivo `COMECE_AQUI.md` que abre sozinho.

O botão **Abrir no GEAR Lab** desta página cria um Codespace direto do template. Funciona, mas o ideal é o passo 2: com o repositório seu, cada `git push` corrige seus exercícios automaticamente.

## As 4 janelas

| Janela | Onde | Para quê |
|---|---|---|
| Aulas | aba PORTS → porta 8888 | os notebooks com teoria e células executáveis |
| Simulação | porta 6080 (senha `gear`) | desktop Linux com Gazebo e RViz |
| Terminal | VS Code → Terminal | comandos `gear` e seus nós |
| Editor | VS Code | o código dos exercícios |

## Comandos que você vai usar o tempo todo

```bash
gear sim            # sobe a simulação (gear sim leve = mais rápido)
gear teleop         # dirige pelo teclado
gear check ex03     # corrige o exercício 03
gear run ex03       # roda o seu código no robô simulado
gear parar          # mata a simulação travada
```

## ⚠️ Horas grátis

Com 4-core você tem ~45 h/mês (com Education). **Pare o Codespace** ao terminar (github.com/codespaces → ··· → Stop) e não deixe vários criados.

**Ficou sem horas?** O mesmo ambiente roda no seu PC com Docker (veja o README do gear-lab) ou nos computadores do laboratório.

## Como estudar esta competência

As lições daqui são o **mapa**: explicam o porquê. A mão na massa está nos notebooks do lab (aulas 00 a 06). Faça os dois em paralelo.$licao$, $licao$[]$licao$::jsonb, 20
from public.modulos m
where m.codigo = 'ROS-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Montando o seu laboratório');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 2, 'Nós, tópicos e mensagens', 'texto', $licao$## A ideia central

No ROS, o software de um robô não é um programa gigante: são vários programas pequenos (**nós**) que trocam **mensagens** por canais com nome (**tópicos**).

- Nó da câmera **publica** imagens em `/camera/image_raw`.
- Seu nó de visão **assina** esse tópico, decide e **publica** comandos em `/cmd_vel`.
- O nó do motor assina `/cmd_vel` e gira as rodas.

Ninguém conhece ninguém: cada um só conhece o **nome e o tipo** do tópico. Amanhã você troca a visão por cor por um YOLO e nada mais muda. Esse desacoplamento é o superpoder do ROS.

## Ferramentas de linha de comando

```bash
ros2 node list                        # quem está rodando
ros2 topic list -t                    # tópicos e tipos
ros2 topic echo /cmd_vel              # espia mensagens
ros2 topic hz /ultrassom              # frequência
ros2 topic pub --once /cmd_vel geometry_msgs/msg/Twist "{linear: {x: 0.1}}"
ros2 interface show sensor_msgs/msg/Range   # estrutura de um tipo
ros2 run rqt_graph rqt_graph          # desenho do grafo
```

## Anatomia de um nó em Python

```python
import rclpy
from rclpy.node import Node
from std_msgs.msg import String

class NoOla(Node):
    def __init__(self):
        super().__init__("ola_gear")
        self.pub = self.create_publisher(String, "/gear/ola", 10)   # 10 = fila
        self.create_timer(1.0, self.publicar)                       # a cada 1 s

    def publicar(self):
        self.pub.publish(String(data="GEAR!"))

def main():
    rclpy.init()
    rclpy.spin(NoOla())    # fica chamando os callbacks
```

**Callbacks** são funções que o ROS chama quando algo acontece (timer venceu, mensagem chegou). Mesma regra do Arduino: callback **não pode demorar** nem ter `sleep`.

## Parâmetros

Configurações mudadas na hora de rodar, sem editar código:

```bash
gear run ex01 --ros-args -p nome:=Ana
```

## No lab

**Aula 02** + **exercício 01** (`gear check ex01`). Depois, leia o `no.py` do ex01 linha por linha: é o molde de todos os nós que você vai escrever.$licao$, $licao$[]$licao$::jsonb, 30
from public.modulos m
where m.codigo = 'ROS-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Nós, tópicos e mensagens');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 3, 'Movimento: /cmd_vel e cinemática diferencial', 'texto', $licao$## O contrato universal de robô móvel

Todo robô móvel no ROS recebe ordens pelo tópico `/cmd_vel`, mensagem `geometry_msgs/Twist`. Um robô diferencial usa dois campos:

- `linear.x` = **v** (m/s, para frente)
- `angular.z` = **w** (rad/s, **positivo = esquerda**, regra da mão direita com z para cima)

## Da ordem às rodas

Com **L** = distância entre as rodas e **r** = raio da roda:

```
w_esquerda = (v − w·L/2) / r
w_direita  = (v + w·L/2) / r
```

Girar parado (v = 0) = rodas em sentidos opostos. É o que o plugin DiffDrive do Gazebo faz, e o que o firmware do LAFVIN faria se recebesse v e w.

## Odometria

Integrando as rotações das rodas, o robô **estima** onde está (tópico `/odom`). É uma estimativa que **acumula erro**: escorregão, roda que não é perfeitamente redonda, aceleração limitada. Depois de alguns metros, já está errada.

## Malha aberta

O exercício 02 manda o robô andar um quadrado calculando **tempos** (reta = lado/v, giro = (π/2)/w). Funciona mais ou menos e nunca fecha perfeito. Essa frustração é proposital: é a motivação para sensores e malha fechada.

## Unidades: SI sempre

O ROS usa metros, segundos, radianos (REP-103). Nada de cm ou graus em mensagem. Converta na borda (no driver), nunca no meio.

## No lab

**Aula 03** + **exercício 02**. Rode `gear sim`, depois `gear run ex02`, e responda para você mesmo: por que o quadrado não fechou?$licao$, $licao$[]$licao$::jsonb, 30
from public.modulos m
where m.codigo = 'ROS-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Movimento: /cmd_vel e cinemática diferencial');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 4, 'Sensores, malha fechada e máquina de estados', 'texto', $licao$## Malha fechada

Medir o mundo e corrigir o comando continuamente. O exercício 03 usa o ultrassom (o HC-SR04 simulado publica `sensor_msgs/Range` em `/ultrassom`) para desviar de obstáculos.

## Máquina de estados (FSM)

O robô está sempre em **um** estado, e regras dizem quando trocar:

```
         distância < 0,30 m
 AVANÇAR ─────────────────► GIRAR
    ▲                          │
    └──────────────────────────┘
         distância > 0,50 m
```

Simples, previsível, fácil de depurar e de explicar para a banca de uma competição. A maioria dos robôs de competição é, no fundo, uma FSM bem feita.

## Histerese

Por que **dois** limiares (0,30 para entrar, 0,50 para sair)? Com um só, o ruído do sensor bem no limite faz o robô trocar de estado dezenas de vezes por segundo ("tremer"). A faixa entre os dois limiares absorve o ruído. Termostato de geladeira faz a mesma coisa.

## Leituras ruins

- **NaN**: leitura quebrada → pare por segurança.
- **Infinito**: nada à frente → caminho livre.

Tratar o caso ruim **explicitamente** é o que separa um robô de demonstração de um robô confiável.

## Lógica separada da "encanação"

A função `decidir(distancia, estado) → (v, w, novo_estado)` é Python puro, sem ROS. Por isso o corretor testa sem simulador, e a mesma lógica vai para o Arduino do LAFVIN quase linha por linha.

## No lab

**Aula 04** + **exercício 03**. Experimente depois: limiares iguais; `V_FRENTE = 0.4`; o mundo do labirinto (`gear sim mundo:=labirinto`).$licao$, $licao$[]$licao$::jsonb, 30
from public.modulos m
where m.codigo = 'ROS-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Sensores, malha fechada e máquina de estados');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 5, 'Visão: da imagem ao comando', 'texto', $licao$## O pipeline

```
câmera → BGR → HSV → máscara (cor-alvo = 1) → centroide → controle P → /cmd_vel
```

É o mesmo pipeline do AI Rover da GEAR, só que com visão "clássica" no lugar do YOLO.

## Por que HSV

Em RGB, a mesma cor muda inteira com a luz. Em HSV, o **H** (matiz) quase não muda, então filtrar por H é robusto. O âmbar da GEAR (#FF7A2F) tem H ≈ 11 na escala do OpenCV (0 a 179).

## Centroide

Média das colunas (cx) e linhas (cy) dos pixels acesos na máscara. A **área** (fração de pixels acesos) diz se o alvo está perto.

## Controle proporcional (P)

```
erro = (cx − largura/2) / (largura/2)     # −1 (esquerda) a +1 (direita)
w    = −Kp · erro                          # alvo à esquerda → girar à esquerda
v    = V_MAX · (1 − area / AREA_ALVO)      # mais perto → mais devagar
```

Kp alto demais = **oscilação** (zigue-zague). Esse é o gancho para o PID completo da CTL-01.

## Separar percepção de controle

Troque `centroide_mascara()` pelo centro da caixa do YOLO e `comando_seguir()` continua idêntico. É assim que se projeta sistema que evolui sem reescrever tudo.

## No lab

**Aula 05** + **exercício 04**. Veja a máscara ao vivo: `ros2 run rqt_image_view rqt_image_view /gear/mascara`. Arraste a bola no Gazebo e veja o robô ir atrás.

## Fechando a competência

Com os 4 exercícios aprovados no seu repositório, grave o ex03 rodando e envie a comprovação. A **aula 06** do lab já aponta o caminho para o Projeto de Validação (MOV-02).$licao$, $licao$[]$licao$::jsonb, 30
from public.modulos m
where m.codigo = 'ROS-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Visão: da imagem ao comando');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 6, 'Fixação: ROS 2', 'quiz', $licao$$licao$, $licao$[{"pergunta":"Num sistema ROS, como o nó de visão manda o robô andar?","opcoes":["Chamando uma função do nó do motor","Publicando mensagens Twist no tópico /cmd_vel, que o nó do motor assina","Escrevendo num arquivo compartilhado","Pela serial direto"],"correta":1},{"pergunta":"Qual comando mostra as mensagens que passam por um tópico?","opcoes":["ros2 node list","ros2 topic hz","ros2 topic echo","ros2 interface show"],"correta":2},{"pergunta":"No /cmd_vel, angular.z = +1.0 faz o robô:","opcoes":["Girar para a esquerda (anti-horário visto de cima)","Girar para a direita","Andar 1 m para frente","Subir"],"correta":0},{"pergunta":"Por que a FSM do desvio usa dois limiares (0,30 e 0,50)?","opcoes":["Para o robô andar mais rápido","Histerese: evita trocar de estado sem parar por causa do ruído perto do limite","Porque o sensor tem duas leituras","Não há motivo"],"correta":1},{"pergunta":"Por que filtrar cor em HSV e não em RGB?","opcoes":["HSV ocupa menos memória","O matiz (H) muda pouco com a iluminação, então a máscara fica mais robusta","A câmera só entrega HSV","RGB não tem a cor laranja"],"correta":1},{"pergunta":"A odometria diz que o robô voltou à origem, mas ele está a 20 cm dela. Isso é:","opcoes":["Bug certo no código","Normal: odometria acumula erro (escorregamento, aceleração, imprecisões)","Problema na câmera","Impossível"],"correta":1}]$licao$::jsonb, 15
from public.modulos m
where m.codigo = 'ROS-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Fixação: ROS 2');

-- MOV-02 · Projeto de Validação: do simulador ao chão (Fundamental, 5 lições)
insert into public.modulos (codigo, titulo, nivel, area, pontos, ordem, descricao, criterio_aceite, conteudo_url, duracao_estimada)
values ('MOV-02', 'Projeto de Validação: do simulador ao chão', 'Fundamental', 'Robótica Móvel', 60, 16, 'O fechamento da formação Fundamental. Você resolve o desafio do labirinto no GEAR Lab e leva o mesmo comportamento para um kit real, documentando como um projeto da GEAR. Recomendado depois de ROS-01 e MOV-01.', 'Repositório com (1) o pacote ROS 2 que resolve o labirinto no GEAR Lab, com vídeo; (2) o código que roda o mesmo comportamento de desvio em um kit real (LAFVIN ou OSOYOO), com vídeo; (3) README com arquitetura (diagrama da FSM), como rodar, resultados (tentativas, tempo, colisões) e uma seção "o que mudou do simulador para o real".', null, 115)
on conflict (codigo) do nothing;
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 1, 'O desafio', 'texto', $licao$## Parte 1: simulador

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

3 a 4 semanas, junto com as reuniões da formação.$licao$, $licao$[]$licao$::jsonb, 20
from public.modulos m
where m.codigo = 'MOV-02'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'O desafio');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 2, 'Arquitetura: uma FSM de três estados', 'texto', $licao$Antes de codar, desenhe. A arquitetura sugerida:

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

Só desviar pode fazer o robô andar em círculos no mesmo corredor. Ideias: girar sempre para o mesmo lado (**regra da mão na parede**), girar um ângulo aleatório, ou lembrar há quanto tempo está no mesmo estado. Teste e documente o que funcionou.$licao$, $licao$[]$licao$::jsonb, 30
from public.modulos m
where m.codigo = 'MOV-02'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Arquitetura: uma FSM de três estados');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 3, 'Sim2real: o que muda no robô de verdade', 'texto', $licao$O código que funciona perfeito no Gazebo **vai** falhar no chão. Isso não é fracasso: é engenharia. Os suspeitos de sempre:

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

Cada mudança e o resultado. Essa tabela vira a seção "simulador × real" do README, e é a parte que a revisão mais valoriza: mostra que você entendeu o que aconteceu.$licao$, $licao$[]$licao$::jsonb, 30
from public.modulos m
where m.codigo = 'MOV-02'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Sim2real: o que muda no robô de verdade');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 4, 'Documentar como a GEAR documenta', 'texto', $licao$Projeto sem documentação morre quando você se forma. O README do Projeto de Validação deve ter:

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

Aprovado o Projeto de Validação, você está pronto para a **Avaliação Técnica** e a **escolha de trilha** (Competição, Pesquisa ou Projetos). As competências do nível Principal estão liberadas: escolha as que combinam com a trilha que você quer.$licao$, $licao$[]$licao$::jsonb, 25
from public.modulos m
where m.codigo = 'MOV-02'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Documentar como a GEAR documenta');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 5, 'Fixação: projeto de validação', 'quiz', $licao$$licao$, $licao$[{"pergunta":"Por que usar um timer para decidir, em vez de decidir dentro do callback de cada sensor?","opcoes":["Para decidir num ritmo fixo, num lugar só, com as últimas leituras dos dois sensores","Porque callbacks não podem publicar mensagens","Para economizar bateria","Porque o timer é mais preciso que o sensor"],"correta":0},{"pergunta":"O robô real puxa para a direita, mas no Gazebo andava reto. Explicação mais provável?","opcoes":["Bug no código de desvio","Diferença real entre os motores (malha aberta); o simulador tem motores idênticos","O Gazebo está desatualizado","O ultrassom está invertido"],"correta":1},{"pergunta":"Qual destas frases é a melhor para a seção de resultados?","opcoes":["\"O robô funcionou muito bem na maioria das vezes.\"","\"8 de 10 tentativas com sucesso, tempo médio de 74 s, 3 colisões leves.\"","\"Funcionou.\"","\"Ficou ótimo, recomendo.\""],"correta":1},{"pergunta":"O HC-SR04 real dá picos esporádicos de leitura. Solução simples?","opcoes":["Ignorar o sensor","Filtro de mediana das últimas leituras","Aumentar a velocidade","Trocar por um sensor mais caro"],"correta":1}]$licao$::jsonb, 10
from public.modulos m
where m.codigo = 'MOV-02'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Fixação: projeto de validação');

-- ROS-02 · ROS 2 intermediário: pacotes, launch, serviços e ações (Principal, 6 lições)
insert into public.modulos (codigo, titulo, nivel, area, pontos, ordem, descricao, criterio_aceite, conteudo_url, duracao_estimada)
values ('ROS-02', 'ROS 2 intermediário: pacotes, launch, serviços e ações', 'Principal', 'ROS 2', 50, 10, 'Do "rodo um nó" para "monto um sistema". Pacotes Python e C++, launch files, parâmetros em YAML, serviços, ações, QoS, tempo simulado, rosbag e as ferramentas de depuração que você vai usar em todo projeto real.', 'Repositório com um pacote ROS 2 seu contendo: um launch que sobe pelo menos 3 nós com parâmetros vindos de YAML, um serviço e uma ação próprios (interfaces em pacote de interfaces), um nó em C++, e um rosbag curto gravado com o sistema rodando. README com rqt_graph e como reproduzir.', null, 170)
on conflict (codigo) do nothing;
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 1, 'Workspaces, pacotes e colcon', 'texto', $licao$## Workspace

```
meu_ws/
  src/          ← seus pacotes (cada um com package.xml)
  build/ install/ log/   ← gerados pelo colcon (fora do git)
```

```bash
cd meu_ws && colcon build --symlink-install
source install/setup.bash
```

`--symlink-install` faz o Python e os launch files serem lidos direto de `src/`: edita e roda, sem recompilar (C++ sempre recompila).

## Criando pacotes

```bash
ros2 pkg create --build-type ament_python meu_pkg --dependencies rclpy std_msgs
ros2 pkg create --build-type ament_cmake meu_pkg_cpp --dependencies rclcpp std_msgs
```

- **package.xml**: nome, versão, dependências (`<depend>`, `<exec_depend>`). O `rosdep` lê isso para instalar o que falta: `rosdep install --from-paths src -y --ignore-src`.
- **setup.py** (Python): `entry_points` dizem quais executáveis existem; `data_files` instalam launch, config, URDF.
- **CMakeLists.txt** (C++): `add_executable`, `ament_target_dependencies`, `install(...)`.

## Overlay e underlay

O `/opt/ros/jazzy` é o **underlay**; seu workspace é um **overlay** por cima. Pacote com o mesmo nome no overlay ganha. Útil para consertar um pacote oficial sem esperar o release.

## Truques do colcon

```bash
colcon build --packages-select meu_pkg     # só um
colcon build --packages-up-to meu_pkg      # ele e as dependências
colcon test && colcon test-result --verbose
```

## Erro clássico

"Package not found" logo depois de criar um pacote: faltou `colcon build` **e** `source install/setup.bash` neste terminal.$licao$, $licao$[]$licao$::jsonb, 30
from public.modulos m
where m.codigo = 'ROS-02'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Workspaces, pacotes e colcon');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 2, 'Launch files e parâmetros em YAML', 'texto', $licao$Subir 6 nós em 6 terminais não escala. O **launch** sobe o sistema inteiro com um comando.

```python
# launch/sistema.launch.py
from launch import LaunchDescription
from launch.actions import DeclareLaunchArgument
from launch.substitutions import LaunchConfiguration
from launch_ros.actions import Node
from ament_index_python.packages import get_package_share_directory
import os

def generate_launch_description():
    cfg = os.path.join(get_package_share_directory("meu_pkg"), "config", "params.yaml")
    return LaunchDescription([
        DeclareLaunchArgument("sim", default_value="true"),
        Node(package="meu_pkg", executable="desvio", parameters=[cfg, {"use_sim_time": LaunchConfiguration("sim")}]),
        Node(package="meu_pkg", executable="visao", remappings=[("imagem", "/camera/image_raw")]),
    ])
```

```yaml
# config/params.yaml
desvio:                 # nome do nó
  ros__parameters:
    limiar_perto: 0.30
    limiar_livre: 0.50
```

```bash
ros2 launch meu_pkg sistema.launch.py sim:=false
```

## O que dá para fazer no launch

- **Remapping**: o nó espera `imagem`, você liga em `/camera/image_raw` sem tocar no código.
- **Namespaces**: dois robôs iguais (`/robo1/cmd_vel`, `/robo2/cmd_vel`).
- **Incluir outros launch** (`IncludeLaunchDescription`), condições (`IfCondition`), eventos.
- O launch do `gear_sim` no GEAR Lab usa quase tudo isso: leia `src/gear_sim/launch/sim.launch.py`.

## Parâmetros dentro do nó

```python
self.declare_parameter("limiar_perto", 0.30)
lp = self.get_parameter("limiar_perto").value
```

Mudar ao vivo: `ros2 param set /desvio limiar_perto 0.4`. Para o nó reagir, registre um callback com `add_on_set_parameters_callback`.

## Regra

Número mágico no código vira parâmetro. Quem ajusta o robô na competição não deveria precisar recompilar.$licao$, $licao$[]$licao$::jsonb, 35
from public.modulos m
where m.codigo = 'ROS-02'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Launch files e parâmetros em YAML');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 3, 'Serviços e ações', 'texto', $licao$Tópico é **fluxo contínuo** (sensores, comandos). Mas às vezes você quer **pedir algo e ter resposta**.

| | Tópico | Serviço | Ação |
|---|---|---|---|
| Padrão | publica/assina | pedido → resposta | objetivo → feedback... → resultado |
| Duração | contínuo | rápido | longo, cancelável |
| Exemplo | /scan, /cmd_vel | "resete a odometria" | "navegue até (2, 3)" |

## Interfaces próprias

Crie um pacote **só de interfaces** (ament_cmake), com `msg/`, `srv/` e `action/`:

```
# srv/DefinirModo.srv
string modo
---
bool ok
string mensagem
```

```
# action/Girar.action
float64 angulo        # objetivo
---
float64 erro_final    # resultado
---
float64 restante      # feedback
```

No `CMakeLists.txt`: `rosidl_generate_interfaces(${PROJECT_NAME} "srv/DefinirModo.srv" "action/Girar.action")`.

## Servidor de serviço (Python)

```python
from meu_pkg_interfaces.srv import DefinirModo

self.create_service(DefinirModo, "definir_modo", self.ao_pedir_modo)

def ao_pedir_modo(self, req, resp):
    resp.ok = req.modo in ("explorar", "seguir")
    resp.mensagem = "feito" if resp.ok else "modo desconhecido"
    return resp
```

Chamar pelo terminal: `ros2 service call /definir_modo meu_pkg_interfaces/srv/DefinirModo "{modo: explorar}"`.

## Cuidado: deadlock

Chamar um serviço **de dentro de um callback** e esperar a resposta com `spin_until_future_complete` trava o nó (o executor está ocupado no seu callback). Use `call_async` com callback de resposta, ou um executor multithread com grupos de callback.

## Ações

Use `rclpy.action.ActionServer`. O cliente manda o objetivo, recebe feedback periódico e pode **cancelar**. É assim que o Nav2 recebe "vá até ali" (MOV-04). Exemplo oficial: tutorial "Writing an action server and client (Python)" na documentação do ROS 2.$licao$, $licao$[]$licao$::jsonb, 35
from public.modulos m
where m.codigo = 'ROS-02'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Serviços e ações');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 4, 'C++ no ROS 2 (o essencial)', 'texto', $licao$Python é ótimo para prototipar e para IA. **C++** entra quando importam desempenho e latência: drivers, controle a 1 kHz, processamento de nuvem de pontos. O Nav2 e o MoveIt são C++.

```cpp
#include <rclcpp/rclcpp.hpp>
#include <geometry_msgs/msg/twist.hpp>
#include <sensor_msgs/msg/range.hpp>

class Desvio : public rclcpp::Node {
public:
  Desvio() : Node("desvio_cpp") {
    limiar_ = declare_parameter("limiar_perto", 0.30);
    pub_ = create_publisher<geometry_msgs::msg::Twist>("cmd_vel", 10);
    sub_ = create_subscription<sensor_msgs::msg::Range>(
      "ultrassom", 10, [this](sensor_msgs::msg::Range::SharedPtr msg) {
        geometry_msgs::msg::Twist cmd;
        if (msg->range < limiar_) cmd.angular.z = 1.5; else cmd.linear.x = 0.15;
        pub_->publish(cmd);
      });
  }
private:
  double limiar_;
  rclcpp::Publisher<geometry_msgs::msg::Twist>::SharedPtr pub_;
  rclcpp::Subscription<sensor_msgs::msg::Range>::SharedPtr sub_;
};

int main(int argc, char ** argv) {
  rclcpp::init(argc, argv);
  rclcpp::spin(std::make_shared<Desvio>());
  rclcpp::shutdown();
}
```

No `CMakeLists.txt`:

```cmake
add_executable(desvio_cpp src/desvio.cpp)
ament_target_dependencies(desvio_cpp rclcpp geometry_msgs sensor_msgs)
install(TARGETS desvio_cpp DESTINATION lib/${PROJECT_NAME})
```

## O que estudar de C++ moderno

`auto`, referências, `std::shared_ptr`/`unique_ptr`, lambdas, `std::vector`. Se você sabe Python orientado a objetos, chega lá em poucas semanas com prática.

## Componentes

Em C++ dá para rodar vários nós no **mesmo processo** (composição) e trocar mensagens sem copiar memória. Importa para câmera e lidar em alta taxa.$licao$, $licao$[]$licao$::jsonb, 30
from public.modulos m
where m.codigo = 'ROS-02'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'C++ no ROS 2 (o essencial)');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 5, 'QoS, tempo e depuração', 'texto', $licao$## QoS: o "contrato de entrega"

Cada publisher/subscriber tem uma **Quality of Service**:

- **Reliability**: `RELIABLE` (reenvia até chegar) × `BEST_EFFORT` (perdeu, perdeu). Sensores costumam usar best effort: melhor a leitura nova do que a velha reenviada.
- **Durability**: `TRANSIENT_LOCAL` guarda a última mensagem para quem chegar depois (o `robot_description` e mapas usam isso).
- **History/Depth**: quantas mensagens guardar na fila.

**Incompatível = silêncio**: assinante RELIABLE num publisher BEST_EFFORT **não recebe nada**, sem erro óbvio. `ros2 topic info -v /topico` mostra o QoS dos dois lados. No Python: `from rclpy.qos import qos_profile_sensor_data`.

## Tempo

- Em simulação, todos os nós usam o relógio do simulador: parâmetro `use_sim_time:=true` e tópico `/clock`.
- Use sempre `self.get_clock().now()`, **nunca** `time.time()`, para o código funcionar igual em sim e no real (e com rosbag).

## rosbag: gravar e reproduzir

```bash
ros2 bag record /ultrassom /camera/image_raw /cmd_vel -o teste1
ros2 bag info teste1
ros2 bag play teste1 --clock     # repete, publicando o relógio gravado
```

Gravou uma falha no robô real? Agora você depura **em casa**, repetindo o mesmo cenário quantas vezes quiser. Indispensável em competição.

## Caixa de ferramentas de depuração

- `ros2 doctor` → checa o ambiente.
- `rqt_graph` → quem fala com quem.
- `rqt_console` → logs de todos os nós, com filtro por nível.
- `ros2 topic hz/bw/delay` → frequência, banda, atraso.
- **Foxglove** ou **PlotJuggler** → gráficos de qualquer campo ao longo do tempo.
- Logs com nível: `self.get_logger().debug/info/warn/error(...)` e `--ros-args --log-level debug`.

## Comunicação entre máquinas

Mesma rede + mesmo `ROS_DOMAIN_ID` = os nós se enxergam (DDS descobre sozinho). Wi-Fi de universidade costuma bloquear multicast: em robô real, use um roteador dedicado.$licao$, $licao$[]$licao$::jsonb, 30
from public.modulos m
where m.codigo = 'ROS-02'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'QoS, tempo e depuração');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 6, 'Fixação: ROS 2 intermediário', 'quiz', $licao$$licao$, $licao$[{"pergunta":"Você quer pedir \"resete a odometria\" e saber se deu certo. Qual mecanismo?","opcoes":["Tópico","Serviço","Ação","Parâmetro"],"correta":1},{"pergunta":"\"Navegue até (2, 3)\", com progresso e possibilidade de cancelar, é:","opcoes":["Um serviço","Um tópico","Uma ação","Um launch"],"correta":2},{"pergunta":"Seu assinante não recebe nada, mas `ros2 topic echo` mostra mensagens. Suspeito nº 1?","opcoes":["O nó travou","QoS incompatível (ex.: assinante RELIABLE e publisher BEST_EFFORT)","Falta source","O tópico está vazio"],"correta":1},{"pergunta":"Por que usar get_clock().now() em vez de time.time()?","opcoes":["Para seguir o relógio da simulação/rosbag quando use_sim_time está ativo","É mais rápido","time.time() não existe em Python 3","Para ter mais casas decimais"],"correta":0},{"pergunta":"Para que serve o remapping no launch?","opcoes":["Mudar o tipo de mensagem","Ligar o tópico que o nó espera a outro nome sem mudar o código","Duplicar o nó","Gravar um rosbag"],"correta":1}]$licao$::jsonb, 10
from public.modulos m
where m.codigo = 'ROS-02'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Fixação: ROS 2 intermediário');

-- MOV-03 · Cinemática, odometria, TF e URDF (Principal, 5 lições)
insert into public.modulos (codigo, titulo, nivel, area, pontos, ordem, descricao, criterio_aceite, conteudo_url, duracao_estimada)
values ('MOV-03', 'Cinemática, odometria, TF e URDF', 'Principal', 'Robótica Móvel', 40, 11, 'Como o robô sabe onde está e como ele descreve o próprio corpo. Modelos de locomoção, odometria por encoder e seus erros, a árvore de frames (TF2) e a descrição do robô em URDF/xacro, usando o gear_rover como exemplo.', 'Repositório com (1) a URDF/xacro de um kit da GEAR (LAFVIN 4WD ou OSOYOO) com sensores posicionados, abrindo no RViz com a árvore de TF correta (print do view_frames); (2) um nó de odometria que integra velocidades de roda e publica /odom e a TF odom→base_link, testado no GEAR Lab contra a odometria do simulador (gráfico do erro).', null, 140)
on conflict (codigo) do nothing;
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 1, 'Modelos de locomoção', 'texto', $licao$Cinemática é a geometria do movimento: dado o que as rodas fazem, como o robô se move (direta), e o contrário (inversa).

## Diferencial

Estado: (x, y, θ). Com velocidades das rodas ωe, ωd, raio r e distância entre rodas L:

```
v = r · (ωd + ωe) / 2
w = r · (ωd − ωe) / L
```

**Não holonômico**: não anda de lado. Para chegar a um ponto ao lado, precisa manobrar.

## Skid steer (LAFVIN 4WD)

Mesmo modelo do diferencial, mas as rodas **arrastam** para curvar. Na prática, use um **L efetivo** maior que o real (medido experimentalmente: mande girar 10 voltas e compare).

## Mecanum / omni (OSOYOO)

**Holonômico**: vx, vy e w independentes (MOV-01 tem a cinemática inversa). Ótimo para manobras; escorrega mais, odometria pior.

## Ackermann (carro)

Rodas da frente esterçam. Tem raio mínimo de curva. Modelo usado em carro autônomo e em competições como a F1TENTH.

## Atualizando a pose (integração)

A cada passo dt:

```python
x     += v * cos(theta) * dt
y     += v * sin(theta) * dt
theta += w * dt
```

Use o ponto médio do giro (θ + w·dt/2 no seno/cosseno) para menos erro, e normalize θ para [−π, π] com `atan2(sin θ, cos θ)`.$licao$, $licao$[]$licao$::jsonb, 30
from public.modulos m
where m.codigo = 'MOV-03'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Modelos de locomoção');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 2, 'Odometria: encoders e seus erros', 'texto', $licao$## Encoder

Conta pulsos enquanto a roda gira. Com **N pulsos por volta** (já contando a redução):

```
distância_roda = 2π r · (pulsos / N)
```

Encoders de quadratura (dois sinais defasados) dizem também o **sentido**. No Arduino, leia com **interrupções** (`attachInterrupt`), senão perde pulso em alta velocidade.

## Erros sistemáticos (sempre puxam para o mesmo lado)

- Raio real diferente do nominal (pneu gasto, peso).
- L efetivo diferente do medido.
- Rodas de diâmetros ligeiramente diferentes.

Corrigem-se com **calibração**. Método clássico: o UMBmark (andar quadrados nos dois sentidos e medir o erro de fechamento).

## Erros não sistemáticos (aleatórios)

Escorregões, piso irregular, impacto. Não dá para calibrar: só **fundir com outro sensor**.

## Por que a odometria sempre "deriva"

O erro de ângulo é o pior: 1° de erro no rumo vira 17 cm de erro lateral depois de 10 m. Por isso:

- **IMU** (giroscópio) corrige o ângulo no curto prazo.
- **Lidar/câmera** com mapa (SLAM, MOV-04) corrige no longo prazo.
- O pacote `robot_localization` faz essa fusão com um **filtro de Kalman estendido (EKF)**.

## No ROS

- `/odom` (`nav_msgs/Odometry`): pose + velocidade + **covariância** (o quanto confiar).
- TF `odom → base_link`.

O frame `odom` é **contínuo** (não pula) mas deriva. O frame `map` (MOV-04) não deriva, mas pode pular quando a localização corrige.$licao$, $licao$[]$licao$::jsonb, 30
from public.modulos m
where m.codigo = 'MOV-03'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Odometria: encoders e seus erros');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 3, 'TF2: a árvore de frames', 'texto', $licao$Todo sensor mede no **próprio** referencial: o lidar vê um obstáculo "1 m à frente **do lidar**". Para usar isso, você precisa saber onde o lidar está no robô, e onde o robô está no mundo. É isso que o **TF2** resolve.

## Os frames padrão (REP-105)

```
map → odom → base_footprint → base_link → camera_link → camera_optical_link
                                        → laser_link
                                        → roda_esq_link ...
```

- `map`: mundo fixo (vem da localização).
- `odom`: mundo contínuo (vem da odometria).
- `base_link`: o corpo do robô. Convenção: **x para frente, y para esquerda, z para cima**.
- Câmeras têm um frame "óptico" com **z para frente** (convenção de visão). Esquecer isso deixa a imagem girada no RViz.

## Estáticas × dinâmicas

- **Estáticas** (`/tf_static`): sensor parafusado no chassi. Publicadas pelo `robot_state_publisher` a partir da URDF.
- **Dinâmicas** (`/tf`): odometria, juntas que se mexem.

## Usando o TF no código

```python
from tf2_ros import Buffer, TransformListener
from tf2_geometry_msgs import do_transform_point

self.buffer = Buffer()
self.listener = TransformListener(self.buffer, self)
t = self.buffer.lookup_transform("base_link", "camera_link", rclpy.time.Time())
```

## Depurando

```bash
ros2 run tf2_tools view_frames          # gera PDF com a árvore
ros2 run tf2_ros tf2_echo odom base_link
```

Erros típicos: "frame does not exist" (ninguém publica), "extrapolation into the future" (relógios desencontrados; esqueceu `use_sim_time`?), dois nós publicando a mesma transformação (a árvore "pisca").

## Regra

Cada transformação tem **um único dono**. Uma árvore, sem ciclos.$licao$, $licao$[]$licao$::jsonb, 35
from public.modulos m
where m.codigo = 'MOV-03'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'TF2: a árvore de frames');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 4, 'URDF e xacro: o robô descrito em texto', 'texto', $licao$A **URDF** descreve o robô em XML: **links** (peças) e **joints** (como se ligam).

```xml
<link name="base_link">
  <visual>    <geometry><box size="0.20 0.13 0.05"/></geometry> </visual>
  <collision> <geometry><box size="0.20 0.13 0.05"/></geometry> </collision>
  <inertial>  <mass value="0.8"/> <inertia ixx="..." .../> </inertial>
</link>

<joint name="roda_esq_joint" type="continuous">
  <parent link="base_link"/> <child link="roda_esq_link"/>
  <origin xyz="0.04 0.0775 -0.005" rpy="0 0 0"/>
  <axis xyz="0 1 0"/>
</joint>
```

- **visual**: o que aparece. Pode ser malha (STL/DAE) exportada do CAD (CAD-01).
- **collision**: forma simples para física (caixas e cilindros são muito mais leves que malha).
- **inertial**: massa e inércia. Inércia errada = robô que voa ou treme no Gazebo.
- Joints: `fixed`, `continuous` (roda), `revolute` (com limites, braço), `prismatic` (linear).

## xacro: URDF sem repetição

```xml
<xacro:property name="raio_roda" value="0.0325"/>
<xacro:macro name="roda" params="nome y">
  ...
</xacro:macro>
<xacro:roda nome="esq" y="${separacao/2}"/>
<xacro:roda nome="dir" y="${-separacao/2}"/>
```

Variáveis, contas e macros. O `gear_rover.urdf.xacro` do GEAR Lab é um exemplo completo, com sensores e plugins do Gazebo comentados em português: use como modelo.

## Visualizar

```bash
xacro meu_robo.urdf.xacro > /tmp/r.urdf && check_urdf /tmp/r.urdf
ros2 launch urdf_tutorial display.launch.py model:=$PWD/meu_robo.urdf.xacro
```

O segundo abre RViz com sliders para mexer as juntas: ótimo para achar eixo invertido.

## Do RViz ao Gazebo

Para simular, acrescente nas tags `<gazebo>` os sensores e os plugins (DiffDrive, JointStatePublisher), e faça a ponte com `ros_gz_bridge`. Exatamente o que o `gear_sim` faz.$licao$, $licao$[]$licao$::jsonb, 35
from public.modulos m
where m.codigo = 'MOV-03'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'URDF e xacro: o robô descrito em texto');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 5, 'Fixação: cinemática e TF', 'quiz', $licao$$licao$, $licao$[{"pergunta":"Rodas: ωe = 2 rad/s, ωd = 4 rad/s, r = 0,05 m, L = 0,2 m. Quanto vale w?","opcoes":["0,15 rad/s","0,5 rad/s","1,0 rad/s","2,0 rad/s"],"correta":1,"explicacao":"w = r(ωd − ωe)/L = 0,05·2/0,2 = 0,5."},{"pergunta":"Qual erro de odometria cresce mais rápido em distância percorrida?","opcoes":["Erro no ângulo (rumo)","Erro na velocidade","Erro no tempo","Todos iguais"],"correta":0},{"pergunta":"Qual a convenção de eixos do base_link?","opcoes":["x para cima, y para frente","x para frente, y para a esquerda, z para cima","x para a direita, y para frente","Depende do robô"],"correta":1},{"pergunta":"Diferença entre os frames odom e map?","opcoes":["São iguais","odom é contínuo mas deriva; map não deriva, mas pode pular quando a localização corrige","map é só para drones","odom é sempre mais preciso"],"correta":1},{"pergunta":"O robô \"voa\" ou treme ao nascer no Gazebo. Primeiro suspeito na URDF?","opcoes":["A cor do material","Massa/inércia irreais ou colisões se sobrepondo","O nome dos links","O tamanho da malha visual"],"correta":1}]$licao$::jsonb, 10
from public.modulos m
where m.codigo = 'MOV-03'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Fixação: cinemática e TF');

-- CTL-01 · Controle PID na prática (Principal, 5 lições)
insert into public.modulos (codigo, titulo, nivel, area, pontos, ordem, descricao, criterio_aceite, conteudo_url, duracao_estimada)
values ('CTL-01', 'Controle PID na prática', 'Principal', 'Controle', 50, 12, 'O controlador que está em quase todo robô do mundo. Malha fechada, o que P, I e D fazem de verdade, sintonia, os problemas reais (saturação, windup, ruído na derivada) e implementação discreta em Python e C++, aplicada a velocidade de motor e a rumo.', 'Repositório com uma classe PID testada (pytest) com anti-windup, saturação e derivada filtrada; e um experimento (GEAR Lab ou kit real) controlando rumo ou velocidade, com gráficos de resposta ao degrau para pelo menos 3 sintonias diferentes e um parágrafo comparando sobressinal, tempo de acomodação e erro em regime.', null, 140)
on conflict (codigo) do nothing;
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 1, 'Malha fechada e o problema do controle', 'texto', $licao$Você quer que algo **siga um valor desejado** (setpoint): velocidade da roda = 2 rad/s, rumo = 90°, altitude do drone = 1,5 m. O mundo atrapalha: carga, atrito, vento, bateria caindo.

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

No exercício 04 do GEAR Lab: `w = −Kp · erro_horizontal`. E já viu o problema: Kp alto → zigue-zague. Agora vamos entender o porquê e consertar.$licao$, $licao$[]$licao$::jsonb, 30
from public.modulos m
where m.codigo = 'CTL-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Malha fechada e o problema do controle');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 2, 'P, I e D: o que cada termo faz', 'texto', $licao$```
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
- **PID**: quando precisa de tudo; drones usam PID em cascata por eixo.$licao$, $licao$[]$licao$::jsonb, 35
from public.modulos m
where m.codigo = 'CTL-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'P, I e D: o que cada termo faz');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 3, 'Implementação discreta (e os problemas reais)', 'texto', $licao$O computador não faz contas contínuas: ele roda a cada **dt**. Uma implementação que funciona no mundo real:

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

O loop de controle precisa ser bem mais rápido que a dinâmica: velocidade de motor 100–1000 Hz, rumo de robô 20–50 Hz.$licao$, $licao$[]$licao$::jsonb, 35
from public.modulos m
where m.codigo = 'CTL-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Implementação discreta (e os problemas reais)');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 4, 'Sintonia', 'texto', $licao$## Método manual (o que mais se usa)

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

Implemente a classe, teste com pytest (ex.: saturação respeitada, anti-windup não deixa a integral crescer saturado, erro zero em regime numa planta simulada simples) e rode 3 sintonias num experimento, com gráficos.$licao$, $licao$[]$licao$::jsonb, 30
from public.modulos m
where m.codigo = 'CTL-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Sintonia');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 5, 'Fixação: PID', 'quiz', $licao$$licao$, $licao$[{"pergunta":"Qual termo elimina o erro em regime permanente?","opcoes":["P","I","D","Nenhum"],"correta":1},{"pergunta":"O robô oscila em volta do rumo desejado. O que tende a ajudar?","opcoes":["Aumentar Kp","Aumentar Kd (ou reduzir Kp)","Aumentar Ki","Diminuir a frequência do loop"],"correta":1},{"pergunta":"O que é windup?","opcoes":["A integral cresce enquanto o atuador está saturado e depois causa um sobressinal enorme","O motor esquenta","O sensor perde leituras","O dt fica negativo"],"correta":0},{"pergunta":"Por que derivar a medida em vez do erro?","opcoes":["É mais preciso","Evita um pico enorme no comando quando o setpoint muda de repente","O erro não pode ser derivado","Para economizar memória"],"correta":1},{"pergunta":"Rumo atual 179°, desejado −179°. Qual é o erro correto?","opcoes":["−358°","2° (com wrap do ângulo)","358°","0°"],"correta":1}]$licao$::jsonb, 10
from public.modulos m
where m.codigo = 'CTL-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Fixação: PID');

-- VIS-01 · Visão computacional com OpenCV (Principal, 5 lições)
insert into public.modulos (codigo, titulo, nivel, area, pontos, ordem, descricao, criterio_aceite, conteudo_url, duracao_estimada)
values ('VIS-01', 'Visão computacional com OpenCV', 'Principal', 'Visão Computacional', 40, 13, 'Visão clássica, que roda em qualquer computador e é a base para entender a visão com IA: imagem como matriz, espaços de cor, filtros, bordas, morfologia, contornos, marcadores ArUco e calibração de câmera.', 'Repositório com um nó ROS 2 (ou script) que detecta e segue um objeto ou marcador ArUco numa câmera (GEAR Lab ou webcam), publicando a posição do alvo; inclui a calibração da sua câmera (matriz K e distorção, com o erro de reprojeção) e vídeo mostrando a detecção com as etapas intermediárias (máscara, contornos).', null, 140)
on conflict (codigo) do nothing;
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 1, 'Imagem é uma matriz', 'texto', $licao$Para o computador, uma imagem colorida é um array numpy de **altura × largura × 3**, com valores de 0 a 255.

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

Processar 1920×1080 custa ~27× mais que 320×240. Para controlar um robô, **320×240 a 30 fps** costuma valer mais que 1080p a 3 fps. Reduza com `cv2.resize` antes de processar.$licao$, $licao$[]$licao$::jsonb, 30
from public.modulos m
where m.codigo = 'VIS-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Imagem é uma matriz');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 2, 'Filtros, bordas e morfologia', 'texto', $licao$## Suavização (tirar ruído)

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

Faça sliders com `cv2.createTrackbar` para os limiares HSV e veja a máscara mudar em tempo real. Economiza horas de tentativa e erro.$licao$, $licao$[]$licao$::jsonb, 35
from public.modulos m
where m.codigo = 'VIS-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Filtros, bordas e morfologia');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 3, 'Contornos, blobs e features', 'texto', $licao$## Contornos: de pixels a objetos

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

Basta: ambiente controlado, alvo com cor/forma marcante, marcadores. Não basta: "detecte pessoas", "ache qualquer garrafa" em cenário variado. Aí entra o deep learning (VIS-02).$licao$, $licao$[]$licao$::jsonb, 30
from public.modulos m
where m.codigo = 'VIS-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Contornos, blobs e features');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 4, 'ArUco e calibração: medir o mundo com a câmera', 'texto', $licao$## Marcadores ArUco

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
- Estéreo, SLAM visual e medir distância com câmera.$licao$, $licao$[]$licao$::jsonb, 35
from public.modulos m
where m.codigo = 'VIS-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'ArUco e calibração: medir o mundo com a câmera');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 5, 'Fixação: OpenCV', 'quiz', $licao$$licao$, $licao$[{"pergunta":"Você mostrou uma imagem do OpenCV com matplotlib e ficou tudo azulado. Por quê?","opcoes":["O OpenCV usa BGR e o matplotlib espera RGB","A câmera está com defeito","Faltou normalizar para 0–1","O arquivo é JPEG"],"correta":0},{"pergunta":"Para tirar pontinhos brancos soltos de uma máscara, qual operação?","opcoes":["Abertura (erosão seguida de dilatação)","Fechamento","Canny","Threshold de Otsu"],"correta":0},{"pergunta":"Iluminação desigual estraga a limiarização da pista. Melhor opção?","opcoes":["Threshold global fixo","Threshold adaptativo","Aumentar a resolução","Converter para BGR"],"correta":1},{"pergunta":"O que a matriz intrínseca K contém?","opcoes":["A posição da câmera no robô","Distância focal em pixels e centro óptico","As cores médias da imagem","Os IDs dos marcadores"],"correta":1},{"pergunta":"Calibração com erro de reprojeção de 3 px. O que fazer?","opcoes":["Está ótima","Refazer com mais fotos e mais variadas (ângulos, distâncias, cantos da imagem)","Aumentar o brilho da tela","Ignorar a distorção"],"correta":1}]$licao$::jsonb, 10
from public.modulos m
where m.codigo = 'VIS-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Fixação: OpenCV');

-- VIS-02 · Detecção de objetos com YOLO, do dataset ao robô (Principal, 6 lições)
insert into public.modulos (codigo, titulo, nivel, area, pontos, ordem, descricao, criterio_aceite, conteudo_url, duracao_estimada)
values ('VIS-02', 'Detecção de objetos com YOLO, do dataset ao robô', 'Principal', 'Visão Computacional', 60, 14, 'Visão com deep learning aplicada: como uma CNN enxerga, rodar YOLO pronto, montar e anotar um dataset próprio, treinar, medir com mAP e colocar em tempo real no robô (o pipeline do AI Rover da GEAR). Recomendado também ter feito IA-01.', 'Repositório com (1) dataset próprio de pelo menos 1 classe com 200+ imagens anotadas (link do dataset ou amostra), (2) treino de um YOLO com as métricas (mAP50, mAP50-95, precisão, revocação) e matriz de confusão, (3) a detecção rodando ao vivo comandando um robô (GEAR Lab ou kit), com medição de FPS e latência ponta a ponta.', null, 160)
on conflict (codigo) do nothing;
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 1, 'Como uma rede convolucional enxerga', 'texto', $licao$Na VIS-01 você escolhia filtros à mão (Gaussiano, Canny). Uma **CNN** (rede neural convolucional) **aprende** os filtros a partir de exemplos.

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

Ninguém treina do zero. Você parte de um modelo **pré-treinado** no COCO (80 classes: pessoa, garrafa, carro...) e faz **ajuste fino** com as suas imagens. Com poucas centenas de imagens já sai algo útil.$licao$, $licao$[]$licao$::jsonb, 30
from public.modulos m
where m.codigo = 'VIS-02'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Como uma rede convolucional enxerga');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 2, 'YOLO pronto em 10 linhas', 'texto', $licao$Com a biblioteca **Ultralytics** (`pip install ultralytics`):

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

O Ultralytics é **AGPL-3.0**: uso acadêmico e projeto aberto, tudo certo. Produto fechado/comercial precisa de licença deles. Vale saber antes de entrar numa startup (ou numa competição com regras de código aberto).$licao$, $licao$[]$licao$::jsonb, 25
from public.modulos m
where m.codigo = 'VIS-02'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'YOLO pronto em 10 linhas');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 3, 'Dataset próprio: a parte que decide tudo', 'texto', $licao$Modelo bom com dataset ruim = modelo ruim. A maior parte do trabalho real está aqui.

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

~80% treino, ~20% validação (e um teste separado se der). **Imagens da mesma sequência de vídeo não podem cair em conjuntos diferentes**: a validação fica artificialmente boa e o robô falha no mundo real. Separe por sessão de gravação.$licao$, $licao$[]$licao$::jsonb, 35
from public.modulos m
where m.codigo = 'VIS-02'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Dataset próprio: a parte que decide tudo');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 4, 'Treinar e avaliar', 'texto', $licao$```python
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

Abra as imagens em que a rede errou. Quase sempre revelam algo do dataset (falta de fundo escuro, de objeto pequeno, anotação inconsistente). Corrigir o dataset rende mais que mexer em hiperparâmetro.$licao$, $licao$[]$licao$::jsonb, 30
from public.modulos m
where m.codigo = 'VIS-02'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Treinar e avaliar');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 5, 'Tempo real: latência, deploy e otimização', 'texto', $licao$## Latência ponta a ponta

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

Um nó assina `/camera/image_raw`, roda o modelo e publica `vision_msgs/Detection2DArray`. Outro nó decide. Separado assim, dá para trocar o detector sem mexer no controle.$licao$, $licao$[]$licao$::jsonb, 30
from public.modulos m
where m.codigo = 'VIS-02'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Tempo real: latência, deploy e otimização');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 6, 'Fixação: YOLO', 'quiz', $licao$$licao$, $licao$[{"pergunta":"O modelo tem precisão alta e revocação baixa. O que acontece no robô?","opcoes":["Vê objetos que não existem","Quase não erra quando detecta, mas deixa de ver muitos objetos reais","Funciona perfeitamente","Fica lento"],"correta":1},{"pergunta":"Validação ótima, robô real péssimo. Causa provável?","opcoes":["Frames quase iguais da mesma gravação caíram no treino e na validação, e/ou o dataset não parece com a câmera do robô","O mAP está mal calculado","Faltou GPU","O modelo é grande demais"],"correta":0},{"pergunta":"O que significa IoU de 0,5?","opcoes":["50% de confiança","A caixa prevista e a real se sobrepõem em metade da área da união","Metade das imagens acertou","Erro de 0,5 pixel"],"correta":1},{"pergunta":"Para reduzir a latência ponta a ponta no AI Rover, a primeira coisa a medir é:","opcoes":["O número de épocas do treino","Cada etapa do caminho (captura, Wi-Fi, inferência, comando) com timestamps","A cor do objeto","O tamanho do dataset"],"correta":1},{"pergunta":"Curva de validação subindo enquanto a de treino cai indica:","opcoes":["Underfitting","Overfitting","Learning rate perfeito","Dataset grande demais"],"correta":1}]$licao$::jsonb, 10
from public.modulos m
where m.codigo = 'VIS-02'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Fixação: YOLO');

-- EMB-02 · ESP32, comunicação e micro-ROS (Principal, 6 lições)
insert into public.modulos (codigo, titulo, nivel, area, pontos, ordem, descricao, criterio_aceite, conteudo_url, duracao_estimada)
values ('EMB-02', 'ESP32, comunicação e micro-ROS', 'Principal', 'Sistemas Embarcados', 50, 15, 'O elo entre o cérebro (PC, ROS, IA) e o corpo (motores e sensores). ESP32, barramentos (UART, I2C, SPI), Wi-Fi com TCP/UDP, como projetar um protocolo robusto com heartbeat e failsafe, e micro-ROS para colocar o microcontrolador direto na rede ROS 2. Recomendado ter feito ROS-01.', 'Repositório com firmware ESP32 que recebe comandos de velocidade por Wi-Fi (TCP/UDP ou micro-ROS) e publica telemetria (bateria, distância), com failsafe que para os motores após 500 ms sem comando, demonstrado em vídeo (desligar o PC/rede e o robô parar); README documentando o protocolo.', null, 165)
on conflict (codigo) do nothing;
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 1, 'ESP32: por que ele está em todo projeto', 'texto', $licao$| | Arduino Uno | ESP32 |
|---|---|---|
| CPU | 8 bits, 16 MHz, 1 núcleo | 32 bits, até 240 MHz, 2 núcleos |
| RAM | 2 KB | ~320 KB (+ PSRAM em alguns) |
| Rede | — | Wi-Fi + Bluetooth |
| Tensão dos pinos | 5 V | **3,3 V** (5 V queima!) |
| Preço | similar | similar |

Variações: **ESP32-S3** (USB nativo, instruções para IA leve), **ESP32-C3** (barato, RISC-V), **ESP32-CAM** (com câmera, usada no AI Rover).

## Programando

Arduino IDE ou PlatformIO com o "core" ESP32: quase todo código Arduino funciona. Por baixo roda o **FreeRTOS**, um sistema operacional de tempo real: dá para criar **tarefas** que rodam em paralelo (uma lê sensores, outra cuida da rede), cada uma com prioridade.

```cpp
void tarefaSensores(void*) {
  for (;;) { lerUltrassom(); vTaskDelay(pdMS_TO_TICKS(50)); }   // aqui "delay" não trava as outras tarefas
}
void setup() { xTaskCreatePinnedToCore(tarefaSensores, "sens", 4096, nullptr, 1, nullptr, 1); }
```

## ⚠️ Níveis lógicos

ESP32 é **3,3 V**. O ECHO do HC-SR04 sai em 5 V: use divisor de tensão ou conversor de nível. Ligar 5 V direto num pino de entrada pode matar o chip (ELE-02).

## Arquitetura típica na GEAR

```
PC (ROS 2, YOLO)  ⇄ Wi-Fi ⇄  ESP32  ⇄ UART ⇄  Arduino (motores, sensores)
```

Ou, mais simples e moderno: **só a ESP32** fazendo tudo do lado do robô.$licao$, $licao$[]$licao$::jsonb, 25
from public.modulos m
where m.codigo = 'EMB-02'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'ESP32: por que ele está em todo projeto');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 2, 'Barramentos: UART, I2C e SPI', 'texto', $licao$## UART (serial)

Dois fios (TX→RX, RX→TX) + GND. Ponto a ponto, assíncrono (os dois combinam a velocidade). É o que liga ESP32 ↔ Arduino e o PC ao robô por USB. A ESP32 tem 3 UARTs: use `Serial2` para não brigar com o USB de debug.

## I2C

Dois fios (**SDA** dados, **SCL** relógio) com **vários dispositivos** no mesmo barramento, cada um com um endereço (ex.: IMU MPU6050 em 0x68). Precisa de **resistores de pull-up** (muitos módulos já têm). Velocidade de 100–400 kHz. Típico para IMU, display OLED, sensores de distância a laser (VL53L0X).

```cpp
#include <Wire.h>
Wire.begin(21, 22);            // SDA, SCL na ESP32
// "scanner": tente Wire.beginTransmission(a) para a = 1..126 e veja quem responde
```

Dois sensores com o **mesmo endereço** no mesmo barramento = conflito. Soluções: pino de endereço alternativo, multiplexador (TCA9548A) ou desligar um pelo pino de enable.

## SPI

Quatro fios (MOSI, MISO, SCK, CS por dispositivo). Rápido (MHz), usado para cartão SD, displays maiores, alguns sensores e IMUs de alto desempenho.

## Escolhendo

| Precisa de... | Use |
|---|---|
| ligar dois processadores | UART |
| vários sensores lentos com poucos fios | I2C |
| muita velocidade | SPI |

## Fios longos e motores

I2C foi feito para distâncias curtas dentro de uma placa. Fio de 50 cm perto de motor gera erros intermitentes: fios curtos, trançados, e alimentação dos motores separada (ELE-02).$licao$, $licao$[]$licao$::jsonb, 30
from public.modulos m
where m.codigo = 'EMB-02'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Barramentos: UART, I2C e SPI');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 3, 'Wi-Fi, TCP e UDP', 'texto', $licao$## Conectar

```cpp
#include <WiFi.h>
WiFi.mode(WIFI_STA);
WiFi.begin("rede", "senha");
while (WiFi.status() != WL_CONNECTED) delay(200);   // aqui no setup, pode
Serial.println(WiFi.localIP());
```

Ou crie a própria rede (`WiFi.softAP("gear-rover", "senha123")`): ótimo em competição, onde o Wi-Fi do local é caótico.

## TCP × UDP

| | TCP | UDP |
|---|---|---|
| Entrega | garantida e em ordem | pode perder ou trocar a ordem |
| Conexão | sim (servidor/cliente) | não |
| Latência | maior, varia (retransmissões) | menor |
| Bom para | comandos que não podem se perder, configuração | stream de comandos de velocidade, telemetria |

Para controle contínuo, **UDP** costuma ser melhor: se um comando se perdeu, o próximo chega em 50 ms com o valor atualizado. Reenviar o velho (TCP) só atrasa. O AI Rover usa TCP, e funciona bem porque o volume é pequeno; meça no seu caso.

## Servidor TCP mínimo na ESP32

```cpp
WiFiServer servidor(3333);
WiFiClient cliente;
void setup() { /* conecta Wi-Fi */ servidor.begin(); }
void loop() {
  if (!cliente || !cliente.connected()) cliente = servidor.available();
  while (cliente && cliente.available()) processar(cliente.read());   // monta o JSON byte a byte
}
```

## Do lado do PC

```python
import socket, json
s = socket.create_connection(("192.168.4.1", 3333))
s.sendall(json.dumps({"N": 102, "D1": 1, "D2": 120}).encode())
```

## Wi-Fi é a parte frágil

Latência típica de 2–20 ms com picos de 100+ ms; interferência em ambiente cheio. **Projete supondo que a rede vai falhar.** É o assunto da próxima lição.$licao$, $licao$[]$licao$::jsonb, 35
from public.modulos m
where m.codigo = 'EMB-02'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Wi-Fi, TCP e UDP');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 4, 'Protocolo robusto: heartbeat e failsafe', 'texto', $licao$Um robô com motor ligado e sem comando é perigoso. Regra inegociável da GEAR: **o robô para sozinho se o cérebro sumir**.

## Failsafe (watchdog de comando)

```cpp
unsigned long ultimoComando = 0;
void aoReceberComando(float v, float w) { aplicar(v, w); ultimoComando = millis(); }
void loop() {
  receber();
  if (millis() - ultimoComando > 500) pararMotores();   // 500 ms sem comando → para
}
```

O lado do PC manda comandos (ou um "heartbeat") **mesmo quando nada muda**, por exemplo a 20 Hz. Sem isso, o failsafe para o robô à toa.

## Um bom protocolo tem

1. **Delimitação** clara de mensagem (`{...}` no JSON, ou cabeçalho + tamanho em binário).
2. **Identificador/sequência**: para saber a que comando a resposta se refere e detectar perda.
3. **Validação**: campos esperados, valores dentro dos limites (nunca confie no que chega).
4. **Checksum** em protocolos binários (CRC) para detectar corrupção.
5. **Resposta/telemetria**: o robô conta como está (bateria, modo, erros).
6. **Versão**: quando o protocolo mudar, os dois lados sabem.

## JSON × binário

JSON é legível e fácil de depurar (dá para mandar pelo terminal). Binário é menor e mais rápido de interpretar. Para comandos a 20 Hz, JSON é ótimo; para telemetria a 500 Hz, considere binário (ou micro-ROS).

## Testes que a revisão vai querer ver

- Desligar o Wi-Fi do PC com o robô andando → para em ≤ 0,5 s.
- Mandar lixo pela rede → nada acontece de errado.
- Mandar velocidade absurda (999) → é limitada.$licao$, $licao$[]$licao$::jsonb, 35
from public.modulos m
where m.codigo = 'EMB-02'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Protocolo robusto: heartbeat e failsafe');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 5, 'micro-ROS: o microcontrolador na rede ROS 2', 'texto', $licao$Em vez de inventar protocolo, o **micro-ROS** faz a ESP32 virar um **nó ROS 2 de verdade**: publica e assina tópicos com as mesmas mensagens (`Twist`, `Range`...).

## Como funciona

```
ESP32 (cliente micro-ROS)  ⇄ serial / Wi-Fi UDP ⇄  micro-ROS Agent (no PC)  ⇄  rede ROS 2
```

O **Agent** é um processo no PC que faz a ponte. Para o resto do sistema, a ESP32 é só mais um nó em `ros2 node list`.

```bash
# no PC (via docker, o jeito mais simples)
docker run -it --rm --net=host microros/micro-ros-agent:jazzy udp4 --port 8888
```

## No firmware

Bibliotecas: `micro_ros_arduino` ou `micro_ros_platformio`. A estrutura lembra o rclc (C):

```cpp
rclc_publisher_init_default(&pub, &no, ROSIDL_GET_MSG_TYPE_SUPPORT(sensor_msgs, msg, Range), "ultrassom");
rclc_subscription_init_default(&sub, &no, ROSIDL_GET_MSG_TYPE_SUPPORT(geometry_msgs, msg, Twist), "cmd_vel");
// executor chama o callback de cmd_vel; um timer publica a distância
```

Exemplos completos e oficiais: repositório `micro-ROS/micro_ros_arduino` (pasta examples) e o site micro.ros.org.

## Quando usar

- **Sim**: robô com ROS 2 no PC/Raspberry e sensores/motores na ESP32. Você ganha rosbag, RViz e as ferramentas de tudo que vem da placa.
- **Talvez não**: projeto pequeno sem ROS, ou memória muito apertada (cada publisher gasta RAM).

## Pegadinhas

- Versão do Agent e da biblioteca precisam bater com a distro (Jazzy).
- Reconexão: trate a perda do Agent (o exemplo de "reconnection" mostra como) e **mantenha o failsafe** de motores no firmware, independente do ROS.$licao$, $licao$[]$licao$::jsonb, 30
from public.modulos m
where m.codigo = 'EMB-02'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'micro-ROS: o microcontrolador na rede ROS 2');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 6, 'Fixação: ESP32 e comunicação', 'quiz', $licao$$licao$, $licao$[{"pergunta":"Você ligou o ECHO (5 V) do HC-SR04 direto num pino da ESP32. Risco?","opcoes":["Nenhum","Pode danificar a ESP32, que trabalha em 3,3 V","Só a leitura fica invertida","O sensor queima"],"correta":1},{"pergunta":"Dois sensores I2C com o mesmo endereço no mesmo barramento:","opcoes":["Funcionam normalmente","Conflitam; use endereço alternativo, multiplexador ou enable","Precisam de SPI","Precisam de mais pull-up"],"correta":1},{"pergunta":"Para mandar velocidade a 20 Hz por Wi-Fi, por que UDP costuma ser melhor que TCP?","opcoes":["Um comando perdido logo é substituído pelo próximo; retransmitir o velho só adiciona atraso","UDP é criptografado","TCP não funciona na ESP32","UDP garante a entrega"],"correta":0},{"pergunta":"O que é o failsafe de comando?","opcoes":["Reiniciar a ESP32 a cada 500 ms","Parar os motores se nenhum comando chegar dentro de um tempo limite","Mandar o mesmo comando duas vezes","Um fusível"],"correta":1},{"pergunta":"No micro-ROS, o que é o Agent?","opcoes":["O firmware da ESP32","Um processo no PC que faz a ponte entre o microcontrolador e a rede ROS 2","Um tipo de mensagem","Um sensor"],"correta":1}]$licao$::jsonb, 10
from public.modulos m
where m.codigo = 'EMB-02'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Fixação: ESP32 e comunicação');

-- ELE-02 · Eletrônica de robôs: energia, motores e placas (Principal, 5 lições)
insert into public.modulos (codigo, titulo, nivel, area, pontos, ordem, descricao, criterio_aceite, conteudo_url, duracao_estimada)
values ('ELE-02', 'Eletrônica de robôs: energia, motores e placas', 'Principal', 'Eletrônica', 40, 16, 'O que faz um robô funcionar fora da bancada: baterias e BMS, reguladores (linear e buck), drivers de motor e ruído, níveis lógicos, aterramento, proteções e a primeira placa de circuito impresso no KiCad.', 'Esquemático e PCB no KiCad (repositório com os arquivos e PDFs) da eletrônica de um robô simples (bateria, proteção contra inversão, regulador, driver de motor, conector para microcontrolador e sensores), com uma planilha de orçamento de corrente justificando bateria, regulador e trilhas.', null, 135)
on conflict (codigo) do nothing;
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 1, 'Baterias e orçamento de energia', 'texto', $licao$## Química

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

Divisor de tensão na entrada analógica (ELE-01) e um alarme no firmware: abaixo do limite, o robô avisa e para. O LAFVIN faz isso.$licao$, $licao$[]$licao$::jsonb, 30
from public.modulos m
where m.codigo = 'ELE-02'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Baterias e orçamento de energia');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 2, 'Reguladores e distribuição de energia', 'texto', $licao$A bateria varia (12,6 V cheia → 10 V quase vazia) e os circuitos querem tensão **fixa**.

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
- Fios de motor curtos e trançados, longe dos sinais.$licao$, $licao$[]$licao$::jsonb, 30
from public.modulos m
where m.codigo = 'ELE-02'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Reguladores e distribuição de energia');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 3, 'Drivers de motor, níveis lógicos e sinais', 'texto', $licao$## Escolhendo um driver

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

GND não é "zero ideal": corrente grande passando num fio de GND fino cria tensão nele. Se o GND do motor e o do sensor dividem o mesmo trecho de fio, o sensor "vê" o motor. Ligação em **estrela** (cada bloco com seu fio até um ponto comum) e trilhas de GND largas resolvem.$licao$, $licao$[]$licao$::jsonb, 30
from public.modulos m
where m.codigo = 'ELE-02'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Drivers de motor, níveis lógicos e sinais');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 4, 'Primeira PCB no KiCad', 'texto', $licao$Protoboard e jumper soltam com a vibração do robô. Para algo que vai para competição, faça uma **placa de circuito impresso**. O **KiCad** é gratuito e profissional.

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

Documentação e tutoriais oficiais em kicad.org (seção "Getting Started").$licao$, $licao$[]$licao$::jsonb, 35
from public.modulos m
where m.codigo = 'ELE-02'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Primeira PCB no KiCad');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 5, 'Fixação: eletrônica de robôs', 'quiz', $licao$$licao$, $licao$[{"pergunta":"Regulador linear de 12 V para 5 V fornecendo 1 A dissipa quanto?","opcoes":["1 W","5 W","7 W","12 W"],"correta":2,"explicacao":"P = (12 − 5) × 1 = 7 W de calor."},{"pergunta":"O robô reinicia quando os motores arrancam. Causa mais provável?","opcoes":["Bug no código","Queda de tensão/ruído dos motores na alimentação da lógica","Wi-Fi fraco","Bateria cheia demais"],"correta":1},{"pergunta":"Uma LiPo 3S totalmente carregada tem aproximadamente:","opcoes":["3,7 V","11,1 V","12,6 V","14,8 V"],"correta":2},{"pergunta":"Para que serve o capacitor de 100 nF colado no pino de alimentação de um chip?","opcoes":["Desacoplamento: absorve os picos de corrente locais e estabiliza a alimentação","Aumentar a tensão","Proteger contra inversão","Medir a corrente"],"correta":0},{"pergunta":"Ao escolher um driver de motor, qual corrente usar como referência?","opcoes":["A corrente média em vazio","A corrente de pico com o motor travado","A corrente da bateria","20 mA"],"correta":1}]$licao$::jsonb, 10
from public.modulos m
where m.codigo = 'ELE-02'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Fixação: eletrônica de robôs');

-- MEC-01 · Mecânica para robôs: motores, transmissão e estrutura (Principal, 5 lições)
insert into public.modulos (codigo, titulo, nivel, area, pontos, ordem, descricao, criterio_aceite, conteudo_url, duracao_estimada)
values ('MEC-01', 'Mecânica para robôs: motores, transmissão e estrutura', 'Principal', 'Mecânica', 40, 17, 'Escolher o motor certo pela conta e não pelo chute. Torque, potência, redução, tipos de motor (DC, servo, passo, brushless), transmissões, materiais, fixações e impressão 3D funcional para robótica.', 'Memorial de cálculo (PDF ou Markdown no repositório) dimensionando os motores de um robô definido por você (massa, velocidade, rampa e aceleração desejadas), com escolha justificada de motor e redução a partir de datasheets reais, e uma peça mecânica do robô impressa e testada (fotos + o que mudou entre versões).', null, 140)
on conflict (codigo) do nothing;
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 1, 'Torque, potência e redução', 'texto', $licao$## Torque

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

**η** (eficiência) de caixas de engrenagens plásticas baratas pode ficar em 50–70%. Motores DC giram rápido demais para roda direta; por isso os kits usam motores com caixa de redução (as amarelas, tipicamente ~1:48).$licao$, $licao$[]$licao$::jsonb, 30
from public.modulos m
where m.codigo = 'MEC-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Torque, potência e redução');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 2, 'Dimensionando o motor de um robô', 'texto', $licao$Exemplo completo: robô de **3 kg**, rodas de **r = 0,05 m**, 2 motores, quer andar a **0,8 m/s**, subir rampa de **10°** e acelerar a **1 m/s²**.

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

Faça numa planilha: muda a massa ou a rampa e tudo se recalcula. É exatamente o memorial da comprovação.$licao$, $licao$[]$licao$::jsonb, 35
from public.modulos m
where m.codigo = 'MEC-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Dimensionando o motor de um robô');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 3, 'Tipos de motor', 'texto', $licao$| Motor | Controle | Bom para | Cuidado |
|---|---|---|---|
| **DC escovado + redução** | PWM + ponte H, encoder para malha fechada | rodas de robôs pequenos e médios | escovas gastam; precisa de encoder para precisão |
| **Servo de hobby** | pulso de posição | girar sensor, garras, juntas leves | pouca precisão, plástico; servo "360" não tem posição |
| **Servo inteligente** (Dynamixel, Feetech) | barramento digital, posição e torque | braços e humanoides | mais caro |
| **Passo (stepper)** | pulsos (driver A4988, TMC2209) | impressoras 3D, eixos de precisão | perde passo com carga; consome corrente mesmo parado |
| **Brushless (BLDC)** | ESC | drones, robôs rápidos, alto desempenho | precisa de ESC; baixa velocidade exige controle FOC |

## Encoder

Sem encoder o motor DC é "cego". Com ele você fecha a malha de velocidade (CTL-01) e tem odometria (MOV-03). Ao comprar, prefira motores que já vêm com encoder de quadratura.

## Backlash (folga)

Engrenagens têm folga: ao inverter o sentido, o eixo de saída "anda em vão" um pouco. Atrapalha controle de posição. Caixas planetárias e harmônicas têm menos folga (e custam mais).$licao$, $licao$[]$licao$::jsonb, 30
from public.modulos m
where m.codigo = 'MEC-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Tipos de motor');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 4, 'Estrutura, fixação e impressão 3D funcional', 'texto', $licao$## Materiais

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

A primeira versão de qualquer peça vai errar. Imprima, teste, anote, ajuste. Documente as versões (v1 quebrou aqui → v2 com nervura): é o que a comprovação pede.$licao$, $licao$[]$licao$::jsonb, 35
from public.modulos m
where m.codigo = 'MEC-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Estrutura, fixação e impressão 3D funcional');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 5, 'Fixação: mecânica', 'quiz', $licao$$licao$, $licao$[{"pergunta":"Uma redução de 1:30 com eficiência de 70% faz o torque de saída ficar:","opcoes":["30 vezes menor","Cerca de 21 vezes maior","30 vezes maior, exatamente","Igual"],"correta":1},{"pergunta":"Robô de 2 kg numa rampa de 30° (sen 30° = 0,5), g ≈ 10. Força só da rampa?","opcoes":["2 N","10 N","20 N","5 N"],"correta":1,"explicacao":"F = m·g·sen θ = 2 × 10 × 0,5."},{"pergunta":"Por que não operar o motor DC perto do stall?","opcoes":["Corrente máxima e aquecimento: o motor (e o driver) sofrem e a eficiência é baixa","Ele gira rápido demais","O encoder para de funcionar","O torque some"],"correta":0},{"pergunta":"Qual motor é mais indicado para girar uma garra até um ângulo, com pouca carga?","opcoes":["Brushless com ESC","Servo","DC sem encoder","Passo sem driver"],"correta":1},{"pergunta":"Peça em PLA vai ficar num robô exposto ao sol de verão. Risco?","opcoes":["Nenhum","Deformar: o PLA amolece por volta de 55 °C","Ficar mais rígido","Conduzir eletricidade"],"correta":1}]$licao$::jsonb, 10
from public.modulos m
where m.codigo = 'MEC-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Fixação: mecânica');

-- CAD-01 · CAD para robótica (Principal, 5 lições)
insert into public.modulos (codigo, titulo, nivel, area, pontos, ordem, descricao, criterio_aceite, conteudo_url, duracao_estimada)
values ('CAD-01', 'CAD para robótica', 'Principal', 'CAD', 40, 18, 'Modelagem paramétrica de peças e montagens de robô (Onshape ou FreeCAD), projeto pensado para impressão 3D e corte, desenho técnico e o caminho do CAD para a simulação (exportar malhas e URDF).', 'Link do documento CAD (Onshape público ou arquivos FreeCAD no repositório) com a montagem completa de um robô ou subsistema (mínimo 5 peças próprias + componentes comprados importados), totalmente parametrizado (mudar uma medida principal atualiza tudo), com a URDF gerada a partir dele abrindo no RViz.', null, 130)
on conflict (codigo) do nothing;
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 1, 'Modelagem paramétrica: pensar em intenção', 'texto', $licao$CAD paramétrico não é "desenhar": é **descrever a intenção** de projeto. Se a distância entre rodas mudar de 155 para 170 mm, o chassi, os furos e o suporte do motor devem se ajustar sozinhos.

## Ferramentas

- **Onshape**: no navegador, grátis para estudantes (plano Education) e com colaboração em tempo real. Ótimo para equipe.
- **FreeCAD**: livre e offline. A versão 1.0 resolveu muitas dores antigas.
- **Fusion** (licença educacional) e **SolidWorks** (comum na indústria): mesmos conceitos.

## O fluxo básico

1. **Esboço (sketch)** 2D num plano.
2. **Restrições** (constraints): horizontal, perpendicular, coincidente, simétrico, igual... e **cotas**.
3. Esboço **totalmente definido** (sem nada "solto"): no Onshape as linhas ficam pretas; no FreeCAD, verdes.
4. **Feature** 3D: extrusão, revolução, furo, filete, chanfro, padrão (pattern), espelho.

## Variáveis

Crie variáveis para as medidas principais (`#separacao_rodas = 155 mm`, `#espessura = 3 mm`) e use-as nas cotas. Isso é o que torna o modelo realmente paramétrico.

## Árvore de features

A ordem importa: um furo depende da face onde foi feito. Nomeie features importantes ("Furos_motor") e evite depender de arestas de filetes (são as primeiras a "quebrar" quando algo muda).$licao$, $licao$[]$licao$::jsonb, 30
from public.modulos m
where m.codigo = 'CAD-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Modelagem paramétrica: pensar em intenção');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 2, 'Montagens e componentes comprados', 'texto', $licao$## Montagem

Peças posicionadas com **mates/restrições** que imitam a realidade: fixo (rigid), revoluto (eixo da roda), deslizante. Com a montagem você:

- confere se tudo cabe e se nada colide (interferência);
- simula o movimento das juntas;
- calcula massa e centro de massa (com materiais atribuídos).

## Não modele o que dá para baixar

Motores, servos, rolamentos, placas, parafusos: quase todos têm modelo pronto no site do fabricante, no **GrabCAD** ou no catálogo do próprio Onshape. Importe em **STEP**. Modelar o Raspberry Pi do zero é perda de tempo; posicionar os furos de fixação dele certo é o que importa.

## Top-down: projetar a partir da montagem

Para robôs, desenhe primeiro um **esboço de layout** (posição de rodas, bateria, placa, sensores) e derive as peças dele. Quando o layout muda, as peças acompanham.

## Centro de massa

Bateria é a peça mais pesada: coloque **baixa e centralizada**. Centro de massa alto e longe das rodas tomba o robô na frenagem e prejudica a tração.$licao$, $licao$[]$licao$::jsonb, 30
from public.modulos m
where m.codigo = 'CAD-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Montagens e componentes comprados');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 3, 'Projeto para fabricação (DFM)', 'texto', $licao$O modelo bonito que não dá para fabricar não serve. Para cada processo:

## Impressão 3D (FDM)

- Evite **balanços** acima de ~45° sem suporte; chanfre em vez de filete no lado de baixo.
- Furos verticais saem melhores que horizontais (horizontais ficam ovais: use furo em gota).
- Paredes múltiplas de 0,4 mm (largura do bico). Nada mais fino que ~1,2 mm em peça estrutural.
- Folgas de encaixe de 0,2–0,4 mm (MEC-01); insertos de latão para parafusos.
- Divida peças grandes em partes que caibam na mesa e encaixem com pinos ou parafusos.

## Corte a laser (MDF, acrílico)

- Projete em **chapas planas** (exporte DXF da face).
- Encaixes tipo "dente" (finger joint) com a espessura **real** da chapa (meça!).
- O laser remove material (kerf ~0,1–0,2 mm): compense em encaixes apertados.

## Desenho técnico

Para quem vai fabricar (ou para você daqui a 6 meses): vistas, cotas essenciais, tolerâncias e material. O CAD gera a partir do modelo.

## Revisão

Antes de fabricar, peça para outra pessoa abrir o modelo e procurar: furo sem acesso para chave, cabo sem caminho, conector sem espaço, parafuso que não alcança.$licao$, $licao$[]$licao$::jsonb, 30
from public.modulos m
where m.codigo = 'CAD-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Projeto para fabricação (DFM)');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 4, 'Do CAD para a simulação', 'texto', $licao$O mesmo modelo pode virar o gêmeo digital do robô no Gazebo, como o `gear_rover` do GEAR Lab (que foi feito com formas simples).

## Malhas

Exporte cada peça (ou grupo) em **STL** (geometria) ou **DAE/glTF** (com cor). Use as malhas no `<visual>` da URDF; no `<collision>`, prefira caixas e cilindros (muito mais leves para a física). Simplifique malhas muito detalhadas (Blender ou MeshLab).

## Coordenadas

- Unidades: URDF é em **metros**; CAD costuma exportar em mm (malha 1000 vezes maior: robô gigante no Gazebo).
- Eixos: no ROS, x para frente e z para cima (MOV-03). Alinhe a origem da peça com a junta.

## Exportação automática

- **onshape-to-robot**: gera URDF/SDF a partir de uma montagem do Onshape (as juntas viram joints, a massa e a inércia vêm dos materiais).
- **SolidWorks to URDF Exporter**: plugin oficial antigo do ROS para SolidWorks.
- No FreeCAD, a bancada **CROSS** ajuda a montar robôs para ROS.

## Fechando o ciclo

Mudou o chassi no CAD → reexporta → a simulação já reflete a massa e o formato novos. Projeto mecânico e software passam a evoluir juntos, que é exatamente o que um time de competição precisa.$licao$, $licao$[]$licao$::jsonb, 30
from public.modulos m
where m.codigo = 'CAD-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Do CAD para a simulação');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 5, 'Fixação: CAD', 'quiz', $licao$$licao$, $licao$[{"pergunta":"O que significa um esboço \"totalmente definido\"?","opcoes":["Que tem cor","Que todas as posições e medidas estão fixadas por restrições e cotas, sem nada solto","Que já foi extrudado","Que foi exportado em STL"],"correta":1},{"pergunta":"Sua malha apareceu 1000 vezes maior no Gazebo. Causa provável?","opcoes":["Exportou em milímetros e a URDF espera metros","A inércia está errada","Faltou a colisão","O Gazebo está desatualizado"],"correta":0},{"pergunta":"Para a geometria de colisão da URDF, o melhor é:","opcoes":["A malha mais detalhada possível","Formas simples (caixas, cilindros) que aproximam a peça","Não ter colisão","A mesma malha visual"],"correta":1},{"pergunta":"Onde colocar a bateria num robô móvel?","opcoes":["No topo, para facilitar a troca","Baixa e centralizada entre as rodas","Na frente, como contrapeso","Tanto faz"],"correta":1},{"pergunta":"Furo horizontal impresso em FDM saiu oval. Uma solução no CAD:","opcoes":["Aumentar o infill","Desenhar furo em formato de gota (teardrop)","Imprimir mais rápido","Usar PLA"],"correta":1}]$licao$::jsonb, 10
from public.modulos m
where m.codigo = 'CAD-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Fixação: CAD');

-- IA-01 · Machine learning e redes neurais (Principal, 5 lições)
insert into public.modulos (codigo, titulo, nivel, area, pontos, ordem, descricao, criterio_aceite, conteudo_url, duracao_estimada)
values ('IA-01', 'Machine learning e redes neurais', 'Principal', 'IA', 50, 19, 'A base de toda a IA que a GEAR usa (visão com YOLO, aprendizado por reforço). O que é aprender com dados, regressão e classificação, avaliação honesta, redes neurais e backpropagation, e PyTorch na prática, com exemplos de dados de robô.', 'Notebook (Colab ou repositório) que treina em PyTorch uma rede para um problema com dados de robô ou sensores (ex.: classificar o tipo de piso pela IMU, prever a distância a partir de leituras ruidosas), com divisão treino/validação/teste, curvas de perda, comparação com um baseline simples e análise dos erros.', null, 140)
on conflict (codigo) do nothing;
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 1, 'O que significa "aprender com dados"', 'texto', $licao$Programação clássica: você escreve as regras. Machine learning: você dá **exemplos** e o algoritmo **ajusta parâmetros** para acertar esses exemplos, esperando que acerte também os novos.

## Os três tipos

- **Supervisionado**: exemplos com resposta (imagem → "garrafa"). Regressão (número) e classificação (categoria).
- **Não supervisionado**: sem resposta; achar estrutura (agrupar leituras parecidas, reduzir dimensão).
- **Por reforço**: um agente age, recebe recompensa e aprende a política (RL-01).

## A receita de todo modelo supervisionado

1. **Modelo** com parâmetros θ: f(x; θ) → previsão.
2. **Função de perda**: quão errada é a previsão (erro quadrático para números, entropia cruzada para classes).
3. **Otimização**: mudar θ para diminuir a perda nos dados de treino (gradiente descendente).

## Gradiente descendente em uma frase

A derivada da perda em relação a cada parâmetro diz para que lado a perda cresce; ande um passinho (**learning rate**) no sentido contrário. Repita milhares de vezes.

```python
# regressão linear "na mão": y ≈ a·x + b
for passo in range(1000):
    pred = a * x + b
    erro = pred - y
    a -= lr * (2 * erro * x).mean()
    b -= lr * (2 * erro).mean()
```

## Generalização: o objetivo de verdade

Acertar o treino é fácil (é só decorar). O que importa é acertar dados **que o modelo nunca viu**. Todo o resto desta competência gira em volta disso.$licao$, $licao$[]$licao$::jsonb, 30
from public.modulos m
where m.codigo = 'IA-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'O que significa "aprender com dados"');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 2, 'Avaliar sem se enganar', 'texto', $licao$## Treino, validação e teste

- **Treino**: o modelo aprende aqui.
- **Validação**: você escolhe hiperparâmetros e compara versões olhando aqui.
- **Teste**: só no fim, **uma vez**, para reportar o número honesto.

Se você ajusta olhando o teste, ele vira validação e o número fica otimista.

## Vazamento de dados (data leakage)

O erro mais comum e mais perigoso: informação do teste "vaza" para o treino.

- Dados de série temporal embaralhados (o modelo vê o futuro).
- Frames vizinhos do mesmo vídeo em conjuntos diferentes (VIS-02).
- Normalizar usando média e desvio do conjunto **inteiro** antes de dividir.

## Overfitting × underfitting

- **Underfitting**: erro alto no treino e na validação. Modelo simples demais ou treinou pouco.
- **Overfitting**: treino ótimo, validação ruim. Decorou. Remédios: mais dados, aumento de dados, regularização (weight decay, dropout), modelo menor, early stopping.

## Métricas

- Regressão: **MAE** (erro médio absoluto, na unidade do problema: "erro médio de 3 cm") e RMSE.
- Classificação: acurácia **engana com classes desbalanceadas** (99% "sem obstáculo" → modelo que sempre diz "sem obstáculo" tem 99%). Use precisão, revocação, F1 e matriz de confusão.

## Baseline sempre

Antes da rede neural, teste o simples: a média, uma regra, uma regressão linear, uma árvore de decisão (scikit-learn). Se a rede não ganhar do baseline, algo está errado, ou o problema não precisa de rede.$licao$, $licao$[]$licao$::jsonb, 30
from public.modulos m
where m.codigo = 'IA-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Avaliar sem se enganar');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 3, 'Redes neurais e backpropagation', 'texto', $licao$## O neurônio

Soma ponderada das entradas + viés, passada por uma **ativação** não linear:

```
saída = ativação(w1·x1 + w2·x2 + ... + b)
```

Sem a não linearidade, empilhar camadas seria só uma grande regressão linear. Com **ReLU** (`max(0, x)`), a rede aproxima praticamente qualquer função.

## Camadas e profundidade

Uma **MLP** (perceptron multicamadas) é: entrada → camadas ocultas → saída. "Profunda" = muitas camadas. Cada camada transforma a representação; as últimas ficam especializadas na tarefa.

## Backpropagation

Para treinar, precisamos da derivada da perda em relação a **cada** peso (milhões). A **regra da cadeia** do cálculo, aplicada de trás para frente pela rede, calcula todas de uma vez de forma eficiente. Os frameworks (PyTorch) fazem isso sozinhos com **autograd**: você escreve só o "para frente".

## Otimizadores e hiperparâmetros

- **SGD** com momentum, **Adam** (o padrão para começar, lr ≈ 1e-3).
- **Batch**: quantos exemplos por passo (16–256).
- **Época**: uma passada por todo o treino.
- **Learning rate** é o hiperparâmetro mais importante: alto demais diverge (perda vira NaN), baixo demais não sai do lugar.

## Arquiteturas que você vai encontrar

| Arquitetura | Para | Onde aparece na GEAR |
|---|---|---|
| MLP | dados tabulares, vetores | políticas de RL simples |
| CNN | imagens | YOLO (VIS-02) |
| RNN/LSTM | sequências | sinais de sensores ao longo do tempo |
| Transformer | sequências, imagens, linguagem | modelos de visão e linguagem, robôs que seguem instruções |$licao$, $licao$[]$licao$::jsonb, 35
from public.modulos m
where m.codigo = 'IA-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Redes neurais e backpropagation');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 4, 'PyTorch na prática', 'texto', $licao$```python
import torch, torch.nn as nn
from torch.utils.data import TensorDataset, DataLoader

# dados: X (N × 6 leituras da IMU), y (N, classe do piso: 0 liso, 1 tapete, 2 grama)
X_tr, y_tr = torch.tensor(Xtr, dtype=torch.float32), torch.tensor(ytr)
dl = DataLoader(TensorDataset(X_tr, y_tr), batch_size=64, shuffle=True)

modelo = nn.Sequential(
    nn.Linear(6, 64), nn.ReLU(),
    nn.Linear(64, 64), nn.ReLU(),
    nn.Linear(64, 3),              # 3 classes (logits)
)
perda_fn = nn.CrossEntropyLoss()
opt = torch.optim.Adam(modelo.parameters(), lr=1e-3)

for epoca in range(50):
    modelo.train()
    for xb, yb in dl:
        opt.zero_grad()                       # 1. zera gradientes
        perda = perda_fn(modelo(xb), yb)      # 2. para frente + perda
        perda.backward()                      # 3. backprop
        opt.step()                            # 4. atualiza os pesos
    modelo.eval()
    with torch.no_grad():
        acc_val = (modelo(X_val).argmax(1) == y_val).float().mean()
    print(epoca, perda.item(), acc_val.item())
```

## Os quatro passos

`zero_grad → forward + perda → backward → step`. Esquecer o `zero_grad` acumula gradientes (bug silencioso).

## Boas práticas

- **Normalize as entradas** (média 0, desvio 1, com estatísticas **só do treino**).
- `model.train()` e `model.eval()` mudam o comportamento de dropout e batchnorm.
- `torch.no_grad()` na avaliação: mais rápido e sem gastar memória.
- GPU: `modelo.to("cuda")` e os dados também. Sem GPU, use o **Google Colab**.
- Salve o melhor modelo pela **validação**: `torch.save(modelo.state_dict(), "melhor.pt")`.
- Fixe a semente (`torch.manual_seed(0)`) para resultados reprodutíveis.

## Depurando treino

Primeiro, faça a rede **decorar um batch pequeno** (perda → ~0). Se nem isso ela consegue, há bug no código, não falta de dados.

## Para ir além

Tutoriais oficiais em pytorch.org/tutorials ("Learn the Basics") e o curso gratuito "Practical Deep Learning for Coders" (course.fast.ai).$licao$, $licao$[]$licao$::jsonb, 35
from public.modulos m
where m.codigo = 'IA-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'PyTorch na prática');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 5, 'Fixação: ML', 'quiz', $licao$$licao$, $licao$[{"pergunta":"99% das amostras são \"sem obstáculo\". Um modelo com 99% de acurácia é bom?","opcoes":["Sim, excelente","Não dá para saber: pode estar sempre dizendo \"sem obstáculo\"; veja revocação e matriz de confusão","Não, acurácia nunca serve","Só se for uma CNN"],"correta":1},{"pergunta":"Treino com perda baixíssima e validação ruim indica:","opcoes":["Underfitting","Overfitting","Learning rate perfeito","Bug no DataLoader"],"correta":1},{"pergunta":"A perda virou NaN nas primeiras iterações. Primeiro suspeito:","opcoes":["Learning rate alto demais (ou entradas não normalizadas)","Poucas épocas","Batch pequeno","Falta de GPU"],"correta":0},{"pergunta":"Para que serve o conjunto de teste?","opcoes":["Escolher o learning rate","Treinar mais rápido","Medir, uma única vez no fim, o desempenho honesto em dados nunca usados para decidir nada","Substituir a validação"],"correta":2},{"pergunta":"O que acontece se esquecer `opt.zero_grad()` no loop?","opcoes":["Nada","Os gradientes se acumulam entre passos e o treino fica errado","O modelo não compila","A GPU desliga"],"correta":1}]$licao$::jsonb, 10
from public.modulos m
where m.codigo = 'IA-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Fixação: ML');

-- MOV-04 · SLAM e navegação autônoma com Nav2 (Principal, 5 lições)
insert into public.modulos (codigo, titulo, nivel, area, pontos, ordem, descricao, criterio_aceite, conteudo_url, duracao_estimada)
values ('MOV-04', 'SLAM e navegação autônoma com Nav2', 'Principal', 'Robótica Móvel', 60, 20, 'Fazer o robô mapear um ambiente desconhecido e depois ir sozinho de um ponto a outro desviando de obstáculos. Lidar, mapas de ocupação, SLAM com slam_toolbox, localização com AMCL e a pilha Nav2 (costmaps, planejadores, controladores, behavior trees). Recomendado ter feito MOV-03.', 'Repositório e vídeo no GEAR Lab (com lidar 360° adicionado ao gear_rover) mostrando: o mapa do labirinto gerado com slam_toolbox, o robô localizado nesse mapa com AMCL, e navegação autônoma por pelo menos 3 objetivos em sequência (waypoints) via Nav2, com os parâmetros que você ajustou e por quê.', null, 145)
on conflict (codigo) do nothing;
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 1, 'Lidar e mapas de ocupação', 'texto', $licao$## Lidar

Gira um laser e mede a distância em centenas de direções por volta: `sensor_msgs/LaserScan` em `/scan` (ângulo inicial, incremento e a lista de distâncias). Lidars 2D baratos (RPLIDAR, LD19) custam algumas centenas de reais e mudaram a robótica de pesquisa e competição.

Para usar no GEAR Lab, adicione ao xacro do `gear_rover` o lidar 360° que a aula 06 do lab mostra e faça a ponte do tópico `/scan` no `ponte.yaml`.

## Mapa de ocupação (occupancy grid)

O mundo vira uma grade (ex.: células de 5 cm). Cada célula guarda a probabilidade de estar ocupada:

- **Livre** (o laser passou por ela), **ocupada** (o laser bateu nela), **desconhecida** (ninguém viu).
- No ROS: `nav_msgs/OccupancyGrid` em `/map`, salvo em disco como imagem PGM + YAML.

## Por que probabilidade

Uma leitura isolada pode ser ruído. Somando muitas leituras (em log-odds), células vistas ocupadas várias vezes ficam "certamente ocupadas", e um ruído passageiro some.

## O problema da galinha e do ovo

Para montar o mapa, preciso saber onde estou. Para saber onde estou, preciso do mapa. Resolver os dois **ao mesmo tempo** é o **SLAM** (Simultaneous Localization And Mapping).$licao$, $licao$[]$licao$::jsonb, 30
from public.modulos m
where m.codigo = 'MOV-04'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Lidar e mapas de ocupação');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 2, 'SLAM com slam_toolbox', 'texto', $licao$## A ideia

1. A odometria dá um palpite de quanto o robô andou.
2. O **scan matching** alinha o scan novo com os anteriores e corrige o palpite.
3. Cada scan bom vira um **nó** num grafo de poses, ligado aos vizinhos.
4. Ao voltar a um lugar já visto, o sistema detecta o **fechamento de laço** (loop closure) e otimiza o grafo inteiro: o erro acumulado se distribui e o mapa "fecha".

## Rodando

```bash
gear sim mundo:=labirinto                  # com o lidar adicionado
ros2 launch slam_toolbox online_async_launch.py use_sim_time:=true
ros2 run rviz2 rviz2                       # adicione Map (/map), LaserScan e TF
gear teleop                                # passeie pelo labirinto inteiro
ros2 run nav2_map_server map_saver_cli -f ~/mapa_labirinto
```

## Dicas para um mapa bom

- Ande **devagar** e gire devagar (scan matching sofre com giros rápidos).
- **Feche laços**: volte por onde começou.
- Ambientes muito simétricos (corredor longo e liso) confundem o scan matching. Lembre-se disso em competição.
- Confira o TF: `map → odom → base_link → laser_link` precisa estar completo (MOV-03).

## Modos do slam_toolbox

- **Mapeamento** (online): constrói o mapa.
- **Localização**: usa um mapa salvo e só localiza (alternativa ao AMCL).
- **Lifelong**: continua atualizando um mapa existente quando o ambiente muda.

## Além do 2D

SLAM visual (ORB-SLAM3) e 3D com lidar 3D/câmera de profundidade (RTAB-Map) seguem a mesma lógica, com sensores mais ricos.$licao$, $licao$[]$licao$::jsonb, 35
from public.modulos m
where m.codigo = 'MOV-04'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'SLAM com slam_toolbox');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 3, 'Localização com AMCL', 'texto', $licao$Com o mapa pronto, nas próximas vezes o robô só precisa **se localizar** nele.

## Filtro de partículas

O AMCL espalha centenas de "palpites" (partículas) de onde o robô pode estar:

1. O robô anda → todas as partículas andam junto (com um pouco de ruído).
2. Chega um scan → cada partícula recebe um **peso**: quão bem o scan "encaixa" no mapa se o robô estivesse ali.
3. **Reamostragem**: partículas com peso alto se multiplicam; as ruins somem.

Depois de alguns movimentos, a nuvem converge para a posição real.

## Na prática

```bash
ros2 launch nav2_bringup localization_launch.py map:=$HOME/mapa_labirinto.yaml use_sim_time:=true
```

No RViz, use **2D Pose Estimate** para dar o palpite inicial (seta na posição e direção aproximadas). Ande um pouco: a nuvem de partículas (`/particle_cloud`) deve encolher.

## O que o AMCL publica

A TF **map → odom**: a correção que, somada à odometria, dá a posição certa no mapa. Por isso a odometria pode derivar e o robô continua localizado.

## Problemas típicos

- Nuvem não converge: palpite inicial muito errado, ou o ambiente mudou muito em relação ao mapa.
- "Robô sequestrado" (levantado e colocado em outro lugar): o AMCL tem mecanismos de recuperação (partículas aleatórias), mas pode demorar.
- Parâmetros do modelo de odometria (alpha1–alpha5) dizem quanto confiar na odometria: skid steer e mecanum precisam de valores maiores.$licao$, $licao$[]$licao$::jsonb, 30
from public.modulos m
where m.codigo = 'MOV-04'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Localização com AMCL');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 4, 'Nav2: ir sozinho do ponto A ao B', 'texto', $licao$O **Nav2** é a pilha de navegação do ROS 2, usada em produtos reais. Suas peças:

## Costmaps

Mapas de custo em camadas sobre o mapa de ocupação:

- **Static layer**: o mapa salvo.
- **Obstacle layer**: obstáculos que o lidar vê agora (pessoa, caixa nova).
- **Inflation layer**: "infla" os obstáculos pelo raio do robô + margem, criando um gradiente de custo para o robô não passar raspando.

Há dois: o **global** (o mapa todo, para planejar a rota) e o **local** (janela em volta do robô, para desviar no caminho).

## Planejador global (planner)

Acha um caminho no costmap global: **NavFn** (Dijkstra/A*), **Smac** (considera a cinemática; bom para carros), **Theta***.

## Controlador local (controller)

Segue o caminho gerando `/cmd_vel` e desviando do que aparece: **DWB**, **Regulated Pure Pursuit** (simples e robusto, ótimo para começar), **MPPI** (MPC por amostragem, o mais moderno, CTL-02).

## Behavior tree

Quem orquestra tudo é uma **árvore de comportamento** (IA-02): calcular caminho → seguir → se travar, comportamentos de recuperação (girar, recuar, limpar o costmap) → tentar de novo.

## Rodando

```bash
ros2 launch nav2_bringup bringup_launch.py map:=$HOME/mapa_labirinto.yaml use_sim_time:=true
```

No RViz, **Nav2 Goal** manda um objetivo. Por código, a API simples:

```python
from nav2_simple_commander.robot_navigator import BasicNavigator
nav = BasicNavigator()
nav.waitUntilNav2Active()
nav.followWaypoints([pose1, pose2, pose3])     # PoseStamped no frame "map"
while not nav.isTaskComplete():
    fb = nav.getFeedback()
```

## Parâmetros que você VAI mexer

- `robot_radius` (ou o footprint): o tamanho do robô.
- `inflation_radius` e `cost_scaling_factor`: quão longe passar dos obstáculos.
- Velocidades e acelerações máximas (do seu robô real!).
- Tolerâncias de chegada (xy e yaw).

Robô do tamanho do `gear_rover` passa em corredores estreitos só com inflação bem ajustada. Documente o antes e o depois: é a comprovação.

## Para ir além

docs.nav2.org tem tutoriais excelentes, incluindo o "First-Time Robot Setup Guide".$licao$, $licao$[]$licao$::jsonb, 40
from public.modulos m
where m.codigo = 'MOV-04'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Nav2: ir sozinho do ponto A ao B');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 5, 'Fixação: SLAM e Nav2', 'quiz', $licao$$licao$, $licao$[{"pergunta":"O que o fechamento de laço (loop closure) faz no SLAM?","opcoes":["Encerra o mapeamento","Reconhece um lugar já visitado e redistribui o erro acumulado, corrigindo o mapa","Fecha as portas do mapa","Aumenta a resolução"],"correta":1},{"pergunta":"O AMCL publica qual transformação?","opcoes":["odom → base_link","map → odom","base_link → laser","map → base_link direto"],"correta":1},{"pergunta":"O robô passa raspando nas paredes e às vezes bate. O que ajustar primeiro?","opcoes":["Footprint/raio do robô e a camada de inflação do costmap","A resolução da câmera","O learning rate","O ROS_DOMAIN_ID"],"correta":0},{"pergunta":"Qual a diferença entre o costmap global e o local?","opcoes":["O global é 3D","O global cobre o mapa todo para planejar a rota; o local é uma janela em volta do robô para desviar no caminho","São a mesma coisa","O local é só para drones"],"correta":1},{"pergunta":"Por que andar e girar devagar durante o SLAM?","opcoes":["Para economizar bateria","O scan matching erra mais com movimentos rápidos, principalmente giros","O lidar desliga em alta velocidade","O Nav2 exige"],"correta":1}]$licao$::jsonb, 10
from public.modulos m
where m.codigo = 'MOV-04'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Fixação: SLAM e Nav2');

-- DRN-01 · Drones: fundamentos e simulação (Principal, 5 lições)
insert into public.modulos (codigo, titulo, nivel, area, pontos, ordem, descricao, criterio_aceite, conteudo_url, duracao_estimada)
values ('DRN-01', 'Drones: fundamentos e simulação', 'Principal', 'Drones', 50, 21, 'A porta de entrada para a categoria de drones da CBR (RoboCup Brasil Flying Robots), que a GEAR mira para 2027. Física do multirrotor, arquitetura de um drone (controladora, ESC, sensores, estimador), PX4 e ArduPilot, simulação SITL com Gazebo e segurança e regulamentação para voar.', 'Vídeo e repositório com uma missão autônoma em simulação SITL (PX4 ou ArduPilot + Gazebo): decolar, percorrer pelo menos 4 waypoints e pousar, comandada por script (MAVSDK ou pymavlink), com o log de voo analisado (gráfico de altitude e atitude desejada × real).', null, 130)
on conflict (codigo) do nothing;
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 1, 'Como um multirrotor voa', 'texto', $licao$Um quadricóptero tem 4 hélices: duas giram no sentido horário e duas no anti-horário, para os torques se cancelarem.

## Os quatro movimentos

Só mudando a rotação de cada motor:

| Movimento | Como |
|---|---|
| **Empuxo** (subir/descer) | todos mais rápido / mais devagar |
| **Rolagem (roll)** | um lado mais rápido que o outro → inclina → anda de lado |
| **Arfagem (pitch)** | frente × trás → inclina → anda para frente/trás |
| **Guinada (yaw)** | pares horários × anti-horários → gira em volta do eixo vertical |

O drone **anda inclinando**: parte do empuxo vira força horizontal. Por isso controlar posição é, no fundo, controlar ângulo.

## Instável por natureza

Sem controle ativo centenas de vezes por segundo, um multirrotor cai. Quem segura é a **controladora de voo** rodando PIDs em **cascata** (CTL-01):

```
posição → velocidade → ângulo → taxa angular → mistura dos motores
 (lento)                                          (rápido, ~1 kHz)
```

## Relação empuxo/peso

Para voar bem, o empuxo máximo deve ser **pelo menos 2×** o peso. Com menos, o drone mal reage a rajadas e à bateria caindo.

## Bateria e tempo de voo

Multirrotores gastam muita energia só para **ficar parados**. Voos de 5 a 20 minutos são típicos. Planeje missões e testes considerando isso.$licao$, $licao$[]$licao$::jsonb, 30
from public.modulos m
where m.codigo = 'DRN-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Como um multirrotor voa');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 2, 'Arquitetura de um drone', 'texto', $licao$## As peças

- **Frame**: o quadro (tamanho pela distância diagonal entre motores, ex.: 250 mm).
- **Motores brushless** (BLDC) + **ESCs** (controladores eletrônicos de velocidade).
- **Hélices**: diâmetro e passo (5x4,5 = 5" de diâmetro, 4,5" de passo).
- **Bateria LiPo** (3S–6S) e módulo de energia (mede tensão e corrente).
- **Controladora de voo** (FC): processador + IMU (giroscópio, acelerômetro), barômetro, às vezes magnetômetro.
- **GPS** (ao ar livre) ou, em ambientes fechados (o caso da CBR), **fluxo óptico + sensor de distância** ou visão/captura de movimento.
- **Rádio** (controle manual, obrigatório para segurança) e **telemetria**.
- **Computador de bordo** (companion: Raspberry, Jetson) para visão e autonomia, conversando com a FC.

## Estimador de estado

Nenhum sensor sozinho dá a pose: o giroscópio deriva, o acelerômetro é ruidoso, o barômetro varia com o vento, o GPS é lento e impreciso. Um **EKF** (filtro de Kalman estendido) funde todos. No PX4 ele se chama **EKF2**. Voar dentro de prédio sem GPS é, antes de tudo, um problema de **estimação**.

## Firmware de voo

| | PX4 | ArduPilot |
|---|---|---|
| Licença | BSD | GPL |
| Integração ROS 2 | nativa (uXRCE-DDS) | via MAVROS/DDS |
| Comunidade | forte em pesquisa e indústria | enorme, muitos veículos |

Os dois falam **MAVLink**, o protocolo de mensagens entre FC, estação de solo (QGroundControl, Mission Planner) e computador de bordo.$licao$, $licao$[]$licao$::jsonb, 30
from public.modulos m
where m.codigo = 'DRN-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Arquitetura de um drone');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 3, 'Simulação SITL: voar sem quebrar nada', 'texto', $licao$**SITL** (Software In The Loop): o firmware de voo **real** roda no seu computador, e um simulador (Gazebo) faz o papel do drone e do mundo. O código que você testa aqui é o mesmo que vai para o drone.

## PX4 + Gazebo

```bash
git clone https://github.com/PX4/PX4-Autopilot.git --recursive
cd PX4-Autopilot && bash ./Tools/setup/ubuntu.sh
make px4_sitl gz_x500                 # sobe o PX4 + Gazebo com o quadricóptero x500
```

Abra o **QGroundControl**: ele conecta sozinho no simulador. Dá para decolar, mandar missões e ver todos os parâmetros. Precisa de um computador razoável (ou um Codespace 4-core com paciência).

## Comandando por código: MAVSDK

```python
import asyncio
from mavsdk import System

async def main():
    drone = System()
    await drone.connect(system_address="udp://:14540")
    await drone.action.arm()
    await drone.action.set_takeoff_altitude(3.0)
    await drone.action.takeoff()
    await asyncio.sleep(8)
    await drone.action.goto_location(lat, lon, alt_amsl, 0)   # ou missões com waypoints
    await drone.action.land()

asyncio.run(main())
```

Alternativas: **pymavlink** (mais baixo nível) e, com ROS 2, a ponte **uXRCE-DDS** do PX4 (tópicos `/fmu/...`).

## Modos de voo

- **Manual/Stabilized**: piloto controla os ângulos.
- **Position/Hold**: segura a posição sozinho.
- **Mission**: segue waypoints.
- **Offboard**: um computador externo manda setpoints contínuos (é como se faz autonomia de verdade, DRN-02). Exige setpoints chegando sem parar, senão a FC aciona o failsafe.

## Logs

Todo voo gera um log (`.ulg` no PX4). Analise em **logs.px4.io** (Flight Review) ou PlotJuggler: atitude desejada × real, vibração, bateria. Problema de drone se resolve lendo log, não chutando PID.$licao$, $licao$[]$licao$::jsonb, 35
from public.modulos m
where m.codigo = 'DRN-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Simulação SITL: voar sem quebrar nada');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 4, 'Segurança e regulamentação', 'texto', $licao$Drone de 1 kg com hélices a 20 000 rpm corta dedo. Não é exagero.

## No laboratório

- **Hélices fora** para qualquer teste de bancada (calibração, configuração, firmware).
- Teste de motor com o drone **preso** ou em local isolado.
- Sempre com **rádio na mão** e um botão de desarme (kill switch) configurado.
- Óculos de proteção; ninguém na frente do drone ao armar.
- Rede de proteção para voo em ambiente fechado.
- Baterias LiPo: as regras da ELE-01 valem em dobro (descarga alta, quedas danificam a célula).

## Failsafes a configurar antes do primeiro voo

- Perda do rádio → pousar ou voltar.
- Bateria baixa → pousar.
- Perda do offboard → hold/pousar.
- Geofence (cerca virtual) de altura e distância.

## Regulamentação no Brasil

Voar ao ar livre envolve regras da **ANAC** (cadastro do drone conforme o peso e o uso), do **DECEA** (autorização de espaço aéreo, sistema SARPAS) e da **ANATEL** (homologação do rádio). As regras mudam: **consulte os sites oficiais** antes de qualquer voo externo e combine com a diretoria. Em competições, siga também o regulamento do evento.

## Na GEAR

Voos reais só com a presença de alguém da trilha de Competição que já tenha voado e com a checklist preenchida. Antes disso, **voe muito no simulador**.$licao$, $licao$[]$licao$::jsonb, 25
from public.modulos m
where m.codigo = 'DRN-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Segurança e regulamentação');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 5, 'Fixação: drones', 'quiz', $licao$$licao$, $licao$[{"pergunta":"Como um quadricóptero anda para frente?","opcoes":["Acelerando todos os motores","Inclinando para frente (motores de trás mais rápidos), de modo que parte do empuxo vira força horizontal","Girando em torno do eixo vertical","Com uma hélice extra traseira"],"correta":1},{"pergunta":"Por que voar dentro de prédio sem GPS é difícil?","opcoes":["A estimação de posição perde a principal referência absoluta; é preciso fluxo óptico, visão ou captura de movimento","O drone não tem bateria suficiente","O PX4 não funciona em ambiente fechado","Os motores esquentam"],"correta":0},{"pergunta":"O que é SITL?","opcoes":["Um tipo de hélice","O firmware de voo real rodando no computador com um simulador fazendo o papel do drone","Um protocolo de rádio","Um modo de voo manual"],"correta":1},{"pergunta":"No modo Offboard, o que acontece se o computador parar de mandar setpoints?","opcoes":["O drone continua o último comando para sempre","A controladora detecta a falta e aciona o failsafe (hold/pouso)","O drone sobe até acabar a bateria","Nada"],"correta":1},{"pergunta":"Antes de configurar o drone na bancada, a primeira regra é:","opcoes":["Carregar a bateria","Tirar as hélices","Ligar o GPS","Calibrar a câmera"],"correta":1}]$licao$::jsonb, 10
from public.modulos m
where m.codigo = 'DRN-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Fixação: drones');

-- IA-02 · Arquiteturas de autonomia: agentes, FSM e Behavior Trees (Avançada, 5 lições)
insert into public.modulos (codigo, titulo, nivel, area, pontos, ordem, descricao, criterio_aceite, conteudo_url, duracao_estimada)
values ('IA-02', 'Arquiteturas de autonomia: agentes, FSM e Behavior Trees', 'Avançada', 'IA', 60, 10, 'Como organizar a "decisão" de um robô complexo sem virar um emaranhado de ifs. Arquiteturas de agentes (reativa, deliberativa, híbrida), limites das máquinas de estado, Behavior Trees com py_trees e BehaviorTree.CPP, e como misturar regras com políticas aprendidas.', 'Repositório com a missão do Projeto de Validação (MOV-02) reescrita como Behavior Tree (py_trees ou BehaviorTree.CPP) no GEAR Lab, com pelo menos um Fallback de recuperação, uma condição sobre o blackboard e um nó de ação assíncrono; diagrama da árvore e comparação escrita com a versão FSM (o que ficou mais fácil, o que ficou mais difícil).', null, 145)
on conflict (codigo) do nothing;
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 1, 'Arquiteturas de agentes', 'texto', $licao$Um **agente** percebe o ambiente e age sobre ele. Como organizar o que fica entre perceber e agir?

## Reativa

Regras diretas sensor → ação, sem modelo do mundo. Ex.: arquitetura de **subsunção** (Brooks): camadas de comportamentos ("evitar colisão" tem prioridade sobre "explorar"). Rápida e robusta, mas não planeja: não sai de becos complexos.

## Deliberativa

**Sentir → modelar → planejar → agir**. Constrói um modelo (mapa), planeja a sequência inteira e executa. Ótima para objetivos de longo prazo; lenta para reagir ao inesperado.

## Híbrida (a que se usa de verdade)

Três camadas:

```
DELIBERATIVA   planejar a missão ("visite A, depois B")          segundos–minutos
EXECUTIVA      sequenciar, monitorar, recuperar de falhas        ~10 Hz       ← FSM / Behavior Tree
REATIVA        controle e segurança (PID, desvio de emergência)   100–1000 Hz
```

O Nav2 é exatamente isso: planejador global (deliberativo), BT navigator (executivo), controlador local + costmap (reativo).

## Onde a GEAR está

Seus exercícios do GEAR Lab são reativos. O Projeto de Validação já é uma pequena camada executiva (FSM). Esta competência é sobre fazer a camada executiva **escalar**.

## Um aviso honesto

Arquitetura não é enfeite. Para um robô de 3 comportamentos, uma FSM de 30 linhas é melhor que um framework. As ferramentas desta competência pagam o custo quando a missão tem dezenas de comportamentos, falhas e recuperações.$licao$, $licao$[]$licao$::jsonb, 30
from public.modulos m
where m.codigo = 'IA-02'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Arquiteturas de agentes');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 2, 'Os limites das máquinas de estado', 'texto', $licao$FSMs são ótimas até não serem.

## A explosão de transições

Com N estados, cada um podendo ir para muitos outros, as transições crescem rápido. Agora acrescente: "em **qualquer** estado, se a bateria baixar, volte para a base; se travar, tente recuar; se o operador pausar, pare". Cada regra global vira uma transição saindo de **todos** os estados.

## Pouca reutilização

O comportamento "recuar e girar" usado em dois contextos vira dois estados duplicados, ou um estado com variável "de onde eu vim". O código vira espaguete.

## Remédios dentro do mundo das FSMs

- **FSM hierárquica (HFSM / statecharts)**: estados contêm sub-máquinas. "Missão" contém "explorar/seguir/chegou"; transições globais ficam no nível de cima.
- Bibliotecas: **SMACH** (ROS 1, conceito clássico), **YASMIN** e **FlexBE** (ROS 2).

## O que as Behavior Trees mudam

Em vez de "de qual estado vou para qual", a BT pergunta, a cada tique, **"do topo para baixo, o que devo estar fazendo agora?"**. Prioridades e recuperações viram estrutura da árvore, e subárvores são reutilizáveis como funções. É por isso que a indústria de jogos migrou para BTs, seguida pela robótica (o Nav2 usa BTs).$licao$, $licao$[]$licao$::jsonb, 30
from public.modulos m
where m.codigo = 'IA-02'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Os limites das máquinas de estado');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 3, 'Behavior Trees: os nós e o tique', 'texto', $licao$A árvore é avaliada em **tiques** (ex.: 10 Hz). Todo nó, ao ser tiquetado, responde **SUCCESS**, **FAILURE** ou **RUNNING** (ainda trabalhando).

## Folhas

- **Ação**: faz algo (andar até X, girar). Pode ficar RUNNING por vários tiques.
- **Condição**: pergunta algo ("bateria > 20%?"). Só SUCCESS/FAILURE, instantânea.

## Nós de controle

- **Sequence** (→): tiqueia os filhos em ordem; para no primeiro que não for SUCCESS. "Faça isto, depois isto, depois isto."
- **Fallback / Selector** (?): tiqueia em ordem; para no primeiro que **não** falhar. "Tente isto; se não der, tente aquilo."
- **Parallel**: tiqueia vários ao mesmo tempo, com uma política de sucesso.

## Decoradores (um filho)

Inverter o resultado, repetir N vezes, tentar de novo até N vezes (retry), limitar tempo (timeout).

## A missão do labirinto como BT

```
? Raiz (Fallback)
├── → Segurança
│   ├── [Cond] obstáculo < 0,15 m
│   └── [Ação] recuar e girar
├── → Chegar
│   ├── [Cond] vê a bola
│   ├── ? Já chegou?
│   │   ├── [Cond] área > AREA_ALVO
│   │   └── [Ação] seguir a bola        (RUNNING enquanto se aproxima)
│   └── [Ação] parar e comemorar
└── [Ação] explorar                     (RUNNING para sempre)
```

Leitura: a cada tique, de cima para baixo. Se houver perigo, a segurança ganha. Senão, se vê a bola, persegue. Senão, explora. **A prioridade é a ordem dos filhos.** Para acrescentar "bateria baixa → voltar", basta um ramo novo no topo, sem mexer no resto.

## Blackboard

Memória compartilhada da árvore: as condições leem (`distancia`, `alvo_visivel`), as ações escrevem. Os callbacks dos tópicos ROS só atualizam o blackboard; a árvore decide.

## Reatividade

Como a raiz é reavaliada a cada tique, se o obstáculo aparecer **no meio** de "seguir a bola", o ramo de segurança assume no tique seguinte, e o "seguir" é interrompido (halt). É isso que a FSM precisava de dezenas de transições para fazer.$licao$, $licao$[]$licao$::jsonb, 40
from public.modulos m
where m.codigo = 'IA-02'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Behavior Trees: os nós e o tique');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 4, 'Na prática: py_trees e BehaviorTree.CPP', 'texto', $licao$## py_trees (Python)

```python
import py_trees

class Explorar(py_trees.behaviour.Behaviour):
    def update(self):
        bb = py_trees.blackboard.Client(name="explorar")
        bb.register_key("cmd", access=py_trees.common.Access.WRITE)
        bb.cmd = (0.15, 0.0)
        return py_trees.common.Status.RUNNING

def obstaculo_perto():
    return py_trees.behaviours.CheckBlackboardVariableValue(
        name="perto?", check=py_trees.common.ComparisonExpression("distancia", 0.15, lambda a, b: a < b))

raiz = py_trees.composites.Selector("Raiz", memory=False, children=[
    py_trees.composites.Sequence("Segurança", memory=False, children=[obstaculo_perto(), Recuar()]),
    Explorar(),
])
arvore = py_trees.trees.BehaviourTree(raiz)
# num timer ROS a 10 Hz: arvore.tick(); publique bb.cmd em /cmd_vel
```

O pacote **py_trees_ros** integra com ROS 2 e o **py_trees_js** desenha a árvore ao vivo.

## BehaviorTree.CPP (C++)

O padrão da indústria, usado pelo Nav2. As árvores ficam em **XML**, separadas do código:

```xml
<Fallback name="Raiz">
  <Sequence name="Seguranca">
    <ObstaculoPerto limiar="0.15"/>
    <Recuar/>
  </Sequence>
  <Explorar/>
</Fallback>
```

Você registra os nós em C++ e pode editar a árvore sem recompilar. O **Groot2** é o editor visual e mostra a execução em tempo real. Documentação: behaviortree.dev.

## Ações assíncronas

Ações longas (navegar até um ponto) **não podem bloquear o tique**. Use nós assíncronos/stateful: no primeiro tique iniciam (por exemplo, mandam um objetivo para uma ação ROS 2) e devolvem RUNNING; nos seguintes só consultam o estado. E implemente o **halt**: se a árvore interromper, cancele a ação.

## BT + aprendizado

Arquiteturas modernas usam a BT como "esqueleto seguro" e **políticas aprendidas** (RL-02) como ações específicas, por exemplo um nó "navegar com política SAC" cercado por condições de segurança e fallbacks clássicos. É a linha de pesquisa da IC da GEAR com BT + RL no benchmark BARN.$licao$, $licao$[]$licao$::jsonb, 35
from public.modulos m
where m.codigo = 'IA-02'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Na prática: py_trees e BehaviorTree.CPP');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 5, 'Fixação: arquiteturas e BTs', 'quiz', $licao$$licao$, $licao$[{"pergunta":"Num Fallback com filhos [A, B, C], A falha e B retorna RUNNING. O que acontece?","opcoes":["C é executado","O Fallback retorna RUNNING (B está em andamento)","O Fallback retorna FAILURE","Recomeça de A no mesmo tique"],"correta":1},{"pergunta":"Num Sequence com [A, B, C], B falha. O Sequence retorna:","opcoes":["FAILURE, e C não é executado","SUCCESS","RUNNING","Executa C mesmo assim"],"correta":0},{"pergunta":"Em uma BT, como se define que \"segurança tem prioridade sobre explorar\"?","opcoes":["Com um número de prioridade em cada nó","Colocando o ramo de segurança antes (à esquerda) do de explorar num Fallback reativo","Com uma transição de estado","Não dá para definir"],"correta":1},{"pergunta":"Por que ações longas precisam ser assíncronas numa BT?","opcoes":["Para não bloquear o tique; a árvore precisa continuar reavaliando condições como segurança","Para gastar menos memória","Porque o XML exige","Para rodar em C++"],"correta":0},{"pergunta":"Em uma arquitetura híbrida, onde fica a BT do Nav2?","opcoes":["Camada reativa","Camada executiva","Camada deliberativa","Fora da arquitetura"],"correta":1}]$licao$::jsonb, 10
from public.modulos m
where m.codigo = 'IA-02'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Fixação: arquiteturas e BTs');

-- RL-01 · Aprendizado por reforço: fundamentos ao deep RL (Avançada, 5 lições)
insert into public.modulos (codigo, titulo, nivel, area, pontos, ordem, descricao, criterio_aceite, conteudo_url, duracao_estimada)
values ('RL-01', 'Aprendizado por reforço: fundamentos ao deep RL', 'Avançada', 'Aprendizado por Reforço', 70, 11, 'Como um agente aprende por tentativa e erro. MDPs, retorno e equações de Bellman, Q-learning tabular, DQN, métodos de gradiente de política, PPO e SAC, e como treinar e avaliar com Gymnasium e Stable-Baselines3 sem se enganar.', 'Repositório com (1) Q-learning tabular implementado do zero resolvendo um ambiente discreto (ex.: FrozenLake), com curva de aprendizado; (2) PPO ou SAC (Stable-Baselines3) num ambiente contínuo do Gymnasium, com pelo menos 3 sementes, curva média ± desvio e comparação com uma política aleatória; (3) um parágrafo explicando os hiperparâmetros que mais importaram.', null, 160)
on conflict (codigo) do nothing;
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 1, 'O problema: MDP, recompensa e retorno', 'texto', $licao$No aprendizado por reforço (RL), não há resposta certa para copiar. Um **agente** age num **ambiente**, recebe uma **recompensa** e precisa descobrir, por tentativa e erro, como maximizar a recompensa **ao longo do tempo**.

```
       ação aₜ
agente ───────► ambiente
   ▲              │
   └── estado sₜ₊₁, recompensa rₜ₊₁
```

## MDP (Processo de Decisão de Markov)

- **S**: estados · **A**: ações · **P(s' | s, a)**: dinâmica (muitas vezes desconhecida)
- **R(s, a)**: recompensa · **γ** (gama, 0 a 1): desconto do futuro

**Propriedade de Markov**: o estado atual contém tudo que importa para o futuro. Se o robô só vê o ultrassom de agora, não sabe a própria velocidade: o problema é **parcialmente observável** (empilhe observações recentes ou use memória).

## Retorno

```
G = r₁ + γ·r₂ + γ²·r₃ + ...
```

γ próximo de 1 = agente que pensa no longo prazo; próximo de 0 = imediatista.

## Política e funções de valor

- **Política π(a | s)**: o que fazer em cada estado.
- **V(s)**: retorno esperado a partir de s seguindo π.
- **Q(s, a)**: retorno esperado fazendo a em s e depois seguindo π.

Se você souber o Q ótimo, a política ótima é trivial: em cada estado, escolha a ação com maior Q.

## Exploração × exploração (explore × exploit)

Fazer o que já sabe que dá certo, ou testar algo novo que pode ser melhor? Todo algoritmo de RL tem um mecanismo para esse dilema (ε-greedy, ruído, entropia).$licao$, $licao$[]$licao$::jsonb, 35
from public.modulos m
where m.codigo = 'RL-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'O problema: MDP, recompensa e retorno');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 2, 'Bellman e Q-learning tabular', 'texto', $licao$## A equação de Bellman (ótima)

```
Q*(s, a) = E[ r + γ · max_a' Q*(s', a') ]
```

"O valor de agir agora = recompensa imediata + valor descontado do melhor que dá para fazer depois." Ela é recursiva: dá para aprender Q a partir de **transições individuais**, sem conhecer a dinâmica.

## Q-learning

```python
import numpy as np, gymnasium as gym

env = gym.make("FrozenLake-v1", is_slippery=True)
Q = np.zeros((env.observation_space.n, env.action_space.n))
alfa, gama, eps = 0.1, 0.99, 1.0

for ep in range(20000):
    s, _ = env.reset()
    feito = False
    while not feito:
        a = env.action_space.sample() if np.random.rand() < eps else np.argmax(Q[s])
        s2, r, term, trunc, _ = env.step(a)
        alvo = r + gama * np.max(Q[s2]) * (not term)       # sem futuro se terminou
        Q[s, a] += alfa * (alvo - Q[s, a])                 # erro de diferença temporal (TD)
        s, feito = s2, term or trunc
    eps = max(0.05, eps * 0.9995)                          # explora menos com o tempo
```

## Detalhes que importam

- **terminated × truncated** (Gymnasium): terminou de verdade (caiu no buraco, sem futuro) × acabou o tempo do episódio (ainda há futuro). Tratar truncamento como terminal **ensina errado**.
- **Off-policy**: o Q-learning aprende o Q da política gulosa mesmo explorando aleatoriamente. Isso permite reaproveitar experiências antigas (replay).

## O limite do tabular

Uma tabela com uma linha por estado não escala: um lidar de 360 leituras tem estados demais. Solução: aproximar Q (ou a política) com uma **rede neural**. É o deep RL.$licao$, $licao$[]$licao$::jsonb, 35
from public.modulos m
where m.codigo = 'RL-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Bellman e Q-learning tabular');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 3, 'Deep RL: DQN, gradiente de política, PPO e SAC', 'texto', $licao$## DQN

Uma rede neural aproxima Q(s, ·). Dois truques a tornaram estável (Atari, 2015):

- **Replay buffer**: guarda transições e treina com amostras aleatórias (quebra a correlação entre passos seguidos).
- **Rede alvo**: uma cópia "congelada" da rede calcula o alvo, atualizada de tempos em tempos.

Só funciona com **ações discretas** (escolhe o argmax).

## Gradiente de política

Em vez de aprender Q, otimize a **política** diretamente: aumente a probabilidade das ações que levaram a retorno acima do esperado. Funciona com **ações contínuas** (velocidade linear e angular!).

**Ator-crítico**: um **ator** (política) e um **crítico** (função de valor) que reduz a variância da estimativa de "quão boa foi essa ação" (vantagem).

## PPO (Proximal Policy Optimization)

On-policy: coleta experiência com a política atual, faz algumas atualizações e descarta. O "proximal" limita o quanto a política muda por atualização (clipping), o que dá **estabilidade**. É o algoritmo "padrão": robusto, fácil de paralelizar em muitos ambientes, pouco sensível a hiperparâmetros. Precisa de **muitas** amostras.

## SAC (Soft Actor-Critic)

Off-policy (usa replay buffer) para ações contínuas. Maximiza retorno **e entropia** da política: incentiva explorar e evita convergir cedo demais. Muito mais **eficiente em amostras** que o PPO, ótimo quando cada passo de simulação é caro (Gazebo). Por isso aparece tanto em navegação de robôs (e na IC da GEAR).

## Escolhendo

| Situação | Comece com |
|---|---|
| Ações discretas, ambiente rápido | DQN ou PPO |
| Ações contínuas, simulação barata e paralela | PPO |
| Ações contínuas, simulação cara | SAC (ou TD3) |

## Para ir além

O **Spinning Up** (spinningup.openai.com) explica a teoria de forma muito clara, e o livro de **Sutton & Barto**, "Reinforcement Learning: An Introduction", tem versão gratuita oficial na internet.$licao$, $licao$[]$licao$::jsonb, 40
from public.modulos m
where m.codigo = 'RL-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Deep RL: DQN, gradiente de política, PPO e SAC');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 4, 'Treinar e avaliar sem se enganar', 'texto', $licao$## Gymnasium + Stable-Baselines3

```python
import gymnasium as gym
from stable_baselines3 import SAC
from stable_baselines3.common.evaluation import evaluate_policy

env = gym.make("Pendulum-v1")
modelo = SAC("MlpPolicy", env, verbose=1, seed=0, tensorboard_log="./tb")
modelo.learn(total_timesteps=50_000)
media, desvio = evaluate_policy(modelo, env, n_eval_episodes=20, deterministic=True)
```

Acompanhe com `tensorboard --logdir tb`.

## O RL é traiçoeiro

- **Variância entre sementes** é enorme: o mesmo algoritmo com seeds diferentes pode dar um ótimo e um péssimo. Rode **no mínimo 3–5 sementes** e mostre média ± desvio.
- **Avalie separado do treino**: política determinística, episódios de avaliação próprios, sem exploração.
- **Baseline**: compare com política aleatória e com uma heurística simples (ex.: seu `decidir()` do GEAR Lab). Se o RL não ganha da heurística, ainda não aprendeu nada útil.

## Normalização

Observações e recompensas em escalas muito diferentes atrapalham. Use `VecNormalize` (e salve as estatísticas junto com o modelo!) ou normalize no próprio ambiente.

## Hiperparâmetros que mais pesam

- Learning rate; tamanho da rede.
- PPO: `n_steps`, `batch_size`, número de ambientes paralelos, `ent_coef`.
- SAC: `buffer_size`, `learning_starts`, `tau`, coeficiente de entropia (deixe automático).
- γ: horizonte do problema.

O **RL Baselines3 Zoo** tem hiperparâmetros já ajustados para muitos ambientes: comece por eles.

## Checklist de depuração

1. O ambiente está certo? Rode política aleatória e confira recompensas e fim de episódio.
2. Um problema mais fácil funciona (episódio curto, recompensa densa)?
3. A recompensa média sobe? Se oscila muito, diminua o learning rate.
4. Assista à política: agentes adoram achar **brechas na recompensa** (RL-02).$licao$, $licao$[]$licao$::jsonb, 35
from public.modulos m
where m.codigo = 'RL-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Treinar e avaliar sem se enganar');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 5, 'Fixação: RL', 'quiz', $licao$$licao$, $licao$[{"pergunta":"O que γ (gama) próximo de 0 faz com o agente?","opcoes":["Ele valoriza quase só a recompensa imediata","Ele explora mais","Ele aprende mais rápido","Nada"],"correta":0},{"pergunta":"Por que tratar truncamento por tempo como estado terminal é um erro?","opcoes":["Não é erro","Ensina que não há futuro depois do limite de tempo, distorcendo os valores","Deixa o treino mais lento","Gasta mais memória"],"correta":1},{"pergunta":"Qual algoritmo NÃO serve direto para ações contínuas?","opcoes":["DQN","SAC","PPO","TD3"],"correta":0},{"pergunta":"Simulação no Gazebo é cara (lenta). Qual tende a precisar de menos amostras?","opcoes":["PPO","SAC (off-policy, com replay buffer)","Busca aleatória","DQN"],"correta":1},{"pergunta":"Como reportar o desempenho de um algoritmo de RL de forma honesta?","opcoes":["O melhor episódio da melhor semente","Média e desvio sobre várias sementes, em episódios de avaliação separados","A recompensa do último episódio de treino","O tempo de treino"],"correta":1}]$licao$::jsonb, 15
from public.modulos m
where m.codigo = 'RL-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Fixação: RL');

-- RL-02 · Aprendizado por reforço para navegação de robôs (Avançada, 5 lições)
insert into public.modulos (codigo, titulo, nivel, area, pontos, ordem, descricao, criterio_aceite, conteudo_url, duracao_estimada)
values ('RL-02', 'Aprendizado por reforço para navegação de robôs', 'Avançada', 'Aprendizado por Reforço', 80, 12, 'Levar RL para um robô de verdade: modelar a navegação como problema de RL (observação, ação, recompensa), montar o ambiente sobre o Gazebo, treinar com eficiência, comparar com navegação clássica em benchmarks (como o BARN) e encarar a passagem do simulador para o real. Recomendado ter feito MOV-04.', 'Repositório com um ambiente Gymnasium que envolve o gear_rover no GEAR Lab (ou outro simulador), uma política treinada (SAC ou PPO) que navega até objetivos aleatórios desviando de obstáculos, avaliação em mundos não vistos no treino com taxa de sucesso, colisões e tempo comparados ao Nav2 ou a uma heurística, e discussão de sim2real.', null, 150)
on conflict (codigo) do nothing;
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 1, 'Navegação como problema de RL', 'texto', $licao$## Observação

O que o agente vê. Opções típicas para navegação local:

- **Lidar** reduzido (ex.: 360 leituras → 24–60 setores com o mínimo de cada um), normalizado.
- **Objetivo relativo**: distância e ângulo até o alvo no frame do robô (não a posição absoluta!).
- **Velocidades atuais** (v, w) ou a última ação.
- Empilhar 2–4 observações recentes ajuda a perceber movimento.

## Ação

- **Contínua**: (v, w) dentro dos limites do robô. Mais natural; use SAC/PPO.
- **Discreta**: 5–9 combinações pré-definidas. Mais fácil de aprender, movimento mais "travado".

Escale a ação para [−1, 1] na rede e converta para as unidades reais no ambiente.

## Recompensa (onde mora o perigo)

Uma receita comum:

```
r = + k₁ · (dist_anterior − dist_atual)    # progresso em direção ao alvo (denso)
    + R_sucesso      se chegou               # ex.: +100
    − R_colisao      se bateu                # ex.: −100 (e termina o episódio)
    − k₂ · |w|                               # suavidade (opcional)
    − k₃                                     # pequeno custo por passo: incentiva rapidez
```

## Reward hacking

O agente otimiza **exatamente** o que você escreveu, não o que você quis dizer. Exemplos reais: girar no lugar porque a penalidade por passo era menor que o risco de bater; ir e voltar na direção do alvo para "ganhar progresso" repetidamente (resolva medindo progresso como diferença de distância, que soma zero num vai e volta). **Assista aos episódios** sempre.

## Currículo

Comece fácil (alvos perto, poucos obstáculos) e aumente a dificuldade conforme a taxa de sucesso sobe. Acelera muito o aprendizado.$licao$, $licao$[]$licao$::jsonb, 35
from public.modulos m
where m.codigo = 'RL-02'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Navegação como problema de RL');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 2, 'O ambiente: Gymnasium sobre o simulador', 'texto', $licao$O agente fala a língua do Gymnasium (`reset`, `step`); o robô fala ROS 2. O ambiente faz a ponte.

```python
import gymnasium as gym, numpy as np
from gymnasium import spaces

class GearNavEnv(gym.Env):
    def __init__(self, ros):
        self.ros = ros                                   # objeto que publica /cmd_vel e lê /scan e /odom
        self.observation_space = spaces.Box(-1, 1, shape=(24 + 4,), dtype=np.float32)
        self.action_space = spaces.Box(-1, 1, shape=(2,), dtype=np.float32)

    def reset(self, seed=None, options=None):
        super().reset(seed=seed)
        self.ros.teleportar_robo(self.np_random)        # pose e alvo aleatórios
        self.alvo = self.ros.sortear_alvo(self.np_random)
        self.passos = 0
        return self._obs(), {}

    def step(self, acao):
        v = (acao[0] + 1) / 2 * 0.3                      # [−1,1] → [0, 0,3] m/s
        w = acao[1] * 1.5
        self.ros.aplicar(v, w, dt=0.1)                   # publica e espera 0,1 s de SIMULAÇÃO
        obs = self._obs()
        bateu, chegou = self.ros.colidiu(), self._dist() < 0.2
        self.passos += 1
        r = self._recompensa(bateu, chegou)
        return obs, r, bateu or chegou, self.passos >= 500, {"sucesso": chegou}
```

## Os pontos difíceis de verdade

- **Sincronismo**: o passo do ambiente deve corresponder a um intervalo fixo de **tempo simulado** (use o `/clock`), senão a mesma ação tem efeitos diferentes conforme o computador fica lento.
- **Reset rápido**: teleportar o robô (serviço de "set pose" do Gazebo) em vez de reiniciar o simulador.
- **Velocidade**: Gazebo com renderização é lento. Rode **headless** (`gear sim leve`, sem GUI), acelere o tempo real (real-time factor) e use vários ambientes em paralelo se der.
- **Simuladores mais rápidos**: para treinar milhões de passos, muitos grupos usam um simulador 2D simples ou acelerado por GPU (Isaac Lab, MuJoCo) para treinar, e validam no Gazebo.

## Use o que já existe

Antes de escrever do zero, procure pacotes de "gym + ROS 2 + Gazebo" e ambientes de navegação prontos. Adaptar é mais rápido, e o que importa na pesquisa é a contribuição em cima.$licao$, $licao$[]$licao$::jsonb, 40
from public.modulos m
where m.codigo = 'RL-02'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'O ambiente: Gymnasium sobre o simulador');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 3, 'Benchmarks: comparar com o clássico de forma justa', 'texto', $licao$"Minha política RL funciona" não diz nada. **Funciona comparada a quê, em quê?**

## BARN (Benchmark for Autonomous Robot Navigation)

Centenas de mundos com obstáculos gerados proceduralmente, em dificuldade crescente (corredores estreitos e tortuosos). Mede sucesso e tempo de travessia. É usado na competição **BARN Challenge** (ICRA) e na IC da GEAR com DRL (SAC) + Behavior Trees. Vários dos melhores resultados combinam planejamento clássico com aprendizado, e não RL puro.

## Métricas que você deve reportar

- **Taxa de sucesso** (chegou sem bater dentro do tempo).
- **Colisões** e **timeouts** separadamente (falham de jeitos diferentes).
- **Tempo** ou comprimento do caminho nos sucessos.
- **Suavidade** (variação de w), se importa.

## Protocolo honesto

- Mundos de **avaliação separados** dos de treino (generalização!).
- Mesmas condições para todos os métodos: mesmos mundos, mesmo robô, mesmas velocidades máximas.
- Baselines: **Nav2** bem sintonizado (MOV-04) e uma heurística reativa.
- Várias sementes de treino (RL-01).

## O que costuma acontecer

A política aprendida pode ser mais rápida e fluida em espaços estreitos, mas falhar de forma estranha fora da distribuição de treino. O clássico é previsível e mais lento. Essa tensão é exatamente onde mora a pesquisa (e o próximo passo, a lição seguinte e a IA-02, é combiná-los).$licao$, $licao$[]$licao$::jsonb, 30
from public.modulos m
where m.codigo = 'RL-02'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Benchmarks: comparar com o clássico de forma justa');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 4, 'Sim2real e segurança', 'texto', $licao$Política que brilha no Gazebo e trava no robô real é a regra, não a exceção. O **reality gap** vem de:

- Sensores reais com ruído diferente (reflexos de lidar, leituras faltando).
- Dinâmica diferente: atraso dos motores, atrito, massa, bateria.
- **Latência** maior no robô real (rede, processamento).
- Ambientes com coisas que nunca apareceram no treino.

## Técnicas

- **Randomização de domínio**: durante o treino, varie massa, atrito, atraso das ações, ruído dos sensores, tamanho do robô. A política aprende a funcionar em todas, e o real vira "mais uma variação".
- **Observações robustas**: lidar setorizado e normalizado transfere melhor que dados brutos; evite informações que o real não fornece (posição perfeita do simulador).
- **Ação de baixo nível do próprio robô**: mande (v, w) e deixe o controlador do robô real (PID, CTL-01) executar.
- **Ajuste fino** no real com poucos dados, quando possível.

## Segurança: o "escudo"

Nunca deixe uma rede neural comandar motores sem supervisão:

- **Filtro de segurança**: se o lidar indicar obstáculo abaixo de X cm, ignore a política e pare. Simples e salva o robô.
- **Limites** de velocidade e aceleração aplicados depois da política.
- **Behavior Tree** em volta (IA-02): a política é uma ação; condições e fallbacks clássicos garantem o comportamento seguro.
- Primeiro teste real em área livre, velocidade baixa, com alguém no botão de parada.

## Fechamento

A comprovação pede comparação honesta, não um vídeo bonito. Uma política com 70% de sucesso, bem medida e com os erros analisados, vale mais que um vídeo de um episódio perfeito.$licao$, $licao$[]$licao$::jsonb, 35
from public.modulos m
where m.codigo = 'RL-02'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Sim2real e segurança');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 5, 'Fixação: RL para navegação', 'quiz', $licao$$licao$, $licao$[{"pergunta":"Por que usar o objetivo em coordenadas relativas ao robô na observação?","opcoes":["A política generaliza melhor: o que importa é \"onde está o alvo em relação a mim\", não a posição absoluta no mapa","Ocupa menos memória","O Gazebo exige","Para o lidar funcionar"],"correta":0},{"pergunta":"O agente aprendeu a ficar girando no lugar. Diagnóstico mais provável?","opcoes":["Falta de GPU","Recompensa mal desenhada: girar evita a penalidade de colisão sem custo suficiente por não progredir","Learning rate baixo demais","Lidar com defeito"],"correta":1},{"pergunta":"O que a randomização de domínio busca?","opcoes":["Treinar mais rápido","Fazer a política funcionar numa faixa de condições, incluindo as do mundo real","Gerar mapas bonitos","Reduzir o número de sementes"],"correta":1},{"pergunta":"Sua política tem 95% de sucesso nos mundos de treino. Isso basta para dizer que funciona?","opcoes":["Sim","Não: é preciso avaliar em mundos não vistos e comparar com baselines nas mesmas condições","Sim, se foi com SAC","Só se tiver vídeo"],"correta":1},{"pergunta":"Qual é um \"escudo de segurança\" simples para a política no robô real?","opcoes":["Ignorar a política e parar se o lidar indicar obstáculo muito perto","Aumentar a velocidade máxima","Retirar o lidar","Treinar mais épocas"],"correta":0}]$licao$::jsonb, 10
from public.modulos m
where m.codigo = 'RL-02'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Fixação: RL para navegação');

-- CTL-02 · Controle moderno: espaço de estados, LQR, Kalman e MPC (Avançada, 5 lições)
insert into public.modulos (codigo, titulo, nivel, area, pontos, ordem, descricao, criterio_aceite, conteudo_url, duracao_estimada)
values ('CTL-02', 'Controle moderno: espaço de estados, LQR, Kalman e MPC', 'Avançada', 'Controle', 70, 13, 'Quando o PID não basta. Modelagem em espaço de estados, linearização, controlabilidade, LQR, estimação com filtro de Kalman e controle preditivo (MPC), com o pêndulo invertido e o robô móvel como exemplos e Python (numpy, scipy, python-control, CasADi) como ferramenta.', 'Notebook ou repositório com um sistema modelado em espaço de estados (pêndulo invertido sobre carrinho ou robô diferencial), um LQR e um MPC (com restrições) controlando a simulação, um filtro de Kalman estimando estados a partir de medidas ruidosas, e gráficos comparando LQR × MPC × PID sob as mesmas condições.', null, 155)
on conflict (codigo) do nothing;
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 1, 'Espaço de estados', 'texto', $licao$O PID olha um erro de cada vez. Sistemas com várias variáveis acopladas (o ângulo do pêndulo depende da posição do carrinho, que depende da força...) pedem uma visão completa: o **estado**.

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

Se não for controlável, nenhum controlador resolve. Se não for observável, nenhum estimador resolve. Confira antes de sintonizar qualquer coisa.$licao$, $licao$[]$licao$::jsonb, 35
from public.modulos m
where m.codigo = 'CTL-02'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Espaço de estados');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 2, 'LQR: o controlador ótimo por realimentação de estados', 'texto', $licao$Com o estado completo, a lei de controle é simples: **u = −K·x**. A pergunta é que K escolher.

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
- **Não respeita restrições**: se o K pedir 50 N e o motor der 10, satura e a garantia de otimalidade some. Restrições explícitas são o assunto do MPC.$licao$, $licao$[]$licao$::jsonb, 35
from public.modulos m
where m.codigo = 'CTL-02'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'LQR: o controlador ótimo por realimentação de estados');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 3, 'Filtro de Kalman: estimar o que não se mede', 'texto', $licao$Você mede a posição com ruído, mas o LQR quer posição **e velocidade**. Derivar a posição amplifica o ruído. O **filtro de Kalman** combina o modelo e as medidas de forma ótima (para sistemas lineares com ruído gaussiano).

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

Para sistemas lineares, você pode projetar o LQR e o Kalman separadamente e juntá-los (**LQG**). Na prática, deixe o estimador mais rápido que o controlador.$licao$, $licao$[]$licao$::jsonb, 35
from public.modulos m
where m.codigo = 'CTL-02'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Filtro de Kalman: estimar o que não se mede');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 4, 'MPC: controle preditivo com restrições', 'texto', $licao$A cada passo, o **MPC** (Model Predictive Control):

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

Na versão para rodar em loop, declare `x_atual` e `ref` como `opti.parameter`, use warm start com a solução anterior e meça o tempo de solução.$licao$, $licao$[]$licao$::jsonb, 40
from public.modulos m
where m.codigo = 'CTL-02'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'MPC: controle preditivo com restrições');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 5, 'Fixação: controle moderno', 'quiz', $licao$$licao$, $licao$[{"pergunta":"Os autovalores de A têm um com parte real positiva. O sistema em malha aberta é:","opcoes":["Estável","Instável","Marginalmente estável sempre","Não dá para saber"],"correta":1},{"pergunta":"No LQR, aumentar R faz o controlador:","opcoes":["Usar menos o atuador, com respostas mais suaves e lentas","Usar mais o atuador","Ignorar o estado","Ficar instável"],"correta":0},{"pergunta":"No filtro de Kalman, o sensor ficou muito mais ruidoso (Rk maior). O ganho K tende a:","opcoes":["Aumentar","Diminuir, confiando mais no modelo","Não mudar","Ficar negativo"],"correta":1},{"pergunta":"Qual a principal vantagem do MPC sobre o LQR?","opcoes":["É mais simples de implementar","Trata restrições (limites de entrada e de estado) explicitamente e antecipa o futuro pelo horizonte","Não precisa de modelo","Roda mais rápido"],"correta":1},{"pergunta":"No MPC de horizonte deslizante, quantas entradas da sequência otimizada são aplicadas?","opcoes":["Todas","Só a primeira; depois mede e otimiza de novo","A última","Metade"],"correta":1}]$licao$::jsonb, 10
from public.modulos m
where m.codigo = 'CTL-02'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Fixação: controle moderno');

-- MAN-01 · Manipulação robótica: cinemática e MoveIt 2 (Avançada, 5 lições)
insert into public.modulos (codigo, titulo, nivel, area, pontos, ordem, descricao, criterio_aceite, conteudo_url, duracao_estimada)
values ('MAN-01', 'Manipulação robótica: cinemática e MoveIt 2', 'Avançada', 'Manipulação', 70, 14, 'Braços robóticos do zero ao planejamento de movimento. Juntas e transformações homogêneas, cinemática direta (DH), cinemática inversa analítica e numérica, Jacobiano e singularidades, planejamento com MoveIt 2 e uma introdução a pegar objetos com visão.', 'Repositório com (1) cinemática direta e inversa numérica implementadas do zero para um braço de 3+ juntas, testadas contra a FK; (2) um braço simulado (ex.: UR5e, Panda ou um modelo seu) no MoveIt 2 executando um pick-and-place com obstáculo na cena via código (MoveItPy ou move_group), com vídeo.', null, 155)
on conflict (codigo) do nothing;
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 1, 'Juntas, elos e transformações homogêneas', 'texto', $licao$Um manipulador é uma corrente de **elos** ligados por **juntas** (revolutas, que giram, ou prismáticas, que deslizam). Cada junta é um **grau de liberdade (DOF)**. Para posicionar e orientar uma ferramenta livremente no espaço, são necessários **6 DOF**; braços de 7 DOF (redundantes) têm folga para desviar de obstáculos.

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

Cinemática é a tradução entre os dois.$licao$, $licao$[]$licao$::jsonb, 35
from public.modulos m
where m.codigo = 'MAN-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Juntas, elos e transformações homogêneas');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 2, 'Cinemática direta', 'texto', $licao$Dado q, onde está a garra? Basta compor as transformações de cada junta.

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

O conjunto de pontos que a garra alcança. No braço planar: um anel entre |L1 − L2| e L1 + L2. Tarefa fora do espaço de trabalho não tem solução, por melhor que seja o algoritmo.$licao$, $licao$[]$licao$::jsonb, 35
from public.modulos m
where m.codigo = 'MAN-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Cinemática direta');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 3, 'Cinemática inversa, Jacobiano e singularidades', 'texto', $licao$Dada a pose desejada da garra, que q leva até lá? Difícil porque pode haver **nenhuma, uma, várias ou infinitas** soluções (cotovelo para cima ou para baixo).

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

Solvers prontos: **KDL**, **TRAC-IK** (mais robusto), **bio_ik**, **pick_ik** (o padrão recente na MoveIt 2).$licao$, $licao$[]$licao$::jsonb, 40
from public.modulos m
where m.codigo = 'MAN-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Cinemática inversa, Jacobiano e singularidades');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 4, 'MoveIt 2: planejar e executar', 'texto', $licao$O **MoveIt 2** é a plataforma de manipulação do ROS 2: cinemática, planejamento sem colisão, controle de trajetória e percepção.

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

O inventário ainda não tem braço, então o caminho é simulação (Panda, UR5e) e, depois, um braço de servos inteligentes impresso em 3D (CAD-01, MEC-01): ótimo projeto para a trilha de Projetos.$licao$, $licao$[]$licao$::jsonb, 35
from public.modulos m
where m.codigo = 'MAN-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'MoveIt 2: planejar e executar');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 5, 'Fixação: manipulação', 'quiz', $licao$$licao$, $licao$[{"pergunta":"Quantos graus de liberdade são necessários para posicionar E orientar livremente uma ferramenta no espaço 3D?","opcoes":["3","4","6","7"],"correta":2},{"pergunta":"Por que o ROS usa quatérnios nas mensagens de orientação?","opcoes":["Evitam as singularidades (gimbal lock) dos ângulos de Euler e são fáceis de compor e interpolar","Ocupam menos memória que 3 ângulos","São mais fáceis de ler","O C++ exige"],"correta":0},{"pergunta":"O braço está totalmente esticado e a IK numérica pede velocidades de junta enormes. O que está acontecendo?","opcoes":["Bug no controlador","Proximidade de uma singularidade (o Jacobiano está perdendo posto)","O objeto está pesado","Os limites de junta estão errados"],"correta":1},{"pergunta":"Na cinemática inversa, quantas soluções podem existir?","opcoes":["Sempre exatamente uma","Nenhuma, uma, várias ou infinitas","Sempre duas","Sempre infinitas"],"correta":1},{"pergunta":"Por que \"anexar\" o objeto à garra na planning scene do MoveIt?","opcoes":["Para o planejador considerar o objeto carregado ao evitar colisões","Para o objeto ficar mais leve","Para a câmera ver o objeto","Para fechar a garra"],"correta":0}]$licao$::jsonb, 10
from public.modulos m
where m.codigo = 'MAN-01'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Fixação: manipulação');

-- DRN-02 · Drones autônomos para competição (Avançada, 5 lições)
insert into public.modulos (codigo, titulo, nivel, area, pontos, ordem, descricao, criterio_aceite, conteudo_url, duracao_estimada)
values ('DRN-02', 'Drones autônomos para competição', 'Avançada', 'Drones', 80, 15, 'Da missão por waypoints para autonomia de verdade, mirando a categoria de drones da CBR (RoboCup Brasil Flying Robots). Controle offboard com ROS 2, voo sem GPS, visão a bordo (marcadores, alvos), pouso de precisão, máquina de estados da missão e como uma equipe se prepara para competir. Recomendado ter feito VIS-02.', 'Em simulação (PX4 + Gazebo + ROS 2), uma missão autônoma no estilo da CBR: decolar sem GPS (posição vinda de visão ou do simulador como "captura de movimento"), localizar marcadores ArUco com a câmera do drone, executar a tarefa associada a cada marcador e pousar com precisão sobre a base, com vídeo, logs analisados e a máquina de estados documentada.', null, 150)
on conflict (codigo) do nothing;
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 1, 'O que muda numa competição de drones', 'texto', $licao$## A categoria

A **RoboCup Brasil Flying Robots**, na CBR, é a meta da GEAR para 2027. As provas mudam a cada ano, mas giram em torno de: voar **autonomamente em ambiente fechado**, **identificar alvos/marcadores** com visão, executar tarefas (entregar, inspecionar, pousar em locais específicos) e fazer isso **rápido e com segurança**.

**Leia o regulamento oficial do ano** assim que sair (site da CBR): ele define tamanho e peso máximos, sensores permitidos, pontuação e regras de segurança. Todo projeto começa por ele.

## Por que é difícil

- **Sem GPS** em ambiente fechado: a estimação de posição (DRN-01) vira o problema principal.
- **Visão a bordo** com pouco processamento e muita vibração.
- **Pouco tempo de voo** por bateria: cada teste conta.
- **Erros custam caro**: um bug derruba o drone e pode quebrar o frame.

## Estratégia de equipe

1. Tudo funciona **primeiro em simulação**, com o mesmo código que vai voar.
2. Voo real progressivo: hover manual → hover com posição → missão curta → missão completa.
3. Peças sobressalentes (hélices, braços, uma bateria a mais) e checklist de pré-voo impressa.
4. Cada voo gera log analisado. A pergunta de toda reunião: "o que os logs mostraram?".

## Arquitetura de software

```
câmera → nó de visão (ArUco, detector)  ┐
estimador / fusão (EKF2 do PX4)         ├→ máquina de estados da missão → setpoints offboard → PX4
                                         ┘
```$licao$, $licao$[]$licao$::jsonb, 30
from public.modulos m
where m.codigo = 'DRN-02'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'O que muda numa competição de drones');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 2, 'Controle offboard com ROS 2', 'texto', $licao$No modo **Offboard**, o computador de bordo manda setpoints contínuos (posição, velocidade ou atitude) e o PX4 executa os controles de baixo nível.

## A ponte PX4 ↔ ROS 2

O PX4 (versões 1.14+) fala ROS 2 nativamente via **uXRCE-DDS**: rode o `MicroXRCEAgent` e os tópicos aparecem como `/fmu/in/...` (comandos) e `/fmu/out/...` (estado). As mensagens são do pacote `px4_msgs`.

## O ritual do offboard

1. Começar a publicar `OffboardControlMode` (dizendo que tipo de setpoint vai mandar) e `TrajectorySetpoint` **antes** de trocar de modo, a ≥ 2 Hz (na prática 10–50 Hz).
2. Mandar o comando de trocar para Offboard e armar (`VehicleCommand`).
3. **Nunca parar de publicar**: se os setpoints pararem, o PX4 sai do Offboard (failsafe).

```python
def tick(self):                                # timer a 20 Hz
    self.pub_modo.publish(OffboardControlMode(position=True, timestamp=self.agora_us()))
    sp = TrajectorySetpoint(timestamp=self.agora_us())
    sp.position = [self.alvo_n, self.alvo_e, -self.altura]   # NED: z para BAIXO
    sp.yaw = self.alvo_yaw
    self.pub_sp.publish(sp)
```

O exemplo oficial "Offboard control using ROS 2" na documentação do PX4 (docs.px4.io) é o ponto de partida.

## ⚠️ Frames: NED × ENU

O PX4 usa **NED** (x Norte, y Leste, z **para baixo**); o ROS usa **ENU** (x Leste, y Norte, z para cima) e FLU no corpo do veículo. Altura de 2 m é z = −2 no PX4. Confundir isso é o bug nº 1 (o drone "decola" para o chão ou vai na direção errada). Converta em um único lugar.

## Voo indoor no simulador

Para simular "sem GPS", desligue o GPS nos parâmetros do EKF2 e alimente a posição por **visão externa** (`/fmu/in/vehicle_visual_odometry`), por exemplo usando a pose do próprio simulador como se fosse um sistema de captura de movimento. No drone real, essa fonte é câmera de fluxo óptico + sensor de distância, VIO (odometria visual-inercial) ou captura de movimento da arena, se o regulamento permitir.$licao$, $licao$[]$licao$::jsonb, 40
from public.modulos m
where m.codigo = 'DRN-02'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Controle offboard com ROS 2');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 3, 'Visão a bordo: achar alvos e pousar com precisão', 'texto', $licao$## Marcadores ArUco (VIS-01)

Detectar o marcador dá a pose dele **em relação à câmera**. Para usar no voo:

```
pose do marcador no mundo = T_mundo_drone · T_drone_camera · T_camera_marcador
```

T_drone_camera vem da montagem (meça bem ou calibre); T_mundo_drone vem do estimador.

## Câmera voltada para baixo

Para pousar e para achar alvos no chão, é a mais útil. Com o marcador no centro da imagem e a altura conhecida, o deslocamento em pixels vira deslocamento em metros (modelo pinhole + calibração).

## Pouso de precisão (o padrão)

1. Navegar até a região aproximada da base.
2. Buscar o marcador (padrão de busca em espiral ou varredura).
3. Alinhar no plano com controle **P/PI sobre o erro do marcador**, a uma altura fixa.
4. Descer devagar **mantendo o alinhamento**; se perder o marcador, subir e procurar de novo.
5. Abaixo de ~30 cm o marcador sai do campo de visão: use um marcador menor dentro do grande (marcadores aninhados) ou desça o finalzinho em velocidade constante.

O PX4 também tem um modo de pouso de precisão com alvo (landing target), que pode ser alimentado pela sua visão.

## Detecção de objetos

Para alvos que não são marcadores (objetos, pessoas, formas), use um detector leve (YOLO nano exportado para TensorRT num Jetson, VIS-02). Treine com imagens **tiradas do próprio drone**, na altura e no ângulo do voo, com borrão de movimento.

## Vibração e luz

- Isole a câmera da vibração (borracha) ou o rolling shutter deforma a imagem.
- Tempo de exposição curto (imagem mais escura, porém nítida) é melhor que imagem clara e borrada.
- Ambientes de competição têm luz forte e reflexo: teste sob luz parecida.$licao$, $licao$[]$licao$::jsonb, 35
from public.modulos m
where m.codigo = 'DRN-02'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Visão a bordo: achar alvos e pousar com precisão');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 4, 'Máquina de estados da missão e preparação', 'texto', $licao$## A missão como FSM (ou BT)

```
SOLO → ARMAR → DECOLAR → BUSCAR_ALVO → EXECUTAR_TAREFA → próximo alvo?
                               │                              │ não
                               └── timeout ──┐                ▼
                                             └──────→ VOLTAR_BASE → POUSO_PRECISO → SOLO
Em QUALQUER estado: bateria crítica, perda de estimação ou comando do piloto → POUSO DE EMERGÊNCIA
```

- Cada estado com **timeout** (nada pode ficar preso para sempre).
- Transições globais de segurança (IA-02: uma Behavior Tree organiza isso bem).
- **Log** de cada transição com timestamp: é o primeiro arquivo que você abre depois de um voo ruim.

## Testes em camadas

1. **Unitários** da lógica (pytest, sem simulador), como no GEAR Lab.
2. **SITL** completo, com falhas injetadas (perder o marcador, bateria baixa, ruído na posição).
3. **Voo real** de partes isoladas, depois a missão inteira.

## Checklist de competição

- Regulamento lido por todos; dúvidas enviadas à organização com antecedência.
- Baterias carregadas e etiquetadas (ciclos, data).
- Kit de reparo: hélices, braços, parafusos, cinta, solda, multímetro.
- Parâmetros do PX4 salvos e versionados (git!).
- Plano de voo e papéis definidos: piloto de segurança, operador, pessoa dos logs.
- Ensaio cronometrado da montagem: quanto tempo do "chegamos" ao "pronto para voar".

## O que diferencia equipes

Raramente é o algoritmo mais sofisticado. É **confiabilidade**: o drone que faz 80% da prova em todas as tentativas vence o que faz 100% uma vez em cinco. Teste, registre, simplifique.$licao$, $licao$[]$licao$::jsonb, 35
from public.modulos m
where m.codigo = 'DRN-02'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Máquina de estados da missão e preparação');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 5, 'Fixação: drones autônomos', 'quiz', $licao$$licao$, $licao$[{"pergunta":"No PX4 (NED), qual setpoint faz o drone ficar a 2 m de altura?","opcoes":["z = +2","z = −2","z = 0","Depende do ROS_DOMAIN_ID"],"correta":1},{"pergunta":"O que acontece se o seu nó parar de publicar setpoints no modo Offboard?","opcoes":["O drone mantém o último setpoint para sempre","O PX4 detecta a perda e sai do Offboard (failsafe)","O drone desarma no ar","Nada"],"correta":1},{"pergunta":"Durante o pouso de precisão, o marcador saiu da imagem perto do chão. Boa solução de projeto?","opcoes":["Marcadores aninhados (um menor dentro do maior) ou descer o trecho final em velocidade constante","Aumentar a velocidade de descida","Desligar a câmera","Voltar para a decolagem"],"correta":0},{"pergunta":"O que mais diferencia equipes em competição, segundo a experiência prática?","opcoes":["O algoritmo mais sofisticado","Confiabilidade: cumprir a prova de forma consistente em todas as tentativas","O drone maior","A câmera de maior resolução"],"correta":1},{"pergunta":"Por que todo estado da missão deve ter timeout?","opcoes":["Para economizar bateria","Para a missão nunca ficar presa num estado (ex.: buscando um alvo que não vai aparecer)","O PX4 exige","Para gerar logs"],"correta":1}]$licao$::jsonb, 10
from public.modulos m
where m.codigo = 'DRN-02'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Fixação: drones autônomos');

-- IA-03 · Pesquisa em robótica e IA: do artigo ao resultado (Avançada, 5 lições)
insert into public.modulos (codigo, titulo, nivel, area, pontos, ordem, descricao, criterio_aceite, conteudo_url, duracao_estimada)
values ('IA-03', 'Pesquisa em robótica e IA: do artigo ao resultado', 'Avançada', 'IA', 60, 16, 'A competência-base da trilha de Pesquisa. Ler e achar artigos, reproduzir um resultado, desenhar experimentos e analisar com estatística, escrever (LaTeX) e apresentar, além do caminho de IC, eventos e pós-graduação, com ética e integridade.', 'Relatório técnico (LaTeX, 4–8 páginas, no repositório com o código) reproduzindo um resultado de um artigo de robótica ou IA: resumo do artigo, o que foi reproduzido, protocolo experimental, resultados com várias execuções e intervalos de confiança, comparação com o artigo e discussão honesta das diferenças.', null, 145)
on conflict (codigo) do nothing;
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 1, 'Encontrar e ler artigos sem se afogar', 'texto', $licao$## Onde procurar

- **Google Scholar** e **Semantic Scholar**: busca e "citado por" (para ver o que veio depois).
- **arXiv** (cs.RO, cs.LG, cs.CV): pré-prints, onde a área se move primeiro. Pré-print **não passou por revisão**: leia com espírito crítico.
- Conferências da área: **ICRA, IROS, RSS, CoRL** (robótica), **NeurIPS, ICML, ICLR** (ML), **CVPR, ICCV** (visão). No Brasil: **LARS/SBR**, **SBIA/ENIAC**, **CBA**.
- **Portal de Periódicos CAPES**: acesso a artigos pagos pela rede da UFSCar.
- **Papers with Code**: artigos ligados a código e benchmarks.

## Ler em três passadas

1. **5–10 min**: título, resumo, figuras, conclusão. "Isto me interessa? Qual é a contribuição?"
2. **1 h**: introdução, método (sem se prender em toda equação), experimentos. Anote: problema, ideia principal, como avaliaram, contra o que compararam, limitações.
3. **Horas** (só para os artigos centrais): reproduzir mentalmente cada passo e equação, desconfiar de cada escolha.

## Fichamento

Para cada artigo, uma nota curta: referência, problema, método em 3 frases, resultados principais com números, o que você achou fraco, ideias que surgiram. Um gerenciador de referências (**Zotero**, gratuito) com essas notas vira seu maior patrimônio de pesquisa.

## Revisão de literatura

Comece por um **survey** recente do tema; siga as referências para trás e o "citado por" para frente. Organize por **abordagem**, não por artigo: "métodos clássicos", "aprendizado de ponta a ponta", "híbridos". As lacunas entre os grupos são onde moram as perguntas de pesquisa.$licao$, $licao$[]$licao$::jsonb, 30
from public.modulos m
where m.codigo = 'IA-03'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Encontrar e ler artigos sem se afogar');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 2, 'Reproduzir um resultado', 'texto', $licao$Reproduzir é a melhor escola de pesquisa: você aprende o método de verdade, descobre os detalhes que o artigo não conta e ganha uma base para a sua contribuição.

## Escolha bem

- Artigo com **código e dados disponíveis** (comece por eles).
- Escopo que caiba no seu computador ou no Colab (não tente reproduzir um modelo treinado em 1000 GPUs).
- Um **resultado específico** (uma tabela, uma figura), não o artigo inteiro.

## Processo

1. Rode o código original como veio e anote **tudo** que precisou mudar (versões, dependências).
2. Confira se reproduz o número do artigo com a configuração deles.
3. Se não reproduz: hiperparâmetros escondidos, seeds, pré-processamento, versão de biblioteca, hardware. Investigue com método, uma variável por vez.
4. Depois, vá além: outra semente, outro ambiente, uma ablação (tirar uma parte do método e ver o efeito).

## Higiene de experimento

- Tudo no **git**, com o commit registrado em cada resultado.
- Configurações em arquivo (YAML), não editadas à mão no código.
- Sementes fixas e registradas.
- Registre ambiente (`pip freeze`, versão de CUDA).
- Ferramentas como **Weights & Biases** ou **MLflow** (ou um CSV bem feito) para rastrear execuções.

## Resultado negativo também é resultado

"Não reproduzimos o número X; com estas mudanças chegamos a Y; suspeitamos de Z" é um relatório valioso e honesto. Esconder a diferença não é.$licao$, $licao$[]$licao$::jsonb, 35
from public.modulos m
where m.codigo = 'IA-03'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Reproduzir um resultado');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 3, 'Experimentos e estatística', 'texto', $licao$## Pergunta → hipótese → experimento

Antes de rodar: qual pergunta? Qual resultado confirmaria ou refutaria a hipótese? Qual a métrica? Quais as condições de comparação (baselines, mesmos dados, mesmo orçamento de computação)?

## Variância é tudo

Uma execução não diz nada em RL, em treino de redes ou em robô real. Faça **várias execuções** (sementes, tentativas) e reporte:

- **média ± desvio padrão**, ou melhor, **intervalo de confiança de 95%**;
- para poucas execuções e distribuições estranhas, **bootstrap** (reamostrar as execuções) é simples e robusto.

```python
import numpy as np
r = np.array([0.82, 0.75, 0.88, 0.79, 0.84])           # 5 sementes
boots = [np.mean(np.random.choice(r, len(r))) for _ in range(10_000)]
print(r.mean(), np.percentile(boots, [2.5, 97.5]))      # média e IC 95%
```

## Comparar métodos

Diferença dentro dos intervalos de confiança sobrepostos = você **não** pode dizer que um é melhor. Testes estatísticos (t de Welch, Mann–Whitney) ajudam; em RL, a biblioteca **rliable** implementa as boas práticas (média interquartil, perfis de desempenho).

## Armadilhas clássicas

- Ajustar hiperparâmetros do seu método com cuidado e usar o baseline com valores padrão ("baseline fraco").
- Escolher a semente que deu certo.
- Reportar no conjunto de teste depois de olhar para ele várias vezes (IA-01).
- Gráfico com eixo truncado que exagera diferenças pequenas.

## Robô real

Ensaios com N tentativas por condição, ordem das condições alternada (bateria e desgaste mudam ao longo do dia), critérios de sucesso definidos **antes**.$licao$, $licao$[]$licao$::jsonb, 35
from public.modulos m
where m.codigo = 'IA-03'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Experimentos e estatística');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 4, 'Escrever, apresentar e seguir carreira', 'texto', $licao$## Estrutura de artigo (e do relatório da comprovação)

1. **Resumo**: problema, método, resultado principal com número, em ~150 palavras.
2. **Introdução**: por que importa, o que falta na literatura, **contribuições em tópicos**.
3. **Trabalhos relacionados**: organizado por abordagem, posicionando o seu trabalho.
4. **Método**: o suficiente para alguém reproduzir.
5. **Experimentos**: protocolo, baselines, métricas, resultados, ablações.
6. **Discussão e limitações**: honestas.
7. **Conclusão** e trabalhos futuros.

## LaTeX

O padrão da área. Use o **Overleaf** (colaborativo, no navegador) com o template da conferência ou da SBC. BibTeX para referências (o Zotero exporta). Figuras em vetor (PDF/SVG), legíveis em preto e branco, com legendas que se explicam sozinhas.

## Escrever bem é reescrever

Frases curtas, uma ideia por parágrafo, termos consistentes. Peça para alguém de fora da área ler a introdução: se não entendeu a motivação, reescreva.

## Apresentar

Slides com **uma mensagem por slide**, figuras grandes, poucos textos. Ensaie com tempo cronometrado. Tenha um vídeo do robô de reserva (a demo ao vivo sempre falha na hora).

## Integridade e ética

- Cite tudo o que usou; nada de copiar texto (nem "parafrasear de perto").
- Ferramentas de IA para escrever: use com transparência e conforme as regras do evento ou do periódico; a responsabilidade pelo conteúdo é sua.
- Dados com pessoas exigem cuidado (privacidade, consentimento; projetos podem precisar de comitê de ética).
- Autoria: quem contribuiu de verdade.

## O caminho

**IC** (com bolsa PIBIC/FAPESP ou voluntária) → artigo em evento nacional (SBR/LARS, ENIAC) → evento internacional → mestrado/doutorado ou indústria de P&D. Prêmios como o Jovem Cientista e programas de verão (como o Summer@EPFL) valorizam exatamente essas experiências. Na GEAR, a trilha de **Pesquisa** existe para encurtar esse caminho: converse com a diretoria e com os professores orientadores.$licao$, $licao$[]$licao$::jsonb, 35
from public.modulos m
where m.codigo = 'IA-03'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Escrever, apresentar e seguir carreira');
insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)
select m.id, 5, 'Fixação: pesquisa', 'quiz', $licao$$licao$, $licao$[{"pergunta":"Seu método teve média 0,84 ± 0,06 e o baseline 0,81 ± 0,07, em 3 sementes. Conclusão correta?","opcoes":["O método é claramente melhor","Não dá para afirmar que é melhor: a diferença está dentro da variação; precisa de mais execuções/teste estatístico","O baseline é melhor","O experimento está errado"],"correta":1},{"pergunta":"Qual é uma prática de \"baseline fraco\" que distorce comparações?","opcoes":["Sintonizar com cuidado só o seu método e usar o baseline com os valores padrão","Rodar várias sementes","Usar os mesmos dados para todos","Reportar intervalos de confiança"],"correta":0},{"pergunta":"Ao escolher um artigo para reproduzir, o melhor ponto de partida é:","opcoes":["O artigo mais citado da área, independente do custo","Um resultado específico de um artigo com código e dados disponíveis e escopo viável","Um artigo sem código, para ser original","O artigo mais recente do arXiv"],"correta":1},{"pergunta":"Na primeira passada de leitura de um artigo, você deve:","opcoes":["Ler título, resumo, figuras e conclusão para decidir se vale aprofundar","Conferir todas as equações","Reimplementar o método","Ler só as referências"],"correta":0},{"pergunta":"Você não conseguiu reproduzir o número do artigo. O relatório deve:","opcoes":["Omitir a diferença","Ajustar os dados até bater","Reportar a diferença, o que foi tentado e as hipóteses para a discrepância","Desistir do relatório"],"correta":2}]$licao$::jsonb, 10
from public.modulos m
where m.codigo = 'IA-03'
  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = 'Fixação: pesquisa');

-- Recomendado antes: só preenche onde ninguém escolheu outro pelo site
update public.modulos m set requisito_id = r.id from public.modulos r
where m.codigo = 'PRG-02' and r.codigo = 'PRG-01' and m.requisito_id is null;
update public.modulos m set requisito_id = r.id from public.modulos r
where m.codigo = 'EMB-01' and r.codigo = 'ELE-01' and m.requisito_id is null;
update public.modulos m set requisito_id = r.id from public.modulos r
where m.codigo = 'MOV-01' and r.codigo = 'EMB-01' and m.requisito_id is null;
update public.modulos m set requisito_id = r.id from public.modulos r
where m.codigo = 'ROS-01' and r.codigo = 'PRG-02' and m.requisito_id is null;
update public.modulos m set requisito_id = r.id from public.modulos r
where m.codigo = 'MOV-02' and r.codigo = 'ROS-01' and m.requisito_id is null;
update public.modulos m set requisito_id = r.id from public.modulos r
where m.codigo = 'ROS-02' and r.codigo = 'ROS-01' and m.requisito_id is null;
update public.modulos m set requisito_id = r.id from public.modulos r
where m.codigo = 'MOV-03' and r.codigo = 'ROS-01' and m.requisito_id is null;
update public.modulos m set requisito_id = r.id from public.modulos r
where m.codigo = 'CTL-01' and r.codigo = 'ROS-01' and m.requisito_id is null;
update public.modulos m set requisito_id = r.id from public.modulos r
where m.codigo = 'VIS-01' and r.codigo = 'PRG-02' and m.requisito_id is null;
update public.modulos m set requisito_id = r.id from public.modulos r
where m.codigo = 'VIS-02' and r.codigo = 'VIS-01' and m.requisito_id is null;
update public.modulos m set requisito_id = r.id from public.modulos r
where m.codigo = 'EMB-02' and r.codigo = 'EMB-01' and m.requisito_id is null;
update public.modulos m set requisito_id = r.id from public.modulos r
where m.codigo = 'ELE-02' and r.codigo = 'ELE-01' and m.requisito_id is null;
update public.modulos m set requisito_id = r.id from public.modulos r
where m.codigo = 'CAD-01' and r.codigo = 'MEC-01' and m.requisito_id is null;
update public.modulos m set requisito_id = r.id from public.modulos r
where m.codigo = 'IA-01' and r.codigo = 'PRG-02' and m.requisito_id is null;
update public.modulos m set requisito_id = r.id from public.modulos r
where m.codigo = 'MOV-04' and r.codigo = 'ROS-02' and m.requisito_id is null;
update public.modulos m set requisito_id = r.id from public.modulos r
where m.codigo = 'DRN-01' and r.codigo = 'CTL-01' and m.requisito_id is null;
update public.modulos m set requisito_id = r.id from public.modulos r
where m.codigo = 'IA-02' and r.codigo = 'ROS-02' and m.requisito_id is null;
update public.modulos m set requisito_id = r.id from public.modulos r
where m.codigo = 'RL-01' and r.codigo = 'IA-01' and m.requisito_id is null;
update public.modulos m set requisito_id = r.id from public.modulos r
where m.codigo = 'RL-02' and r.codigo = 'RL-01' and m.requisito_id is null;
update public.modulos m set requisito_id = r.id from public.modulos r
where m.codigo = 'CTL-02' and r.codigo = 'CTL-01' and m.requisito_id is null;
update public.modulos m set requisito_id = r.id from public.modulos r
where m.codigo = 'MAN-01' and r.codigo = 'MOV-03' and m.requisito_id is null;
update public.modulos m set requisito_id = r.id from public.modulos r
where m.codigo = 'DRN-02' and r.codigo = 'DRN-01' and m.requisito_id is null;
update public.modulos m set requisito_id = r.id from public.modulos r
where m.codigo = 'IA-03' and r.codigo = 'IA-01' and m.requisito_id is null;

-- =============================================================================
-- CONFERÊNCIA — rode logo após aplicar
--
--   select nivel, count(*) competencias, sum((select count(*) from public.licoes l where l.modulo_id = m.id)) licoes
--   from public.modulos m where codigo is not null group by nivel;
--   -- esperado: 7 Fundamental, 12 Principal, 7 Avançada; 136 lições no total
-- =============================================================================
