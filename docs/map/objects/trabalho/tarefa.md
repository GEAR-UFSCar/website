---
type: object
cluster: trabalho
universe: live
status: verified 2026-12-05 @ eb7ab27
description: tabelas sprint_tarefas
entity: supabase/042_organizacao_fase1.sql
---

# Tarefa

A **tarefa** da interface é a tabela `sprint_tarefas`. Ela tem um responsável único, estados controlados por função, tipo principal/reserva e bloqueio.

## Why this shape

"Ninguém espera outra pessoa para começar; a revisão acontece no fim." O estado (Aberta → Em andamento → Em revisão → Ajustes/Concluída) só muda pelas funções, o que vale também fora da tela. Ninguém revisa o próprio trabalho. A coluna `feita` continua existindo, gerada a partir do estado, para quem só lê.

## Shape

- `sprint_tarefas` em `supabase/033_tarefas_horas_caixa_selecao.sql:45`; `estado` em `supabase/042_organizacao_fase1.sql:176`
- `enviar_tarefa_para_revisao()` (versão atual) em `supabase/044_organizacao_fase3.sql:292`; `revisar_tarefa()` em `supabase/043_organizacao_fase2.sql:247`
- `assumir_tarefa()` em `supabase/044_organizacao_fase3.sql:119`; `tipo` em `:56`; `ciclo_id` em `:63`
- códigos de erro GE010–GE015 e GE018–GE020 traduzidos em `lib/erros.ts`; regra pura em `lib/tarefas.ts`

## Connected to

- **owned-by:** [projeto](projeto.md) (opcional) e [ciclo](ciclo.md)
- **joins:** [perfil](../pessoas-e-acesso/perfil.md) (responsável e revisor)
- **looks-like-but-is-not:** [comprovação](../academia/comprovacao.md): a mesma fila de revisão, mas ela vale ponto na Academia

## If you change this

- **Hits:** a view `fila_revisao` (`supabase/043_organizacao_fase2.sql:293`), a view `alertas` (`supabase/046_avisos_de_partida.sql:20`), /membros/tarefas, /membros/revisao, /membros/pautas, /membros/desempenho, `lib/novidades.ts` e `scripts/testar-tarefas.mjs`
- **Does not hit:** a coluna `feita`: não escreva nela, porque é gerada

## Surfaces

| Surface | Role |
|---|---|
| responsável | assume, envia para revisão, marca bloqueio |
| revisor (`e_revisor()`) | revisa |
| membro aprovado | lê |

## See

- Source: [supabase/042_organizacao_fase1.sql](../../../../supabase/042_organizacao_fase1.sql)
