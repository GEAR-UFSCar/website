---
type: object
cluster: academia
universe: live
status: verified 2026-12-05 @ eb7ab27
description: tabelas modulos
entity: supabase/043_organizacao_fase2.sql
---

# Competência (modulos)

A **competência** da interface é a tabela `modulos` (nome anterior à 043). Cada uma tem código único, área, pontos, critério de aceite e um requisito recomendado.

## Why this shape

A 043 tirou a trava de ordem (005/007), e ela não volta: o membro escolhe. `requisito_id` (047) só recomenda. O critério de aceite é obrigatório (GE016) porque é com ele que o revisor julga a [comprovação](comprovacao.md).

## Shape

- `modulos` em `supabase/002_academia.sql:8`; `codigo` em `supabase/043_organizacao_fase2.sql:26`; `preparar_competencia()` em `:39`
- `requisito_id` em `supabase/047_licoes.sql:73`; regra em `lib/academia.ts`, `lib/formacao.ts`

## Connected to

- **owns:** [lições](licao.md) e [comprovações](comprovacao.md)
- **looks-like-but-is-not:** [artigo](artigo.md): o guia da competência mora na base de conhecimento

## If you change this

- **Hits:** /membros/aprendizagem, a administração, o diretório, o calendário, o dashboard, `components/modulo-form.tsx` e `scripts/testar-academia.mjs`
- **Does not hit:** [tarefa](../trabalho/tarefa.md)

## Surfaces

| Surface | Role |
|---|---|
| quem tem cargo | escreve |
| membro aprovado | lê |

## See

- Source: [supabase/043_organizacao_fase2.sql](../../../../supabase/043_organizacao_fase2.sql)
