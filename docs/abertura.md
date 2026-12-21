# Abrir o GEAR para novos membros

Checklist do que falta, conferido contra a produção em 20/12/2026.
Situação: 13 perfis (todos aprovados), 1 pessoa na lista de espera,
nenhum ciclo de seleção, nenhum ciclo de trabalho, nenhuma lição,
55 documentos (nenhum público, nenhum com PDF).

## 1. Bloqueios técnicos (antes de tudo)

- [ ] **Migrações 051 e 052 na produção.** A main no ar já usa o código da
      051 (currículo da Academia), mas o banco parou na 050. Rodar no SQL Editor,
      nesta ordem: `supabase/051_academia_curriculo.sql` (289 KB, traz as 136
      lições) e `supabase/052_hoje_em_sao_paulo.sql`. Depois `npm run test:rls`.
- [ ] **Merge da branch `mapa-do-sistema`** (revisão de 19/12: fotos, textos,
      mapa do sistema). Lint, build e testes passam.
- [ ] **SMTP próprio no Supabase Auth** (Authentication → SMTP). O padrão manda
      poucos e-mails por hora: numa leva de inscrições, a confirmação de conta
      não chega. Opções: Resend (grátis até 3 mil/mês) ou o Gmail do GEAR com
      senha de app.
- [ ] **`NEXT_PUBLIC_SITE_URL`** com o domínio final na Vercel, e desconectar do
      Git o projeto Vercel que não serve o site (`website`). Ver DEPLOY.md §1 e §3.

## 2. Preparar a casa (diretoria, pela área de membros)

- [ ] **Regimento** vigente, público e com PDF em Documentos (`/documentos/RI`
      só abre com os três).
- [ ] Escolher quais documentos do catálogo ficam públicos e anexar os PDFs.
- [ ] **Ciclo 1 de trabalho** em Ciclos, com metas.
- [ ] Conferir a trilha "Fundamentos" da Academia depois da 051.
- [ ] Cada diretor revisa a página da sua trilha (Competição, Pesquisa, Projetos)
      e os projetos em `/projetos`; `/parceiros` ainda tem quantidades a definir.

## 3. Abrir a seleção

- [ ] Criar o **ciclo de seleção** em Seleção, com datas de inscrição. Sem ele,
      `/ingressar` mostra "fechado" e oferece a lista de espera.
- [ ] Avisar quem está na lista de espera quando abrir.
- [ ] Divulgar (Instagram, grupos de curso) com o link de `/ingressar`.

### Textos prontos (trocar as datas)

**Post / stories:**

> O GEAR abriu inscrições. Somos o grupo de robótica da UFSCar Sorocaba:
> competição, pesquisa e projetos. Não precisa saber nada de robótica, a
> Academia ensina do zero. Não tem taxa nem mensalidade.
> Inscrições até DD/MM em gearufscar.vercel.app/ingressar (com o e-mail da UFSCar).

**E-mail para a lista de espera:**

> Assunto: As inscrições do GEAR abriram
>
> Você pediu para ser avisado: as inscrições estão abertas até DD/MM.
> É só criar a conta com o e-mail da UFSCar em gearufscar.vercel.app/ingressar
> e contar por que quer entrar.

## 4. Ensaio ponta a ponta (uma pessoa, 15 min)

- [ ] Criar conta com e-mail `@estudante.ufscar.br` → o e-mail chega → cai em
      `/membros/aguardando` sem ver nada interno.
- [ ] Diretoria aprova em Administração → a pessoa completa o perfil, aceita os
      termos, escolhe trilha e abre a primeira lição.
- [ ] Console do navegador sem erro de CSP (DEPLOY.md §4).
- [ ] Apagar a conta de teste.

## 5. Durante a seleção

- Aprovar inscritos em Administração (quem não é aprovado não vê nada interno).
- Revisor e ciclo para cada novato: o painel de Alertas avisa quem está sem.
- Acompanhar Desempenho/Métricas ao fim de cada ciclo.

## 6. Depois (não bloqueia a abertura)

- Proteção da `main` no GitHub (exigir PR e CI), push protection e
  Dependabot security updates.
- Trocar a chave anon legada pela publishable e desativar a antiga.
- Proteção contra senha vazada (plano Pro do Supabase).
