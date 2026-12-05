---
type: object
cluster: academia
universe: live
status: verified 2026-12-05 @ eb7ab27
description: tabelas artigos
entity: supabase/042_organizacao_fase1.sql
---

# Artigo (base de conhecimento)

Páginas em Markdown. O artigo com slug `como-funciona` é a página 00 da área de membros, e os artigos sem slug formam a base de conhecimento.

## Why this shape

A página 00 só pode ser editada por quem tem cargo; os guias das competências apontam para cá.

## Shape

- `artigos` em `supabase/042_organizacao_fase1.sql:404`; `tocar_artigo()` em `:441`

## Connected to

- **joins:** [competência](competencia.md) (guia)

## If you change this

- **Hits:** /membros/conhecimento, /membros/como-funciona, `components/artigo-editor.tsx` e `components/base-conhecimento.tsx`
- **Does not hit:** [documento](../administracao/documento.md)

## Surfaces

| Surface | Role |
|---|---|
| quem tem cargo | escreve |
| membro aprovado | lê |

## See

- Source: [supabase/042_organizacao_fase1.sql](../../../../supabase/042_organizacao_fase1.sql)
