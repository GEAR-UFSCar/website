---
type: object
cluster: administracao
universe: live
status: verified 2026-12-05 @ eb7ab27
description: tabelas patrimonio, emprestimos
entity: supabase/003_administracao.sql
---

# Patrimônio e empréstimo

O inventário de itens da entidade (com código, estado e devolução prevista), mais o histórico de empréstimos.

## Why this shape

O empréstimo é histórico: retirar e devolver passam por funções (`retirar_item`, `devolver_item`, 043), e o item atrasado aparece em `alertas`.

## Shape

- `patrimonio` em `supabase/003_administracao.sql:7`; `codigo` e `estado` em `supabase/029_inventario.sql:80` e `:87`
- `emprestimos` em `supabase/033_tarefas_horas_caixa_selecao.sql:105`; `retirar_item()` em `supabase/043_organizacao_fase2.sql:317`
- regra em `lib/inventario.ts`; SQL gerado por `scripts/gerar-sql-inventario.mjs`

## Connected to

- **joins:** [perfil](../pessoas-e-acesso/perfil.md) (quem está com o item)
- **looks-like-but-is-not:** [gasto](gasto.md)

## If you change this

- **Hits:** /membros/inventario, /membros/administracao/patrimonio, o dashboard, o diretório, a RPC `valor_patrimonio_atual` e `scripts/testar-inventario.mjs`
- **Does not hit:** o caixa

## Surfaces

| Surface | Role |
|---|---|
| quem tem cargo | cadastra |
| membro | retira e devolve |

## See

- Source: [supabase/003_administracao.sql](../../../../supabase/003_administracao.sql)
