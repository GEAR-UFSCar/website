---
type: object
cluster: administracao
universe: live
status: verified 2026-12-05 @ eb7ab27
description: tabelas caixa_lancamentos
entity: supabase/033_tarefas_horas_caixa_selecao.sql
---

# Caixa

Os lançamentos de entrada e saída do caixa da entidade.

## Why this shape

Só a diretoria e a tesouraria escrevem (`e_financeiro()`). Desde a 035 todo membro lê, conforme o Regimento art. 49.

## Shape

- `caixa_lancamentos` em `supabase/033_tarefas_horas_caixa_selecao.sql:315`; `e_financeiro()` em `supabase/035_documentacao_integrada.sql:74`

## Connected to

- **joins:** [gasto](gasto.md)

## If you change this

- **Hits:** /membros/administracao/caixa, /membros/gastos e `components/compras.tsx`
- **Does not hit:** `parametros`

## Surfaces

| Surface | Role |
|---|---|
| financeiro | escreve |
| membros | leem |

## See

- Source: [supabase/033_tarefas_horas_caixa_selecao.sql](../../../../supabase/033_tarefas_horas_caixa_selecao.sql)
