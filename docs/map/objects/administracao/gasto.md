---
type: object
cluster: administracao
universe: live
status: verified 2026-12-05 @ eb7ab27
description: tabelas pedidos_compra, parametros
entity: supabase/044_organizacao_fase3.sql
---

# Gasto (pedidos_compra)

O **gasto** da interface é a tabela `pedidos_compra`. Até o limite em `parametros` (padrão R$ 50), o gasto nasce Registrado; acima dele, fica Aguardando aprovação.

## Why this shape

Prestação de contas: todo membro lê os gastos. O comprovante é obrigatório (GE022) e fica no bucket privado `comprovantes`.

## Shape

- `pedidos_compra` em `supabase/033_tarefas_horas_caixa_selecao.sql:344`; `parametros` em `supabase/044_organizacao_fase3.sql:325`; `preparar_gasto()` em `:356`

## Connected to

- **joins:** [caixa](caixa.md)
- **looks-like-but-is-not:** um pedido de compra a aprovar (nome antigo)

## If you change this

- **Hits:** /membros/gastos, /membros/compras, /membros/administracao/caixa, `components/compras.tsx`, `lib/novidades.ts` e o alerta de gasto aguardando
- **Does not hit:** [patrimônio](patrimonio.md)

## Surfaces

| Surface | Role |
|---|---|
| membro | registra |
| financeiro (`e_financeiro()`) | aprova acima do limite |

## See

- Source: [supabase/044_organizacao_fase3.sql](../../../../supabase/044_organizacao_fase3.sql)
