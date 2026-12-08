---
codigo: CAD-01
titulo: CAD para robótica
nivel: Principal
area: CAD
pontos: 40
ordem: 18
requisito: MEC-01
descricao: Modelagem paramétrica de peças e montagens de robô (Onshape ou FreeCAD), projeto pensado para impressão 3D e corte, desenho técnico e o caminho do CAD para a simulação (exportar malhas e URDF).
criterio: Link do documento CAD (Onshape público ou arquivos FreeCAD no repositório) com a montagem completa de um robô ou subsistema (mínimo 5 peças próprias + componentes comprados importados), totalmente parametrizado (mudar uma medida principal atualiza tudo), com a URDF gerada a partir dele abrindo no RViz.
---
@@ texto 30 | Modelagem paramétrica: pensar em intenção
CAD paramétrico não é "desenhar": é **descrever a intenção** de projeto. Se a distância entre rodas mudar de 155 para 170 mm, o chassi, os furos e o suporte do motor devem se ajustar sozinhos.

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

A ordem importa: um furo depende da face onde foi feito. Nomeie features importantes ("Furos_motor") e evite depender de arestas de filetes (são as primeiras a "quebrar" quando algo muda).

@@ texto 30 | Montagens e componentes comprados
## Montagem

Peças posicionadas com **mates/restrições** que imitam a realidade: fixo (rigid), revoluto (eixo da roda), deslizante. Com a montagem você:

- confere se tudo cabe e se nada colide (interferência);
- simula o movimento das juntas;
- calcula massa e centro de massa (com materiais atribuídos).

## Não modele o que dá para baixar

Motores, servos, rolamentos, placas, parafusos: quase todos têm modelo pronto no site do fabricante, no **GrabCAD** ou no catálogo do próprio Onshape. Importe em **STEP**. Modelar o Raspberry Pi do zero é perda de tempo; posicionar os furos de fixação dele certo é o que importa.

## Top-down: projetar a partir da montagem

Para robôs, desenhe primeiro um **esboço de layout** (posição de rodas, bateria, placa, sensores) e derive as peças dele. Quando o layout muda, as peças acompanham.

## Centro de massa

Bateria é a peça mais pesada: coloque **baixa e centralizada**. Centro de massa alto e longe das rodas tomba o robô na frenagem e prejudica a tração.

@@ texto 30 | Projeto para fabricação (DFM)
O modelo bonito que não dá para fabricar não serve. Para cada processo:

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

Antes de fabricar, peça para outra pessoa abrir o modelo e procurar: furo sem acesso para chave, cabo sem caminho, conector sem espaço, parafuso que não alcança.

@@ texto 30 | Do CAD para a simulação
O mesmo modelo pode virar o gêmeo digital do robô no Gazebo, como o `gear_rover` do GEAR Lab (que foi feito com formas simples).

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

Mudou o chassi no CAD → reexporta → a simulação já reflete a massa e o formato novos. Projeto mecânico e software passam a evoluir juntos, que é exatamente o que um time de competição precisa.

@@ quiz 10 | Fixação: CAD
? O que significa um esboço "totalmente definido"?
- Que tem cor
* Que todas as posições e medidas estão fixadas por restrições e cotas, sem nada solto
- Que já foi extrudado
- Que foi exportado em STL

? Sua malha apareceu 1000 vezes maior no Gazebo. Causa provável?
* Exportou em milímetros e a URDF espera metros
- A inércia está errada
- Faltou a colisão
- O Gazebo está desatualizado

? Para a geometria de colisão da URDF, o melhor é:
- A malha mais detalhada possível
* Formas simples (caixas, cilindros) que aproximam a peça
- Não ter colisão
- A mesma malha visual

? Onde colocar a bateria num robô móvel?
- No topo, para facilitar a troca
* Baixa e centralizada entre as rodas
- Na frente, como contrapeso
- Tanto faz

? Furo horizontal impresso em FDM saiu oval. Uma solução no CAD:
- Aumentar o infill
* Desenhar furo em formato de gota (teardrop)
- Imprimir mais rápido
- Usar PLA
