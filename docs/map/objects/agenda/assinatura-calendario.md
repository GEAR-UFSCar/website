---
type: object
cluster: agenda
universe: live
status: verified 2026-12-05 @ eb7ab27
description: tabelas calendario_assinaturas
entity: supabase/027_calendario_completo.sql
---

# Assinatura de calendário

O token secreto que deixa Google Agenda, Apple Calendário e Outlook puxarem o feed .ics sem cookie.

## Why this shape

Um app de agenda não manda sessão. Por isso a rota fala com o banco como `anon` e passa só por duas funções SECURITY DEFINER, que conferem o token e se o dono continua aprovado.

## Shape

- `calendario_assinaturas` em `supabase/027_calendario_completo.sql:102`; `feed_do_calendario()` em `:139`; `calendario_token_valido()` em `:183`
- rota sem sessão em `app/api/calendario/[token]/route.ts`

## Connected to

- **owned-by:** [perfil](../pessoas-e-acesso/perfil.md)
- **joins:** [evento](evento.md)

## If you change this

- **Hits:** a rota `/api/calendario/[token]`, `components/calendario-assinatura.tsx` e **apps de agenda externos que guardam a URL** (consumidor de fora: trocar a rota quebra todas as assinaturas existentes)
- **Does not hit:** `/membros/calendario/ics`, que é o download com sessão

## Surfaces

| Surface | Role |
|---|---|
| membro | cria e revoga o próprio token |
| app de agenda externo | lê o feed |

## See

- Source: [supabase/027_calendario_completo.sql](../../../../supabase/027_calendario_completo.sql)
