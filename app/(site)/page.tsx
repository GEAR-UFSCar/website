import { Hero } from "@/components/hero"
import { About } from "@/components/about"
import { Works } from "@/components/works"
import { UniversidadeAberta } from "@/components/universidade-aberta"
import { TechMarquee } from "@/components/tech-marquee"
import { SectionBlend } from "@/components/section-blend"
import { faseDoCiclo } from "@/lib/ciclo"
import { cicloAtual } from "@/lib/ciclo-servidor"
import { hojeISO } from "@/lib/datas"

// Mesmo intervalo de /ingressar: o hero e a página de ingresso viram juntos.
export const revalidate = 600

export default async function Home() {
  const fase = faseDoCiclo(await cicloAtual(), hojeISO())

  return (
    <>
      <Hero fase={fase} />
      <SectionBlend />
      {/*
       * Works antes de About de propósito. "Como Construímos a GEAR" traz
       * decisão com justificativa; o bloco seguinte traz o estado atual da
       * entidade. Na ordem anterior, a leitura interpretativa vinha antes da
       * evidência que a sustenta.
       */}
      <Works />
      <About />
      <UniversidadeAberta />
      <TechMarquee />
    </>
  )
}
