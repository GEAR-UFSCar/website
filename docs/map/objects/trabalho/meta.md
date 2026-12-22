---
type: object
cluster: trabalho
universe: live
status: verified 2026-12-05 @ eb7ab27
description: tabelas metas
entity: supabase/017_metas.sql
---

# Meta

Metas da entidade ou de uma frente, ligadas por `frente_vinculada`.

## Why this shape

Nasceu com `frente_vinculada`, e não com `trilha_vinculada`, para manter um único vocabulário depois do rename da 013.

## Shape

- `metas` em `supabase/017_metas.sql:25`; regra em `lib/metas.ts`

## Connected to

- **joins:** frente
- **looks-like-but-is-not:** a meta de pontos do [ciclo](ciclo.md)

## If you change this

- **Hits:** /membros/metas, o dashboard /membros, o calendário e `components/meta-*.tsx`
- **Does not hit:** [ciclo](ciclo.md)

## Surfaces

| Surface | Role |
|---|---|
| quem tem cargo | escreve |
| membros | leem |

## See

- Source: [supabase/017_metas.sql](../../../../supabase/017_metas.sql)
