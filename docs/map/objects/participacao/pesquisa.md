---
type: object
cluster: participacao
universe: live
status: verified 2026-12-05 @ eb7ab27
description: tabelas pesquisas, pesquisa_participacao, pesquisa_respostas
entity: supabase/035_documentacao_integrada.sql
---

# Pesquisa anônima

Uma pesquisa anônima. Quem respondeu (`pesquisa_participacao`) fica separado do que foi respondido (`pesquisa_respostas`), e o resultado só aparece com 5 ou mais respostas.

## Why this shape

O anonimato está no banco: o app nunca lê `pesquisa_respostas` direto, só pelas RPCs `responder_pesquisa`, `contagem_pesquisa` e `respostas_pesquisa`.

## Shape

- `pesquisas` em `supabase/035_documentacao_integrada.sql:314`; `responder_pesquisa()` em `:350`; regra em `lib/pesquisas.ts`

## Connected to

- **looks-like-but-is-not:** [votação](votacao.md)

## If you change this

- **Hits:** /membros/pesquisas, o dashboard e `components/pesquisa.tsx`
- **Does not hit:** votações

## Surfaces

| Surface | Role |
|---|---|
| quem tem cargo | cria |
| membro | responde uma vez via RPC |

## See

- Source: [supabase/035_documentacao_integrada.sql](../../../../supabase/035_documentacao_integrada.sql)
