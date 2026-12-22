---
type: object
cluster: trabalho
universe: live
status: verified 2026-12-05 @ eb7ab27
description: tabelas registros
entity: supabase/035_documentacao_integrada.sql
---

# Registro (fichas e formulários)

As fichas, termos, relatórios e checklists do pacote de documentos de 27/10/2026, numerados por ano e aprovados por outra pessoa. Inclui a versão anônima para o canal de denúncia.

## Why this shape

Esses processos viviam em Word, planilha e formulário de terceiros. A aprovação por outra pessoa e o envio anônimo (doc. 24) estão no banco para valerem fora da tela.

## Shape

- `registros` em `supabase/035_documentacao_integrada.sql:90`; regra em `lib/registros.ts`, `lib/formularios.ts`

## Connected to

- **joins:** [perfil](../pessoas-e-acesso/perfil.md) (autor e aprovador)
- **looks-like-but-is-not:** [documento](../administracao/documento.md), que é um PDF institucional

## If you change this

- **Hits:** /membros/formularios, `components/formulario-registro.tsx`, `components/registro-decisao.tsx` e `scripts/testar-formularios.mjs`
- **Does not hit:** o bucket de documentos

## Surfaces

| Surface | Role |
|---|---|
| membro | envia |
| outra pessoa com cargo | aprova |

## See

- Source: [supabase/035_documentacao_integrada.sql](../../../../supabase/035_documentacao_integrada.sql)
