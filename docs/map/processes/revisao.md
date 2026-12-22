---
type: process
status: verified 2026-12-05 @ eb7ab27
description: fila única de tarefas e comprovações
consumes: [../objects/trabalho/tarefa.md, ../objects/academia/comprovacao.md]
produces: [../objects/trabalho/tarefa.md, ../objects/academia/comprovacao.md]
---

# Revisão

Uma tarefa ou comprovação enviada chega a "Concluída" ou "Aprovada" pelas mãos de outra pessoa.

## Input → Movement → Output

O responsável envia o item com evidência. Um revisor pega o item da fila e decide entre aprovar e pedir ajustes (pedir ajustes exige comentário). O item muda de estado, e só a comprovação aprovada vale ponto.

## Why this shape

Ninguém revisa o próprio trabalho, e o estado só muda por função, o que vale também fora da tela. Depois de 48 h na fila, qualquer outro revisor pode pegar o item, para ele não ficar preso com quem o pegou e sumiu. Se ninguém tiver formação Principal ou Avançada, nada conclui: o alerta `sem_revisor` (046) avisa a diretoria.

## Steps

1. Envio: `enviar_tarefa_para_revisao()` (`supabase/044_organizacao_fase3.sql:292`) ou `enviar_comprovacao()` (`supabase/043_organizacao_fase2.sql:100`).
2. Fila: view `fila_revisao` (`supabase/043_organizacao_fase2.sql:293`), lida em `/membros/revisao`. Os revisores são definidos por `e_revisor()` (`supabase/042_organizacao_fase1.sql:123`).
3. Pegar: `pegar_tarefa_para_revisar()` (`supabase/043_organizacao_fase2.sql:215`) ou `pegar_comprovacao()` (`:139`), com o erro GE017 antes de 48 h.
4. Decidir: `revisar_tarefa()` (`supabase/043_organizacao_fase2.sql:247`) ou `revisar_comprovacao()` (`:168`). Os códigos GE011–GE015 são traduzidos em `lib/erros.ts`.

## If you change this

- **Hits:** `lib/revisao.ts`, `components/fila-revisao.tsx`, a view `alertas`, `scripts/testar-revisao.mjs` e `scripts/testar-tarefas.mjs`
- **Does not hit:** [lições](../objects/academia/licao.md), que não passam por revisão

## See

- Objects: [tarefa](../objects/trabalho/tarefa.md), [comprovação](../objects/academia/comprovacao.md)
- Source: [supabase/043_organizacao_fase2.sql](../../../supabase/043_organizacao_fase2.sql)
