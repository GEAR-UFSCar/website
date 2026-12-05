---
type: object
cluster: agenda
universe: live
status: verified 2026-12-05 @ eb7ab27
description: tabelas avisos
entity: supabase/008_eventos_avisos_sprints.sql
---

# Aviso (mural)

Recado no mural da área de membros, que pode ser fixado.

## Shape

- `avisos` em `supabase/008_eventos_avisos_sprints.sql:56`

## Connected to

- **looks-like-but-is-not:** a view `alertas`, que é calculada e não é escrita por ninguém (`supabase/046_avisos_de_partida.sql:20`)

## If you change this

- **Hits:** /membros/mural, o dashboard, `lib/novidades.ts` e `components/mural-*.tsx`
- **Does not hit:** a view `alertas`

## Surfaces

| Surface | Role |
|---|---|
| quem tem cargo | escreve e fixa |
| membros | leem |

## See

- Source: [supabase/008_eventos_avisos_sprints.sql](../../../../supabase/008_eventos_avisos_sprints.sql)
