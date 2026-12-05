---
type: process
status: verified 2026-12-05 @ eb7ab27
description: do cadastro até ver /membros
consumes: [../objects/pessoas-e-acesso/perfil.md, ../objects/pessoas-e-acesso/termos-aceitos.md]
produces: [../objects/pessoas-e-acesso/perfil.md]
---

# Acesso à área de membros

Como uma conta nova passa a enxergar dados.

## Input → Movement → Output

A pessoa se cadastra com e-mail institucional. O banco cria o perfil com `aprovado = false` e grava o aceite dos termos. A diretoria aprova, e a partir daí as políticas RLS liberam a leitura.

## Why this shape

A trava mora em três camadas porque cada uma sozinha já falhou. O e-mail era conferido só no navegador, e um POST direto criava conta com Gmail (SEC-01, 014). O redirect da página virava 200 em streaming, e por isso o proxy devolve 307 antes. A barreira real é a RLS: o resto é conforto.

## Steps

1. Cadastro em `components/entrar.tsx`: nome, curso e aceite viajam no `raw_user_meta_data`.
2. Triggers no banco: `exigir_email_institucional()` (`supabase/028_revisao_de_seguranca.sql:58`), `handle_new_user()` cria o perfil, e `registrar_termos_aceitos()` grava o aceite.
3. Cada request passa por `proxy.ts`, que chama `lib/supabase/sessao-proxy.ts`: renova a sessão e manda quem não tem sessão de `/membros` para `/entrar` (`lib/supabase/sessao-proxy.ts:100`).
4. A página chama `exigirUsuario()` (`lib/supabase/sessao.ts:38`). O layout só mostra o conteúdo com perfil preenchido e `aprovado` (`app/membros/layout.tsx:49`); fora isso, mostra a moldura de espera.
5. A diretoria aprova em lote (`components/aprovacao-pendentes.tsx:66`). Daí em diante, `e_membro()` (`supabase/014_aprovacao_de_membros.sql:40`) passa a valer `true` nas políticas.

## If you change this

- **Hits:** todas as rotas de `/membros`, `DEPLOY.md` §4 (que espera 307), `scripts/testar-seguranca.mjs` e `scripts/testar-rls.mjs`
- **Does not hit:** o feed `/api/calendario/[token]`, que não tem sessão e tem a própria checagem ([assinatura](../objects/agenda/assinatura-calendario.md))

## See

- Objects: [perfil](../objects/pessoas-e-acesso/perfil.md), [termos aceitos](../objects/pessoas-e-acesso/termos-aceitos.md)
- Source: [lib/supabase/sessao-proxy.ts](../../../lib/supabase/sessao-proxy.ts)
