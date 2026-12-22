---
type: object
cluster: administracao
universe: live
status: verified 2026-12-05 @ eb7ab27
description: tabelas atas
entity: supabase/003_administracao.sql
---

# Ata

Ata de reunião.

## Why this shape

Ler e escrever exige cargo, e a aprovação é obrigatória desde a 016 (SEC-10), via `tem_cargo()`.

## Shape

- `atas` em `supabase/003_administracao.sql:26`; apagar em `supabase/030_apagar_atas_e_documentos.sql`

## Connected to

- **looks-like-but-is-not:** [registro](../trabalho/registro.md)

## If you change this

- **Hits:** /membros/atas e `components/ata-form.tsx`
- **Does not hit:** [documento](documento.md)

## Surfaces

| Surface | Role |
|---|---|
| quem tem cargo | lê e escreve |

## See

- Source: [supabase/003_administracao.sql](../../../../supabase/003_administracao.sql)
