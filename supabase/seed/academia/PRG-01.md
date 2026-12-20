---
codigo: PRG-01
titulo: Linux, terminal e Git do zero
nivel: Fundamental
area: Programação
pontos: 20
ordem: 10
descricao: O ponto de partida de todo mundo. Nenhum conhecimento prévio: você sai sabendo andar no terminal do Linux e versionar código com Git e GitHub, que é como todo projeto da GEAR é feito.
criterio: Link de um repositório público seu no GitHub com README explicando o que ele é, pelo menos 3 commits com mensagens descritivas e 1 pull request feito de um branch e mesclado na main.
---
@@ texto 15 | Por que robótica roda em Linux
Se você nunca usou Linux, tudo bem: quase todo mundo que entra na GEAR começa assim. Mas vale entender **por que** a gente insiste nele.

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

> **Combinado:** ninguém aprende terminal lendo. Abra um terminal (WSL, Codespaces ou Linux) e digite cada comando das próximas lições.

@@ texto 30 | Terminal essencial: andar, ler e mexer em arquivos
O terminal é uma conversa: você digita um comando, ele responde. A estrutura quase sempre é:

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
4. Descubra quantas linhas tem `/etc/passwd` com `cat /etc/passwd | wc -l`.

@@ texto 25 | Permissões, processos e pacotes
Três assuntos que aparecem toda vez que algo "não funciona" num robô.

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

Abre um terminal **dentro** de outra máquina pela rede. É assim que se programa um robô sem tela.

@@ texto 35 | Git: salvar o histórico do seu código
Já salvou arquivos como `codigo_final_v2_AGORA_VAI.py`? O Git resolve isso: ele guarda **fotos** (commits) do projeto inteiro ao longo do tempo, e você volta a qualquer uma.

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
- Jogo para treinar branches: learngitbranching.js.org

@@ texto 35 | GitHub, branches e pull requests: trabalhar em equipe
Git é a ferramenta; o **GitHub** é o lugar na internet onde os repositórios moram e onde a equipe colabora. A GEAR fica em `github.com/GEAR-UFSCar`.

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

Faça exatamente o que o critério pede: um repositório público seu, com README, 3 ou mais commits bem escritos e **um PR feito a partir de um branch e mesclado**. Pode ser qualquer coisa: suas anotações do terminal, um script, uma receita de bolo em Markdown. O que vale é o fluxo.

@@ quiz 10 | Fixação: terminal e Git
Responda sem consultar. Errou? Leia a explicação e volte na lição.
? Você está em /home/ana/gear e roda `cd ..`. Onde você fica?
- /home/ana/gear/..
* /home/ana
- /home
- Na pasta pessoal (~)
> `..` é a pasta "pai" da atual.

? Seu script `rodar.sh` dá "Permission denied". O que resolve?
- sudo rodar.sh
* chmod +x rodar.sh
- rm rodar.sh e criar de novo
- git add rodar.sh
> Falta a permissão de execução (x). sudo não é a resposta para tudo.

? Qual a diferença entre `>` e `>>`?
* `>` sobrescreve o arquivo; `>>` acrescenta no final
- `>` acrescenta; `>>` sobrescreve
- São iguais
- `>>` é só para arquivos grandes

? Você abriu um terminal novo e `ros2` diz "command not found". Causa mais provável?
- O ROS foi desinstalado
* Faltou o `source` do setup do ROS nesse terminal
- Precisa reiniciar o computador
- Falta sudo
> Cada terminal novo começa sem as variáveis do ROS, a menos que o source esteja no ~/.bashrc.

? Qual é a sequência certa para salvar uma mudança no histórico do Git?
- git commit → git add → git push
* git add → git commit → (git push para enviar ao GitHub)
- git push → git add → git commit
- git save

? Para que serve um branch?
- Para apagar commits antigos
* Para trabalhar numa mudança sem mexer na main até ela estar pronta
- Para enviar o código ao GitHub
- É o mesmo que um commit

? Você fez commit de uma senha e depois apagou o arquivo em outro commit. A senha está segura?
- Sim, o arquivo foi apagado
* Não: ela continua no histórico; troque a senha
- Sim, se o repositório for privado
> Tudo o que entra num commit fica no histórico. Trate como vazada.
