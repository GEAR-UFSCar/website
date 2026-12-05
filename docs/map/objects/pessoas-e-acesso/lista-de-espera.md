---
type: object
cluster: pessoas-e-acesso
universe: live
status: verified 2026-12-05 @ eb7ab27
description: tabelas lista_de_espera
entity: supabase/037_lista_de_espera.sql
---

# Lista de espera

E-mails de quem quer ser avisado do próximo processo seletivo.

## Why this shape

É o único ponto em que o visitante anônimo escreve no banco, e só pela RPC `entrar_na_lista_de_espera`. O CHECK barra `?`, `&` e `=` porque a lista vira um `mailto:` na tela de Seleção, e esses caracteres permitiriam injetar texto no e-mail.

## Shape

- `lista_de_espera` em `supabase/037_lista_de_espera.sql:22`; RPC em `:38` (grant para anon em `:50`)

## Connected to

- **joins:** [candidatura e seleção](candidatura-e-selecao.md)

## If you change this

- **Hits:** `app/(site)/ingressar/page.tsx` (chama a RPC), `components/lista-de-espera.tsx` e a política de privacidade (`app/(site)/privacidade`), que diz para que serve o dado
- **Does not hit:** `perfis`, porque quem está na lista não tem conta

## Surfaces

| Surface | Role |
|---|---|
| visitante anônimo | escreve via RPC |
| quem tem cargo | lê em /membros/administracao/selecao |

## See

- Source: [supabase/037_lista_de_espera.sql](../../../../supabase/037_lista_de_espera.sql)
