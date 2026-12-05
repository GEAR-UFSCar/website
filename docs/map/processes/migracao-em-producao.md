---
type: process
status: verified 2026-12-05 @ eb7ab27
description: um arquivo supabase/NNN vira banco de produção
consumes: []
produces: []
---

# Migração em produção

Como uma mudança de banco chega à produção. Não há Supabase CLI em produção: tudo é feito à mão.

## Input → Movement → Output

Um arquivo `supabase/NNN_*.sql` novo, com teste, é rodado inteiro no SQL Editor e conferido. Só depois entra o deploy do código que depende dele.

## Why this shape

Um arquivo commitado não é uma migração aplicada, e o site não mostra a diferença: quem descobre é o membro que recebe um erro. Por isso a conferência fica no rodapé de cada arquivo. Uma migração que renomeia coluna em uso precisa sair na mesma janela do deploy.

## Steps

1. Escreva o arquivo e o teste dele em `scripts/testar-banco.mjs`, e rode `npm run test:banco` no Supabase local (`npm run dev:banco`, ver `scripts/dev-banco.mjs`).
2. Rode o arquivo inteiro no SQL Editor de produção, fora do horário de uso (`DEPLOY.md` §2).
3. Rode a conferência do rodapé e depois `npm run test:rls`. **Atenção:** `.env.local` aponta para a produção.
4. Só então faça o merge do código dependente (ver [deploy](deploy.md)).

## If you change this

- **Hits:** `supabase/README.md` (tabela de ordem e dependências), `DEPLOY.md` §2 e o passo "Banco" do CI (`.github/workflows/`)
- **Does not hit:** o gatilho `rls_auto_enable`, que só existe em produção e não está nas migrações

## See

- Source: [supabase/README.md](../../../supabase/README.md), [DEPLOY.md](../../../DEPLOY.md)
