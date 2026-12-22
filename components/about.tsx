"use client"

import Link from "next/link"
import { motion } from "framer-motion"

import { TOTAL_MEMBROS } from "@/lib/site"
import { linkNoTexto } from "@/lib/ui"
import { TituloSecao } from "@/components/titulo-secao"

/*
 * Só entra frase que alguém consiga verificar em /projetos, /sobre ou /time.
 * Se depender de algo que ainda não aconteceu, fica de fora.
 */
const statements = [
  "Dois robôs em bancada: AI Rover e Navegador Mecanum.",
  "ROS 2, Webots e SLAM: a stack que roda nos robôs hoje.",
  "Extensão registrada na ProEx-UFSCar, com orientação docente.",
  "Toda decisão técnica publicada com a justificativa, e com o que não funcionou.",
  `${TOTAL_MEMBROS} pessoas, três frentes, uma formação comum antes de escolher.`,
]

export function About() {
  return (
    <section className="relative border-t border-linha py-24 md:py-32">
      {/* Section Header */}
      <motion.div
        initial={{ opacity: 0, y: 20 }}
        whileInView={{ opacity: 1, y: 0 }}
        viewport={{ once: true }}
        transition={{ duration: 0.8 }}
        className="mb-16 px-8 md:px-12"
      >
        <TituloSecao indice="04">O que existe hoje</TituloSecao>
        {/* /sobre não recebia nenhum link no corpo do site, só o menu levava lá */}
        <p className="mt-5 max-w-[62ch] font-sans text-base font-light leading-relaxed text-muted-foreground">
          O registro na ProEx, a formação completa e as três frentes estão em{" "}
          <Link href="/sobre" data-cursor-hover className={linkNoTexto}>
            Sobre
          </Link>
          .
        </p>
      </motion.div>

      <ul className="mx-8 border-b border-linha md:mx-12">
        {statements.map((statement) => (
          <li
            key={statement}
            className="border-t border-linha py-6 font-sans text-2xl font-light leading-tight tracking-tight text-balance md:py-8 md:text-4xl"
          >
            {statement}
          </li>
        ))}
      </ul>
    </section>
  )
}
