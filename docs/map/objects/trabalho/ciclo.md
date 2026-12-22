---
type: object
cluster: trabalho
universe: live
status: verified 2026-12-05 @ eb7ab27
description: tabelas ciclos
entity: supabase/044_organizacao_fase3.sql
---

# Ciclo de 2 semanas

Janela de duas semanas com meta de pontos da Academia. `ciclo_atual()` devolve o ciclo que cobre hoje.

## Why this shape

A tarefa assumida entra no ciclo atual. Sem ciclo cobrindo hoje, assumir ainda funciona, mas a meta perde a referência, e a view `alertas` avisa a diretoria (`sem_ciclo`, 046).

## Shape

- `ciclos` em `supabase/044_organizacao_fase3.sql:25`; `ciclo_atual()` em `:42`

## Connected to

- **owns:** as [tarefas](tarefa.md) do ciclo
- **looks-like-but-is-not:** `ciclos_selecao` ([seleção](../pessoas-e-acesso/candidatura-e-selecao.md))

## If you change this

- **Hits:** /membros/ciclos, /membros/desempenho, `components/painel-organizacao.tsx` e o alerta `sem_ciclo`
- **Does not hit:** o ciclo do processo seletivo e o CTA da home

## Surfaces

| Surface | Role |
|---|---|
| diretoria | cria (`components/ciclo-form.tsx`) |
| membros | leem |

## See

- Source: [supabase/044_organizacao_fase3.sql](../../../../supabase/044_organizacao_fase3.sql)
