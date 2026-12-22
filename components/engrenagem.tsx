/*
 * Engrenagem auxiliar do grafismo da marca: só contorno, gira por CSS.
 * Substitui a engrenagem WebGL (Three.js + R3F) que pesava no celular.
 * O perfil segue public/gear-icon-g.svg: 8 dentes, raios 92 / 76 / 42.
 */
const DENTES = 8
const PONTOS = Array.from({ length: DENTES }, (_, i) => {
  const passo = (Math.PI * 2) / DENTES
  // raiz → sobe → topo → desce, nas mesmas frações do logo
  return [
    [0, 76],
    [0.5, 76],
    [0.625, 92],
    [0.875, 92],
  ].map(([f, r]) => {
    const a = i * passo + passo * f
    return `${(100 + Math.cos(a) * r).toFixed(2)},${(100 + Math.sin(a) * r).toFixed(2)}`
  })
})
  .flat()
  .join(" ")

export function Engrenagem({ className = "", lenta = false }: { className?: string; lenta?: boolean }) {
  return (
    <svg
      viewBox="0 0 200 200"
      aria-hidden="true"
      className={`${lenta ? "animate-[spin_60s_linear_infinite]" : "animate-[spin_24s_linear_infinite]"} ${className}`}
    >
      <polygon points={PONTOS} fill="none" stroke="currentColor" strokeWidth="1.5" vectorEffect="non-scaling-stroke" />
      <circle cx="100" cy="100" r="42" fill="none" stroke="currentColor" strokeWidth="1.5" vectorEffect="non-scaling-stroke" />
    </svg>
  )
}
