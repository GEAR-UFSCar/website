---
type: object
cluster: pessoas-e-acesso
universe: live
status: verified 2026-12-05 @ eb7ab27
description: tabelas perfis
entity: supabase/001_perfis.sql
---

# Perfil

A linha 1:1 com `auth.users` que diz quem a pessoa é e **o que ela pode**: `aprovado`, `cargo`, `frente`, `nivel_formacao`, `ativo`, `categoria`.

## Why this shape

Ter conta não dá acesso a nada (014). O acesso vem de quatro níveis empilhados (autenticado < aprovado < com cargo < diretoria), lidos por `e_membro()`, `tem_cargo()` e `e_diretoria()`. Quase toda política RLS do banco chama uma dessas três funções. Por isso perfil é o substantivo de que todos os outros dependem.

## Shape

- `perfis` criada em `supabase/001_perfis.sql:7`; `trilha` virou `frente` em `supabase/013_frentes_e_diretores.sql:17`
- `aprovado` em `supabase/014_aprovacao_de_membros.sql:25`; `categoria` (direito a voto) em `supabase/035_documentacao_integrada.sql:21`
- `nivel_formacao` e `ativo` em `supabase/042_organizacao_fase1.sql:89` e `:93`; `e_revisor()` em `:123`
- frente derivada do cargo: `trilha_do_cargo()` em `supabase/045_tres_trilhas.sql:15`
- linha criada por trigger `handle_new_user()` (001, endurecida em `supabase/028_revisao_de_seguranca.sql:99`)
- tipo TS: `Perfil` em `lib/supabase/sessao.ts:8`

## Connected to

- **owns:** cargo, frente, nível de formação
- **owned-by:** `auth.users` (cascade)
- **joins:** todas as tabelas com `usuario_id`/`responsavel_id`; [termos aceitos](termos-aceitos.md)
- **looks-like-but-is-not:** [candidatura](candidatura-e-selecao.md): a motivação do candidato fica fora de `perfis` de propósito, porque todo membro aprovado lê `perfis` (009)

## If you change this

- **Hits:** as funções `e_membro`/`tem_cargo`/`e_diretoria`/`e_revisor`/`e_financeiro`, logo quase toda RLS; `getPerfil` em `lib/supabase/sessao.ts` e todas as páginas de `/membros`; o CHECK de cargos e frentes (alinhar com a 045); `scripts/testar-rls.mjs`
- **Does not hit:** as páginas públicas de `app/(site)/`, que não leem `perfis`

## Surfaces

| Surface | Role |
|---|---|
| área de membros (layout e quase toda página) | lê |
| /membros/completar-perfil | escreve a própria |
| /membros/administracao/cargos | diretoria escreve cargo/aprovado |

## See

- Source: [supabase/001_perfis.sql](../../../../supabase/001_perfis.sql)
