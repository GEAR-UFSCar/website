---
type: object
cluster: academia
universe: live
status: verified 2026-12-05 @ eb7ab27
description: tabelas progresso
entity: supabase/043_organizacao_fase2.sql
---

# Comprovação (progresso)

A **comprovação** da interface é a tabela `progresso`: evidência de que a pessoa domina uma competência, com estado Enviada → Em revisão → Ajustes/Aprovada.

## Why this shape

Só a aprovação por um revisor vale ponto, e `concluido_em` passou a significar "aprovada em". Os concluídos antigos viraram Aprovada com `legado = true`. O membro não marca nada como concluído sozinho.

## Shape

- `progresso` em `supabase/002_academia.sql:23`; `estado` em `supabase/043_organizacao_fase2.sql:69`; `legado` em `:78`
- `enviar_comprovacao()` em `supabase/043_organizacao_fase2.sql:100`; `revisar_comprovacao()` em `:168`

## Connected to

- **owned-by:** [competência](competencia.md) e [perfil](../pessoas-e-acesso/perfil.md)
- **looks-like-but-is-not:** [lição feita](licao.md), que é treino e não vale ponto

## If you change this

- **Hits:** a view `fila_revisao`, a soma de pontos (dashboard, /membros/desempenho, `components/painel-organizacao.tsx`) e a meta do [ciclo](../trabalho/ciclo.md)
- **Does not hit:** `licoes_feitas`

## Surfaces

| Surface | Role |
|---|---|
| membro | envia evidência |
| revisor | aprova ou pede ajustes |

## See

- Source: [supabase/043_organizacao_fase2.sql](../../../../supabase/043_organizacao_fase2.sql)
