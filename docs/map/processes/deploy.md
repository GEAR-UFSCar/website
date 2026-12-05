---
type: process
status: verified 2026-12-05 @ eb7ab27
description: PR → CI → merge → Vercel
consumes: []
produces: []
---

# Deploy

Como o código chega ao ar.

## Input → Movement → Output

Uma PR abre. O CI roda segurança, lint, regras puras, banco, tipos e build. O merge em `main` faz a Vercel publicar.

## Why this shape

A Vercel só constrói: não roda lint nem `tsc`. O CI existe porque o Dependabot abre PRs sozinho. O build roda sem as chaves do Supabase de propósito, porque o site tem de construir assim (as seções que dependem do banco se escondem).

## Steps

1. A PR dispara `.github/workflows/`: `test:seguranca`, `lint`, regras puras, `test:banco`, tipos e `build`.
2. Com o CI verde, faça o merge em `main` (`DEPLOY.md` §3).
3. A Vercel publica. O site no ar é o projeto `gearufscar`.
4. Confira no ar seguindo `DEPLOY.md` §4: cabeçalhos, CSP, 307 em `/membros` e 308 nas rotas antigas.

## If you change this

- **Hits:** `next.config.mjs` (cabeçalhos), `lib/csp.mjs` e `instrumentation.ts`
- **Does not hit:** o banco: deploy não migra, quem migra é a [migração](migracao-em-producao.md)

## See

- Source: [DEPLOY.md](../../../DEPLOY.md)
