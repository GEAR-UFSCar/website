"use client"

import { motion } from "framer-motion"

import { MarqueeRow } from "@/components/marquee-row"
import { TituloSecao } from "@/components/titulo-secao"

const techItems = [
  "ROS 2",
  "PYTHON",
  "PYTORCH",
  "YOLO",
  "ARDUINO",
  "WEBOTS",
  "SLAM",
  "C++",
]

export function TechMarquee() {
  return (
    <section className="relative border-t border-linha py-24 overflow-hidden md:py-32">
      <motion.div
        initial={{ opacity: 0, y: 20 }}
        whileInView={{ opacity: 1, y: 0 }}
        viewport={{ once: true }}
        transition={{ duration: 0.8 }}
        className="px-8 md:px-12 mb-16"
      >
        <TituloSecao indice="06">O que roda nos robôs</TituloSecao>
      </motion.div>

      <MarqueeRow items={techItems} direction="left" />
    </section>
  )
}
