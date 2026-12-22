import type { Metadata } from "next"

import { OG_IMAGE } from "@/lib/site"

import { Parceiros } from "@/components/parceiros"

export const metadata: Metadata = {
  title: "Parceiros | GEAR",
  description:
    "Apoie o GEAR: empresas com equipamento, verba, serviço ou mentoria; professores e laboratórios com orientação e espaço físico. Atividade de extensão registrada na ProEx-UFSCar.",
  // openGraph de page substitui o do layout inteiro (não mescla), então
  // title/description ficam por página e a imagem é repetida de propósito
  openGraph: {
    title: "Parceiros | GEAR",
    description:
      "Apoie o GEAR: empresas com equipamento, verba, serviço ou mentoria; professores e laboratórios com orientação e espaço físico. Atividade de extensão registrada na ProEx-UFSCar.",
    url: "/parceiros",
    images: [OG_IMAGE],
  },
}

export default function ParceirosPage() {
  return <Parceiros />
}
