---
type: object
cluster: participacao
universe: ghost
status: verified 2026-12-05 @ eb7ab27
description: tabelas votacoes, votacao_participacao, votos
entity: supabase/035_documentacao_integrada.sql
---

# Votação

Votações abertas e secretas, com quórum do Regimento. **Ghost**: as tabelas, a RPC `votar()` e a apuração em `lib/votacoes.ts` existem, mas nenhuma rota de `app/` as usa.

## Why this shape

A apuração segue o Regimento: quórum de metade mais um, maioria simples ou dois terços. Não implemente telas contra este card sem conferir antes: nada aqui foi exercitado pela interface.

## Shape

- `votacoes` em `supabase/035_documentacao_integrada.sql:216`; `votar()` em `:264`
- apuração pura em `lib/votacoes.ts`; teste em `scripts/testar-votacoes.mjs`

## Connected to

- **looks-like-but-is-not:** [pesquisa](pesquisa.md)

## If you change this

- **Hits:** `lib/votacoes.ts` e `scripts/testar-votacoes.mjs`
- **Does not hit:** nenhuma página (não existe nenhuma)

## Surfaces

| Surface | Role |
|---|---|
| app | nenhum |

## See

- Source: [supabase/035_documentacao_integrada.sql](../../../../supabase/035_documentacao_integrada.sql)
