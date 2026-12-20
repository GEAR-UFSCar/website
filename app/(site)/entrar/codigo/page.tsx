import type { Metadata } from "next"
import { redirect } from "next/navigation"

import { CodigoDuasEtapas } from "@/components/codigo-duas-etapas"
import { getUsuario } from "@/lib/supabase/sessao"

export const metadata: Metadata = {
  title: "Código de acesso | GEAR",
  robots: { index: false, follow: false },
}

/** Só caminho dentro da área de membros: `proximo` vem da URL. */
const destino = (bruto: string | undefined) =>
  bruto && /^\/membros(\/[A-Za-z0-9/_-]*)?$/.test(bruto) ? bruto : "/membros"

export default async function CodigoPage({ searchParams }: { searchParams: Promise<{ proximo?: string }> }) {
  const { proximo } = await searchParams
  const user = await getUsuario()
  if (!user) redirect("/entrar")

  return (
    <section className="relative mx-auto max-w-md px-8 md:px-12 pt-40 pb-24 md:pt-48 md:pb-32">
      <p className="font-mono text-xs tracking-[0.3em] text-muted-foreground mb-4">ACESSO · SEGUNDA ETAPA</p>
      <h1 className="font-sans text-4xl md:text-6xl font-light tracking-tight text-balance">
        Código
        <br />
        <span className="italic">de 6 dígitos</span>
      </h1>
      <p className="mt-6 font-sans text-base font-light leading-relaxed text-muted-foreground">
        Sua conta tem verificação em duas etapas. Abra o app de autenticação no celular e digite o código do GEAR.
      </p>
      <CodigoDuasEtapas proximo={destino(proximo)} />
    </section>
  )
}
