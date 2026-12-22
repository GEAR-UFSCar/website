"use client"

import { useEffect, useRef, useState } from "react"
import Image from "next/image"
import Link from "next/link"
import { motion, useReducedMotion, useScroll, useTransform } from "framer-motion"
import { ArrowUpRight } from "lucide-react"

import { CONTATO_INGRESSO, TOTAL_MEMBROS, VIDEO_HERO } from "@/lib/site"
import type { FaseDoCiclo } from "@/lib/ciclo"
import { Engrenagem } from "@/components/engrenagem"

/*
 * Hero "plano-sequência": o robô de verdade em tela cheia e o nome da entidade
 * em tipografia gigante. Substitui a engrenagem WebGL, que custava Three.js +
 * R3F em todo aparelho e não dizia o que é o GEAR. A foto é a LCP (priority);
 * o vídeo, quando existir (VIDEO_HERO), só entra por cima dela em tela larga,
 * sem Economia de dados e sem "reduzir movimento".
 *
 * Rótulo e destino do botão seguem o ciclo de /ingressar, para nunca prometer
 * inscrição fechada. Fechado: lista de espera; aberto: inscrição.
 */
const CTA: Record<FaseDoCiclo, { rotulo: string; href: string; nota: string }> = {
  fechado: { rotulo: "Me avise da seleção", href: CONTATO_INGRESSO, nota: "Seleção fechada no momento" },
  anunciado: { rotulo: "Como entrar", href: "/ingressar", nota: "Próxima seleção anunciada" },
  aberto: { rotulo: "Inscrever-se", href: CONTATO_INGRESSO, nota: "Inscrições abertas" },
}

type ConexaoComEconomia = { connection?: { saveData?: boolean } }

export function Hero({ fase }: { fase: FaseDoCiclo }) {
  const cta = CTA[fase]
  const ref = useRef<HTMLElement>(null)
  const menosMovimento = useReducedMotion() ?? false
  const [comVideo, setComVideo] = useState(false)

  useEffect(() => {
    if (!VIDEO_HERO || menosMovimento) return
    const economia = (navigator as Navigator & ConexaoComEconomia).connection?.saveData
    // eslint-disable-next-line react-hooks/set-state-in-effect -- depende de matchMedia, que só existe no navegador
    setComVideo(!economia && window.matchMedia("(min-width: 768px)").matches)
  }, [menosMovimento])

  // Ao rolar, a imagem se recolhe num quadro com margem, e o texto sobe.
  const { scrollYProgress } = useScroll({ target: ref, offset: ["start start", "end start"] })
  const recorte = useTransform(scrollYProgress, [0, 1], ["inset(0% 0% 0% 0%)", "inset(8% 5% 22% 5%)"])
  const subida = useTransform(scrollYProgress, [0, 1], ["0%", "-18%"])

  return (
    <section ref={ref} className="relative h-[100svh] min-h-[600px] w-full overflow-hidden bg-background">
      <motion.div className="absolute inset-0" style={menosMovimento ? undefined : { clipPath: recorte }}>
        <Image
          src="/fotos/ai-rover.jpg"
          alt="O AI Rover, robô do GEAR com câmera e sensores ultrassônicos, sobre uma mesa de laboratório"
          fill
          priority
          sizes="100vw"
          className="object-cover object-[50%_45%] grayscale contrast-125 brightness-75"
        />
        {comVideo && VIDEO_HERO && (
          <video
            src={VIDEO_HERO}
            poster="/fotos/ai-rover.jpg"
            autoPlay
            muted
            loop
            playsInline
            aria-hidden="true"
            className="absolute inset-0 h-full w-full object-cover grayscale contrast-125 brightness-75"
          />
        )}
        {/* legibilidade: escurece de baixo e da esquerda, onde mora o texto */}
        <div className="absolute inset-0 bg-gradient-to-t from-background via-background/70 to-background/20" />
        <div className="absolute inset-0 hidden bg-gradient-to-r from-background/90 via-background/30 to-transparent md:block" />
      </motion.div>

      {/* grid exposto */}
      <div aria-hidden="true" className="pointer-events-none absolute inset-0 hidden grid-cols-4 px-12 md:grid">
        {[0, 1, 2, 3].map((i) => (
          <div key={i} className="border-l border-linha last:border-r" />
        ))}
      </div>

      <motion.div
        className="relative z-10 flex h-full flex-col justify-between px-6 pb-8 pt-24 md:px-12 md:pb-12 md:pt-28"
        style={menosMovimento ? undefined : { y: subida }}
      >
        <div className="flex items-start justify-between gap-6">
          <p className="max-w-[36ch] font-mono text-xs uppercase leading-relaxed tracking-[0.2em] text-muted-foreground">
            [00] Extensão ProEx-UFSCar · {TOTAL_MEMBROS} membros · 3 frentes
          </p>
          <div className="hidden items-center gap-3 md:flex">
            <p className="text-right font-mono text-xs uppercase leading-relaxed tracking-[0.2em] text-muted-foreground">
              Fig. 01
              <br />
              AI Rover · visão com YOLO
            </p>
            <Engrenagem className="h-10 w-10 text-[var(--gear-amber)]" />
          </div>
        </div>

        <div className="grid grid-cols-1 items-end gap-10 md:grid-cols-12">
          <div className="md:col-span-8">
            <h1>
              <span className="mb-4 block font-mono text-xs uppercase tracking-[0.3em] text-[var(--gear-amber)]">
                Grupo de Extensão em Automação e Robótica
              </span>
              <span className="block font-sans text-[clamp(5.5rem,22vw,17rem)] font-semibold uppercase leading-[0.8] tracking-[-0.04em]">
                GEAR
              </span>
            </h1>
            <p className="mt-6 max-w-[30ch] font-sans text-xl font-light leading-tight text-balance md:text-3xl">
              Robótica e IA feitas por estudantes da UFSCar Sorocaba.{" "}
              <span className="italic text-muted-foreground">Qualquer curso, sem pré-requisito técnico.</span>
            </p>
          </div>

          <div className="flex flex-col gap-4 md:col-span-4 md:items-end">
            <Link
              href={cta.href}
              data-cursor-hover
              className="group inline-flex w-full items-center justify-between gap-6 bg-[var(--gear-amber)] px-6 py-4 font-mono text-sm uppercase tracking-widest text-[var(--gear-ink)] transition-colors duration-300 hover:bg-[var(--gear-fog)] md:w-auto"
            >
              {cta.rotulo}
              <ArrowUpRight aria-hidden="true" className="h-5 w-5 transition-transform group-hover:-translate-y-0.5 group-hover:translate-x-0.5" />
            </Link>
            <p className="font-mono text-xs uppercase tracking-[0.2em] text-muted-foreground">{cta.nota}</p>
            <div className="flex flex-wrap gap-x-6 gap-y-2 md:justify-end">
              <Link href="/projetos" data-cursor-hover className="font-mono text-xs uppercase tracking-[0.2em] text-foreground underline decoration-linha-forte underline-offset-4 hover:decoration-foreground">
                Ver projetos
              </Link>
              <Link href="/parceiros" data-cursor-hover className="font-mono text-xs uppercase tracking-[0.2em] text-foreground underline decoration-linha-forte underline-offset-4 hover:decoration-foreground">
                Professor ou empresa?
              </Link>
            </div>
          </div>
        </div>
      </motion.div>
    </section>
  )
}
