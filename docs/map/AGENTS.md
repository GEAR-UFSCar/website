# Mapa do sistema — site do GEAR

Mapa para editar este repositório sem segurar tudo na cabeça: os conceitos (objects), os movimentos (processes) e o que muda quando você mexe em um deles (effects). Quem manda é o código: o mapa cita, não repete.

## Nomes que não batem

| Na interface | No banco / código |
|---|---|
| Projeto | `sprints` |
| Tarefa | `sprint_tarefas` |
| Competência | `modulos` |
| Comprovação | `progresso` |
| Gasto | `pedidos_compra` |
| Trilha | `frente` (coluna; renomeada na 013) |
| Ciclo (Academia, 2 semanas) | `ciclos`, que **não** é `ciclos_selecao` (processo seletivo) |

## Onde ir

| Para | Abra |
|---|---|
| entender um conceito ou tabela | [objects/](objects/CONTEXT.md) → o `_index.md` do grupo → o card |
| entender um fluxo (login, revisão, migração, deploy) | [processes/](processes/_index.md) |
| "vou mudar X, o que mais quebra?" | [effects/](effects/CONTEXT.md) |
| como ler o mapa, live / leftover / ghost | [CONTEXT.md](CONTEXT.md) |
| regras dos cards, ou criar um card novo | [_meta/schema.md](_meta/schema.md) e [_templates/](_templates/object.md) |

## A regra

Card e código discordam? O código vence: corrija o card e atualize o `status`. Depois de mexer em cards, rode `python3 -I docs/map/_tools/index.py objects/<grupo>` e `python3 -I docs/map/_tools/links.py`.
