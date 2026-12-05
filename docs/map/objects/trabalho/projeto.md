---
type: object
cluster: trabalho
universe: live
status: verified 2026-12-05 @ eb7ab27
description: tabelas sprints, sprint_atualizacoes
entity: supabase/008_eventos_avisos_sprints.sql
---

# Projeto (sprints)

O **projeto** da interface é a tabela `sprints` (nome anterior à 042). `sprint_atualizacoes` é o diário de atividade dele.

## Why this shape

O nome ficou para não migrar dados. A 042 transformou sprint em projeto e acrescentou o documento de interfaces, que o time inteiro edita. A escrita fica restrita à própria frente (010), e a diretoria escreve em qualquer uma (011).

## Shape

- `sprints` em `supabase/008_eventos_avisos_sprints.sql:71`; `trilha`→`frente` em `supabase/013_frentes_e_diretores.sql:18`
- `sprint_atualizacoes` em `supabase/021_sprints_progresso_bloqueado_e_diario.sql:74`
- andamento: `guardar_andamento_sprint()` em `supabase/042_organizacao_fase1.sql:147`
- páginas por trilha: `app/membros/sprints/{competicao,pesquisa,projetos}/page.tsx`; regra em `lib/sprints.ts`, `lib/projetos.ts`

## Connected to

- **owns:** [tarefas](tarefa.md) (opcional desde a 042)
- **owned-by:** uma frente
- **looks-like-but-is-not:** um sprint ágil: aqui é o projeto inteiro, com ou sem prazo

## If you change this

- **Hits:** `components/sprint-*.tsx`, `components/frente-painel.tsx`, /membros/tarefas, o calendário (prazos) e o diretório (projetos da pessoa)
- **Does not hit:** [tarefa](tarefa.md): mudar o estado de uma tarefa não muda o projeto

## Surfaces

| Surface | Role |
|---|---|
| membros da frente | escrevem |
| diretoria | escreve em qualquer frente |
| membro aprovado | lê |

## See

- Source: [supabase/008_eventos_avisos_sprints.sql](../../../../supabase/008_eventos_avisos_sprints.sql)
