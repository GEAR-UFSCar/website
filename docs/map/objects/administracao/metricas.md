---
type: object
cluster: administracao
universe: live
status: verified 2026-12-05 @ eb7ab27
description: tabelas metricas_periodo
entity: supabase/019_metricas.sql
---

# Métricas (PROEX)

Métricas por semestre (`2026.2`) no modelo insumos → atividades → resultados → impacto, gerais (só a diretoria edita) ou por frente.

## Why this shape

O formato do período é fechado porque `proximoPeriodo()` em `lib/metricas.ts` depende dele.

## Shape

- `metricas_periodo` em `supabase/019_metricas.sql:58`; regra em `lib/metricas.ts`

## If you change this

- **Hits:** /membros/metricas e `components/metricas-*.tsx`
- **Does not hit:** o dashboard de desempenho (que lê `progresso` e tarefas)

## Surfaces

| Surface | Role |
|---|---|
| quem tem cargo | escreve |
| membros | leem |

## See

- Source: [supabase/019_metricas.sql](../../../../supabase/019_metricas.sql)
