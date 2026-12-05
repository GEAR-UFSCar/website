---
type: object
cluster: academia
universe: live
status: verified 2026-12-05 @ eb7ab27
description: tabelas licoes, licoes_feitas
entity: supabase/047_licoes.sql
---

# Lição

Os passos de uma competência, em ordem: texto (markdown), vídeo ou quiz. `licoes_feitas` registra quem concluiu cada uma.

## Why this shape

O conteúdo mora dentro do site, em passos curtos e com progresso visível. O quiz é treino e não dá ponto, então deixar o gabarito visível não é brecha.

## Shape

- `licoes` em `supabase/047_licoes.sql:24`; `licoes_feitas` em `:49`

## Connected to

- **owned-by:** [competência](competencia.md)
- **looks-like-but-is-not:** [comprovação](comprovacao.md)

## If you change this

- **Hits:** /membros/aprendizagem/[id], `components/licao-form.tsx`, `components/licao-interativa.tsx` e a sequência de dias no dashboard
- **Does not hit:** pontos e a meta do ciclo

## Surfaces

| Surface | Role |
|---|---|
| quem tem cargo | escreve lições |
| membro | grava e apaga a própria lição feita |

## See

- Source: [supabase/047_licoes.sql](../../../../supabase/047_licoes.sql)
