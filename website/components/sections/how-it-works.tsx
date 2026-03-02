"use client"

import { motion } from "framer-motion"
import { useEffect, useState } from "react"

const steps = [
    "Librelook runs quietly in your menu bar.",
    "You choose a schedule (custom or 20–20–20).",
    "A gentle reminder appears before each break.",
    "Your screen dims. You breathe. You return refreshed.",
]

function BreathingOrb() {
    const [count, setCount] = useState(20)

    useEffect(() => {
        const interval = setInterval(() => {
            setCount(prev => (prev <= 0 ? 20 : prev - 1))
        }, 1000)
        return () => clearInterval(interval)
    }, [])

    return (
        <div className="relative w-full aspect-square max-w-[460px] flex items-center justify-center select-none">
            {/* Expanding ripple rings */}
            {[0, 1, 2, 3].map(i => (
                <div
                    key={i}
                    className="absolute rounded-full border border-[#3DFF88]"
                    style={{
                        width: 180,
                        height: 180,
                        animation: `ripple-expand 4s ease-out ${i}s infinite`,
                    }}
                />
            ))}

            {/* Static outer halo glow */}
            <div
                className="absolute w-[360px] h-[360px] rounded-full opacity-20"
                style={{
                    background: "radial-gradient(circle, #3DFF88 0%, transparent 70%)",
                }}
            />

            {/* Breathing ambient glow - layer 1 */}
            <motion.div
                animate={{ scale: [1, 1.15, 1], opacity: [0.12, 0.22, 0.12] }}
                transition={{ duration: 4, repeat: Infinity, ease: "easeInOut" }}
                className="absolute w-[260px] h-[260px] rounded-full"
                style={{
                    background: "radial-gradient(circle, #3DFF88 0%, #10B981 40%, transparent 70%)",
                }}
            />

            {/* Breathing ambient glow - layer 2 (offset phase) */}
            <motion.div
                animate={{ scale: [1.1, 1, 1.1], opacity: [0.08, 0.16, 0.08] }}
                transition={{ duration: 5, repeat: Infinity, ease: "easeInOut" }}
                className="absolute w-[300px] h-[300px] rounded-full blur-xl"
                style={{
                    background: "radial-gradient(circle, #3DFF88 0%, transparent 60%)",
                }}
            />

            {/* Core ring (static, thin) */}
            <svg className="absolute" width="200" height="200" viewBox="0 0 200 200">
                <circle
                    cx="100" cy="100" r="88"
                    fill="none"
                    stroke="rgba(61, 255, 136, 0.15)"
                    strokeWidth="1.5"
                />
                {/* Progress arc */}
                <circle
                    cx="100" cy="100" r="88"
                    fill="none"
                    stroke="url(#arcGrad)"
                    strokeWidth="2"
                    strokeLinecap="round"
                    strokeDasharray={2 * Math.PI * 88}
                    strokeDashoffset={2 * Math.PI * 88 * (count / 20)}
                    transform="rotate(-90 100 100)"
                    style={{ transition: "stroke-dashoffset 1s linear" }}
                />
                <defs>
                    <linearGradient id="arcGrad" x1="0%" y1="0%" x2="100%" y2="100%">
                        <stop offset="0%" stopColor="#3DFF88" />
                        <stop offset="100%" stopColor="#10B981" />
                    </linearGradient>
                </defs>
            </svg>

            {/* Center content */}
            <div className="relative z-10 flex flex-col items-center gap-4">
                <motion.span
                    key={count}
                    initial={{ y: 8, opacity: 0 }}
                    animate={{ y: 0, opacity: 1 }}
                    transition={{ type: "spring", stiffness: 300, damping: 30 }}
                    className="text-5xl md:text-6xl font-extralight text-white font-mono tabular-nums"
                >
                    0:{count.toString().padStart(2, "0")}
                </motion.span>
            </div>

            {/* Bottom label */}
            <div className="absolute bottom-8 md:bottom-12 flex flex-col items-center gap-1.5">
                <span className="text-lg font-semibold text-white/90 tracking-wide">Look Away</span>
                <span className="text-xs text-white/30">rest your eyes</span>
            </div>

            {/* Ripple keyframes injected via style tag */}
            <style jsx>{`
                @keyframes ripple-expand {
                    0% {
                        transform: scale(1);
                        opacity: 0.3;
                    }
                    100% {
                        transform: scale(2.8);
                        opacity: 0;
                    }
                }
            `}</style>
        </div>
    )
}

export function HowItWorks() {
    return (
        <section id="how-it-works" className="py-24">
            <div className="bg-white/[0.03] border border-white/[0.05] rounded-[2.5rem] mx-4 md:mx-8 px-8 md:px-16 py-16 md:py-20 overflow-hidden">
                <div className="max-w-6xl mx-auto grid md:grid-cols-2 gap-12 md:gap-16 items-center">

                    {/* Left side */}
                    <div className="space-y-10">
                        <motion.h2
                            initial={{ opacity: 0, y: 20 }}
                            whileInView={{ opacity: 1, y: 0 }}
                            viewport={{ once: true }}
                            transition={{ duration: 0.5 }}
                            className="text-3xl md:text-5xl font-bold leading-tight"
                        >
                            Mindful screen breaks without breaking your flow.
                        </motion.h2>

                        <div className="space-y-1">
                            {steps.map((step, i) => (
                                <motion.div
                                    key={i}
                                    initial={{ opacity: 0, x: -16 }}
                                    whileInView={{ opacity: 1, x: 0 }}
                                    viewport={{ once: true }}
                                    transition={{ duration: 0.4, delay: 0.08 * i }}
                                >
                                    <div className="flex items-center gap-4 py-3">
                                        <div className="size-8 rounded-full bg-primary/10 border border-primary/25 flex items-center justify-center text-primary font-semibold text-sm flex-shrink-0">
                                            {i + 1}
                                        </div>
                                        <p className="text-[15px] text-muted-foreground leading-relaxed">{step}</p>
                                    </div>
                                    {i < steps.length - 1 && (
                                        <div className="ml-4 w-px h-3 bg-gradient-to-b from-primary/20 to-transparent" />
                                    )}
                                </motion.div>
                            ))}
                        </div>
                    </div>

                    {/* Right side — the breathing orb */}
                    <motion.div
                        initial={{ opacity: 0, scale: 0.85 }}
                        whileInView={{ opacity: 1, scale: 1 }}
                        viewport={{ once: true }}
                        transition={{ duration: 1, type: "spring", stiffness: 60 }}
                        className="flex items-center justify-center"
                    >
                        <BreathingOrb />
                    </motion.div>
                </div>
            </div>
        </section>
    )
}
