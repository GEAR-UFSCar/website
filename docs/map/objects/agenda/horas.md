---
type: object
cluster: agenda
universe: live
status: verified 2026-12-05 @ eb7ab27
description: tabelas eventos_chamada, horas_lancadas
entity: supabase/033_tarefas_horas_caixa_selecao.sql
---

# Horas de extensão

Horas certificáveis: a chamada de quem compareceu a um evento (`eventos_chamada`) mais horas avulsas, como viagens e oficinas (`horas_lancadas`).

## Why this shape

As horas da chamada vêm preenchidas com a duração do evento e quem registra ajusta. Desde a 034, elas sobrevivem ao evento apagado, porque o certificado não pode sumir junto.

## Shape

- `eventos_chamada` em `supabase/033_tarefas_horas_caixa_selecao.sql:185`; `horas_lancadas` em `:198`; regra em `lib/horas.ts`

## Connected to

- **owned-by:** [perfil](../pessoas-e-acesso/perfil.md)
- **joins:** [evento](evento.md)

## If you change this

- **Hits:** /membros/horas, /membros/horas/certificado/[id], /membros/administracao/horas e atividade, o diretório e `scripts/testar-horas.mjs`
- **Does not hit:** `eventos_presencas`: confirmar presença não gera hora

## Surfaces

| Surface | Role |
|---|---|
| quem tem cargo | faz a chamada e lança horas |
| membro | lê as próprias e emite o certificado |

## See

- Source: [supabase/033_tarefas_horas_caixa_selecao.sql](../../../../supabase/033_tarefas_horas_caixa_selecao.sql)
