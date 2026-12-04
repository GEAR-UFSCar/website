import type { Metadata } from "next"

import { DuasEtapas } from "@/components/duas-etapas"
import { Aviso } from "@/components/aviso"
import { PageHeader } from "@/components/membros/page-header"
import { temCargo } from "@/lib/administracao"
import { exigirMembroAprovado } from "@/lib/supabase/sessao"
import { paginaMembros } from "@/lib/ui"

export const metadata: Metadata = {
  title: "Segurança da conta | GEAR",
  robots: { index: false, follow: false },
}

export default async function SegurancaPage() {
  const { perfil } = await exigirMembroAprovado()
  const comCargo = temCargo(perfil?.cargo)

  return (
    <section className={paginaMembros}>
      <PageHeader titulo="Segurança da conta">
        Verificação em duas etapas: além da senha, o login pede um código de 6 dígitos que muda a cada 30 segundos no
        app de autenticação do seu celular.
      </PageHeader>

      {comCargo && (
        <Aviso titulo="QUEM TEM CARGO" tom="neutro" className="mt-8 max-w-3xl">
          Sua conta aprova membros, horas, gastos e cargos. É a conta que mais vale a pena proteger: ative.
        </Aviso>
      )}

      <div className="mt-10 max-w-3xl">
        <DuasEtapas />
      </div>

      <p className="mt-8 max-w-[70ch] font-sans text-sm font-light text-muted-foreground">
        Perdeu o celular? Peça à Presidência para remover a verificação da sua conta pelo painel do Supabase
        (Authentication › Users). Ao ativar, as sessões abertas em outros aparelhos são encerradas.
      </p>
    </section>
  )
}
