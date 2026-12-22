---
type: object
cluster: pessoas-e-acesso
universe: live
status: verified 2026-12-05 @ eb7ab27
description: tabelas candidaturas, selecao, ciclos_selecao
entity: supabase/033_tarefas_horas_caixa_selecao.sql
---

# Candidatura e seleção

O processo seletivo: a motivação do candidato (`candidaturas`), a etapa e as notas da banca (`selecao`) e as janelas de inscrição (`ciclos_selecao`).

## Why this shape

Candidato é uma conta com `aprovado = false` (014). A tabela de seleção guarda o que o candidato não pode ler, como as notas da banca. Aprovar continua sendo o botão da 014. `ciclos_selecao` alimenta o CTA da home (`lib/ciclo.ts`), que abre e fecha conforme o ciclo.

## Shape

- `candidaturas` em `supabase/033_tarefas_horas_caixa_selecao.sql:297`; `selecao` em `:273`
- `ciclos_selecao` em `supabase/038_agenda_publica_e_ciclos.sql:35`
- regra pura do ciclo em `lib/ciclo.ts`; busca no banco em `lib/ciclo-servidor.ts`

## Connected to

- **owned-by:** [perfil](perfil.md)
- **joins:** [lista de espera](lista-de-espera.md), usada quando não há ciclo aberto
- **looks-like-but-is-not:** [ciclo](../trabalho/ciclo.md): o de 2 semanas da Academia (044), sem relação com este

## If you change this

- **Hits:** /membros/administracao/selecao, /membros/completar-perfil, o CTA do hero e `/ingressar` (via `lib/ciclo*.ts`)
- **Does not hit:** `ciclos` (044) e a meta de pontos

## Surfaces

| Surface | Role |
|---|---|
| candidato | escreve e lê a própria candidatura |
| quem tem cargo | lê todas, escreve a seleção |
| site público | lê o ciclo atual |

## See

- Source: [supabase/033_tarefas_horas_caixa_selecao.sql](../../../../supabase/033_tarefas_horas_caixa_selecao.sql)
