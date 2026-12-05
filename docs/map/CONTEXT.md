# Como andar no mapa

Abra o catálogo, depois um índice e por último um card. Não leia `objects/` inteiro: o índice de cada grupo existe para evitar isso.

## Universos

| Universo | Significa | Neste repo |
|---|---|---|
| **live** | em vigor; implemente e cite contra isto | quase todos os cards |
| **leftover** | ainda presente, não é mais o caminho principal | a trava de ordem da Academia (005/007, removida na 043); a trilha Extensão (042, desfeita na 045, que não deve voltar sem pedido); `sprint_tarefas.feita` (gerada a partir de `estado`); `docs/superpowers/` (plano de 21/10, superado pelas fases 042–047) |
| **ghost** | existe mas nada usa; não implemente contra isto | [votação](objects/participacao/votacao.md) |

## Onde a verdade mora

- **Banco:** `supabase/NNN_*.sql`, aplicados à mão e na ordem (ver [migração](processes/migracao-em-producao.md)). O estado atual de uma tabela é a soma das migrações; o card cita onde nasce cada parte.
- **Regra pura (testada em Node):** `lib/*.ts`, com testes em `scripts/testar-*.mjs`.
- **Telas:** `app/(site)/` (público) e `app/membros/` (área de membros); componentes em `components/`.

## Fora do repositório

Coisas que apontam para dentro do repo e que nenhum arquivo daqui menciona. Mudar o que elas usam quebra sem aviso.

- **Supabase "Site" (produção):** o banco só muda quando alguém roda a migração.
- **Vercel:** dois projetos publicam a partir da `main` (`website` e `gearufscar`; o que está no ar é o `gearufscar`; ver `DEPLOY.md` §3).
- **Apps de agenda externos:** guardam a URL `/api/calendario/[token]` ([assinatura](objects/agenda/assinatura-calendario.md)).
- **Links externos para `/documentos/[codigo]`** ([documento](objects/administracao/documento.md)).
- **Dependabot:** abre PRs sozinho; o CI (`.github/workflows/`) é o que os barra.
