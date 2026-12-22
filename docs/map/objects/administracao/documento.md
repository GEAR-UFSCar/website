---
type: object
cluster: administracao
universe: live
status: verified 2026-12-05 @ eb7ab27
description: tabelas documentos
entity: supabase/006_documentos.sql
---

# Documento

PDF institucional num bucket privado, com catálogo (`codigo`). Os documentos públicos e vigentes aparecem em `/documentos`.

## Why this shape

A página pública é estática com revalidação, e um link assinado impresso nela expiraria antes dela. Por isso `/documentos/[codigo]` gera o link a cada clique. Quem decide se um documento é público é só a view `documentos_publicos`.

## Shape

- `documentos` em `supabase/006_documentos.sql:11`; `codigo` em `supabase/025_catalogo_de_documentos.sql:33`; view `documentos_publicos` em `:112`
- catálogo inicial: `supabase/026_catalogo_inicial.sql` e `supabase/seed/documentos.json`, gerados por `scripts/gerar-sql-catalogo.mjs`
- `lib/documentos.ts`, `lib/documentos-catalogo.ts`; rota em `app/(site)/documentos/[codigo]/route.ts`

## Connected to

- **looks-like-but-is-not:** [artigo](../academia/artigo.md) e [registro](../trabalho/registro.md)

## If you change this

- **Hits:** /membros/documentacao, `app/(site)/documentos`, `components/documento-*.tsx`, `scripts/testar-documentos.mjs` e **links externos para `/documentos/[codigo]`** (mudar o `codigo` quebra esses links)
- **Does not hit:** [ata](ata.md)

## Surfaces

| Surface | Role |
|---|---|
| quem tem cargo | escreve |
| membro aprovado | lê |
| visitante | lê os públicos e vigentes |

## See

- Source: [supabase/006_documentos.sql](../../../../supabase/006_documentos.sql)
