"use client"

import { useState } from "react"
import Image from "next/image"
import Link from "next/link"
import { animate, motion, useMotionValue, useTransform } from "framer-motion"

import { ETAPAS_FORMACAO } from "@/lib/formacao"
import type { FaseDoCiclo } from "@/lib/ciclo"
import { TituloSecao } from "@/components/titulo-secao"

/*
 * Crachá pendurado, arrastável. Feito com framer-motion (já instalado) e CSS
 * 3D, sem WebGL nem física: o template do v0 usa rapier + meshline, centenas
 * de KB de WASM para um enfeite. Aqui o crachá é um pêndulo com o pino fixo:
 * arrastar na horizontal balança, soltar devolve com mola. touch-action pan-y
 * deixa a rolagem vertical do celular intacta.
 *
 * O botão vira o crachá; o verso é o mesmo destino do hero, pelo mesmo ciclo.
 */
const VERSO: Record<FaseDoCiclo, { estado: string; texto: string; acao: string; href: string }> = {
  fechado: {
    estado: "Próxima seleção",
    texto: "A seleção está fechada. Deixe seu e-mail e a gente avisa quando abrir.",
    acao: "Me avise",
    href: "/ingressar#avisar",
  },
  anunciado: {
    estado: "Seleção anunciada",
    texto: "As datas da próxima seleção já estão publicadas.",
    acao: "Ver datas",
    href: "/ingressar",
  },
  aberto: {
    estado: "Inscrições abertas",
    texto: "As inscrições estão abertas. Criar a conta é a inscrição.",
    acao: "Inscrever-se",
    href: "/ingressar#avisar",
  },
}

const MOLA = { type: "spring", stiffness: 140, damping: 7 } as const

