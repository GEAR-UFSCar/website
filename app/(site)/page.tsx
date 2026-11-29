import { Hero } from "@/components/hero"
import { Works } from "@/components/works"
import { UniversidadeAberta } from "@/components/universidade-aberta"
import { Cracha } from "@/components/cracha"
import { About } from "@/components/about"
import { Publicos } from "@/components/publicos"
import { TechMarquee } from "@/components/tech-marquee"
import { faseDoCiclo } from "@/lib/ciclo"
import { cicloAtual } from "@/lib/ciclo-servidor"
import { hojeISO } from "@/lib/datas"

// Mesmo intervalo de /ingressar: o hero e a página de ingresso viram juntos.
export const revalidate = 600

/*
 * Ordem: prova antes de interpretação. O que é (com o AI Rover), onde já
 * estivemos (fotos), como se entra, o que existe hoje, quem mais pode somar.
 */
export default async function Home() {
  const fase = faseDoCiclo(await cicloAtual(), hojeISO())

  return (
    <>
      <Hero fase={fase} />
      <Works />
      <UniversidadeAberta />
      <Cracha fase={fase} />
      <About />
      <Publicos />
      <TechMarquee />
    </>
  )
}
