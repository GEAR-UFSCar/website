---
type: object
cluster: pessoas-e-acesso
universe: live
status: verified 2026-12-05 @ eb7ab27
description: tabelas termos_aceitos
entity: supabase/012_termos_aceitos.sql
---

# Termos aceitos

Registro de quando e com qual versão do Regimento a pessoa aceitou os termos no cadastro.

## Why this shape

Com confirmação de e-mail ligada, o navegador não tem sessão no signUp e não consegue gravar. Por isso o aceite viaja em `raw_user_meta_data` e é gravado por trigger no instante em que a conta nasce. Nenhum código de app escreve nem lê essa tabela.

## Shape

- `termos_aceitos` em `supabase/012_termos_aceitos.sql:17`; trigger `registrar_termos_aceitos()` em `:35`
- versão do documento: constante em `lib/site.ts:25`, enviada por `components/entrar.tsx:123`

## Connected to

- **owned-by:** [perfil](perfil.md) / `auth.users`
- **looks-like-but-is-not:** [registro](../trabalho/registro.md) do tipo termo (035), que são fichas numeradas e outro fluxo

## If you change this

- **Hits:** o formulário de cadastro (`components/entrar.tsx`), `lib/site.ts`, `scripts/testar-banco.mjs` e `scripts/testar-rls.mjs`
- **Does not hit:** o login (só o cadastro grava o aceite)

## Surfaces

| Surface | Role |
|---|---|
| trigger do banco | escreve |
| app | nenhum |

## See

- Source: [supabase/012_termos_aceitos.sql](../../../../supabase/012_termos_aceitos.sql)
