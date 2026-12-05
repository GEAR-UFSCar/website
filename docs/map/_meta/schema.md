# Schema do mapa

## Tipos de nó (fechados)

- `object`: um conceito do sistema; pode agrupar tabelas que só existem juntas (ex.: `votacoes` + `votos`). Template: [object.md](../_templates/object.md).
- `process`: um movimento que de fato roda. Template: [process.md](../_templates/process.md).

## Frontmatter

- `cluster`: um dos grupos em `objects/`: `pessoas-e-acesso`, `trabalho`, `academia`, `agenda`, `administracao`, `participacao`.
- `universe`: `live` | `leftover` | `ghost`.
- `status`: `stub` | `stale` | `verified AAAA-MM-DD @ <commit>`. `verified` só com data, commit e citações `arquivo:linha`.
- `description`: as tabelas que o card cobre (aparece no `_index.md`).

## Nomes

Arquivos em kebab-case, sem acento (`candidatura-e-selecao.md`). Títulos com acento. `_index.md` é gerado por `_tools/index.py`: não edite à mão.
