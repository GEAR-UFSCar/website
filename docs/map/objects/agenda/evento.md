---
type: object
cluster: agenda
universe: live
status: verified 2026-12-05 @ eb7ab27
description: tabelas eventos, eventos_presencas
entity: supabase/008_eventos_avisos_sprints.sql
---

# Evento

Item do calendário (interno ou externo, com recorrência), mais as confirmações de presença (`eventos_presencas`).

## Why this shape

O evento é a fonte da agenda pública (038), do feed .ics e da chamada que gera horas. `escopo` (Interno/Externo, 042) e `tipo` são coisas diferentes.

## Shape

- `eventos` em `supabase/008_eventos_avisos_sprints.sql:35`; `eventos_presencas` em `supabase/027_calendario_completo.sql:55`
- dados do calendário em `lib/calendario-dados.ts`, `lib/calendario.ts`; agenda pública em `lib/agenda.ts`

## Connected to

- **owns:** [chamada](horas.md)
- **joins:** frente
- **looks-like-but-is-not:** [aviso](aviso.md) do mural

## If you change this

- **Hits:** /membros/calendario, o feed `feed_do_calendario()` ([assinatura](assinatura-calendario.md)), `app/(site)/agenda`, /membros/administracao/horas, `lib/novidades.ts` e `scripts/testar-calendario.mjs`
- **Does not hit:** as [horas lançadas](horas.md) fora de evento

## Surfaces

| Surface | Role |
|---|---|
| quem tem cargo | escreve |
| membros | leem e confirmam presença |
| visitante | lê os eventos públicos |

## See

- Source: [supabase/008_eventos_avisos_sprints.sql](../../../../supabase/008_eventos_avisos_sprints.sql)