export function Cracha({ fase }: { fase: FaseDoCiclo }) {
  const verso = VERSO[fase]
  const [virado, setVirado] = useState(false)

  const giro = useMotionValue(0)
  const inclinacao = useTransform(giro, [-35, 35], [30, -30])
  const virada = useMotionValue(0)

  function virar() {
    const proximo = !virado
    setVirado(proximo)
    animate(virada, proximo ? 180 : 0, { type: "spring", stiffness: 120, damping: 16 })
  }

  return (
    <section className="relative border-t border-linha px-8 py-24 md:px-12 md:py-32">
      <div className="grid grid-cols-1 gap-16 md:grid-cols-12">
        <div className="md:col-span-7">
          <TituloSecao indice="03">Como se entra</TituloSecao>
          <p className="mt-6 max-w-[52ch] font-sans text-base font-light leading-relaxed text-muted-foreground md:text-lg">
            Ninguém entra direto numa frente. Todo mundo passa pela mesma formação antes de escolher, e não
            precisa de experiência em robótica para começar.
          </p>

          <ol className="mt-12 border-b border-linha">
            {ETAPAS_FORMACAO.map((etapa, i) => (
              <li key={etapa.nome} className="grid grid-cols-[3rem_1fr] gap-x-4 border-t border-linha py-5">
                <span className="font-mono text-xs tracking-[0.2em] text-[var(--gear-amber)]">
                  {String(i + 1).padStart(2, "0")}
                </span>
                <div>
                  <p className="font-sans text-lg font-medium uppercase tracking-tight">{etapa.nome}</p>
                  <p className="mt-1 max-w-[56ch] font-sans text-sm font-light leading-relaxed text-muted-foreground">
                    {etapa.texto}
                  </p>
                </div>
              </li>
            ))}
          </ol>
        </div>

        {/* sticky: no desktop o crachá acompanha a leitura das etapas em vez de deixar a coluna vazia */}
        <div className="relative flex min-h-[600px] justify-center md:sticky md:top-24 md:col-span-5 md:self-start" style={{ perspective: 1200 }}>
          {/* pino fixo no topo */}
          <div aria-hidden="true" className="absolute left-1/2 top-0 h-3 w-10 -translate-x-1/2 border border-linha-forte bg-[var(--gear-navy)]" />

          <motion.div
            className="relative mt-1.5 flex cursor-grab flex-col items-center active:cursor-grabbing"
            style={{ rotate: giro, rotateY: inclinacao, transformOrigin: "50% 0%", touchAction: "pan-y" }}
            onPan={(_, info) => giro.set(Math.max(-35, Math.min(35, -info.offset.x * 0.15)))}
            onPanEnd={() => animate(giro, 0, MOLA)}
          >
            {/* cordão */}
            <div aria-hidden="true" className="flex h-36 w-5 flex-col items-center overflow-hidden bg-[var(--gear-amber)]">
              <span className="mt-2 font-mono text-[11px] font-bold leading-none tracking-[0.3em] text-[var(--gear-ink)] [writing-mode:vertical-rl]">
                GEAR GEAR GEAR
              </span>
            </div>
            <div aria-hidden="true" className="h-4 w-8 border border-linha-forte bg-[var(--gear-mist)]" />

            <motion.div className="relative h-[360px] w-[244px]" style={{ rotateY: virada, transformStyle: "preserve-3d" }}>
              {/* frente */}
              <div
                inert={virado}
                className="absolute inset-0 flex flex-col bg-[var(--gear-fog)] text-[var(--gear-ink)]"
                style={{ backfaceVisibility: "hidden" }}
              >
                <div className="flex items-center justify-between border-b-2 border-[var(--gear-ink)] px-4 py-3">
                  <Image src="/gear-icon-g.svg" alt="" width={22} height={22} />
                  {/* furo do crachá */}
                  <span aria-hidden="true" className="h-2 w-12 bg-[var(--gear-ink)]" />
                  <span className="font-mono text-xs tracking-[0.3em]">GEAR</span>
                </div>
                <div className="flex flex-1 flex-col px-4 pt-4">
                  <p className="font-mono text-[11px] uppercase tracking-[0.2em] text-[var(--gear-slate)]">UFSCar Sorocaba</p>
                  <p className="mt-1 font-sans text-3xl font-semibold uppercase leading-none tracking-tight">Candidato(a)</p>
                  <div className="mt-4 flex h-24 w-20 items-center justify-center border border-dashed border-[var(--gear-slate)]">
                    <span className="font-mono text-[11px] uppercase text-[var(--gear-slate)]">Sua foto</span>
                  </div>
                  <dl className="mt-4 space-y-2 font-mono text-[11px] uppercase">
                    <div>
                      <dt className="tracking-[0.2em] text-[var(--gear-slate)]">Nome</dt>
                      <dd className="text-sm tracking-wider">Seu nome aqui</dd>
                    </div>
                    <div>
                      <dt className="tracking-[0.2em] text-[var(--gear-slate)]">Ciclo</dt>
                      <dd className="text-sm tracking-wider">{verso.estado}</dd>
                    </div>
                  </dl>
                </div>
                <div className="flex items-end justify-between gap-3 px-4 pb-4">
                  <div
                    aria-hidden="true"
                    className="h-8 flex-1"
                    style={{
                      background:
                        "repeating-linear-gradient(90deg, var(--gear-ink) 0 2px, transparent 2px 4px, var(--gear-ink) 4px 5px, transparent 5px 8px)",
                    }}
                  />
                  <button
                    type="button"
                    onClick={virar}
                    className="shrink-0 bg-[var(--gear-amber)] px-3 py-2 font-mono text-[11px] uppercase tracking-widest text-[var(--gear-ink)] hover:bg-[var(--gear-ink)] hover:text-[var(--gear-fog)]"
                  >
                    Virar
                  </button>
                </div>
              </div>

              {/* verso */}
              <div
                inert={!virado}
                className="absolute inset-0 flex flex-col justify-between border border-[var(--gear-amber)] bg-[var(--gear-ink)] p-5"
                style={{ backfaceVisibility: "hidden", transform: "rotateY(180deg)" }}
              >
                <p className="font-mono text-xs uppercase tracking-[0.2em] text-[var(--gear-amber)]">{verso.estado}</p>
                <p className="font-sans text-2xl font-light leading-snug">{verso.texto}</p>
                <div className="flex flex-col gap-3">
                  <Link
                    href={verso.href}
                    data-cursor-hover
                    className="bg-[var(--gear-amber)] px-4 py-3 text-center font-mono text-sm uppercase tracking-widest text-[var(--gear-ink)] hover:bg-[var(--gear-fog)]"
                  >
                    {verso.acao}
                  </Link>
                  <button
                    type="button"
                    onClick={virar}
                    className="font-mono text-xs uppercase tracking-widest text-muted-foreground hover:text-foreground"
                  >
                    Desvirar
                  </button>
                </div>
              </div>
            </motion.div>
          </motion.div>

          <p className="absolute bottom-0 font-mono text-xs uppercase tracking-[0.2em] text-muted-foreground">
            Arraste para balançar
          </p>
        </div>
      </div>
    </section>
  )
}
