"use client"

import { motion } from "framer-motion"
import { useEffect, useState, useRef } from "react"

const steps = [
    { text: "Librelook runs quietly in your menu bar.", icon: "📍" },
    { text: "You choose a schedule (custom or 20–20–20).", icon: "⏱" },
    { text: "You get a gentle 'heads-up' before each break.", icon: "🔔" },
    { text: "Screen softly blurs during break; returns when done.", icon: "✨" },
]

// Animated breathing ring visualization
function BreakVisualization() {
    const [seconds, setSeconds] = useState(20)
    const [progress, setProgress] = useState(0)
    const canvasRef = useRef<HTMLCanvasElement>(null)

    // Countdown timer
    useEffect(() => {
        const interval = setInterval(() => {
            setSeconds(prev => {
                const next = prev <= 0 ? 20 : prev - 1
                setProgress(1 - next / 20)
                return next
            })
        }, 1000)
        return () => clearInterval(interval)
    }, [])

    // Floating particles
    useEffect(() => {
        const canvas = canvasRef.current
        if (!canvas) return
        const ctx = canvas.getContext("2d")
        if (!ctx) return

        const dpr = window.devicePixelRatio || 1
        const w = 500
        const h = 500
        canvas.width = w * dpr
        canvas.height = h * dpr
        ctx.scale(dpr, dpr)

        const particles: { x: number; y: number; vx: number; vy: number; r: number; a: number }[] = []
        for (let i = 0; i < 40; i++) {
            particles.push({
                x: Math.random() * w,
                y: Math.random() * h,
                vx: (Math.random() - 0.5) * 0.3,
                vy: (Math.random() - 0.5) * 0.3,
                r: Math.random() * 2 + 0.5,
                a: Math.random() * 0.4 + 0.1,
            })
        }

        let raf: number
        const draw = () => {
            ctx.clearRect(0, 0, w, h)
            particles.forEach(p => {
                p.x += p.vx
                p.y += p.vy
                if (p.x < 0 || p.x > w) p.vx *= -1
                if (p.y < 0 || p.y > h) p.vy *= -1
                ctx.beginPath()
                ctx.arc(p.x, p.y, p.r, 0, Math.PI * 2)
                ctx.fillStyle = `rgba(61, 255, 136, ${p.a})`
                ctx.fill()
            })
            raf = requestAnimationFrame(draw)
        }
        draw()
        return () => cancelAnimationFrame(raf)
    }, [])

    const circumference = 2 * Math.PI * 90

    return (
        <div className="relative w-full aspect-square max-w-[420px] flex items-center justify-center">
            {/* Particles canvas */}
            <canvas
                ref={canvasRef}
                className="absolute inset-0 w-full h-full opacity-60"
                style={{ width: "100%", height: "100%" }}
            />

            {/* Outer ambient glow */}
            <motion.div
                animate={{ scale: [1, 1.08, 1], opacity: [0.15, 0.25, 0.15] }}
                transition={{ duration: 4, repeat: Infinity, ease: "easeInOut" }}
                className="absolute w-[280px] h-[280px] rounded-full"
                style={{ background: "radial-gradient(circle, rgba(61,255,136,0.2) 0%, transparent 70%)" }}
            />

            {/* Secondary glow */}
            <motion.div
                animate={{ scale: [1.05, 1, 1.05], opacity: [0.1, 0.18, 0.1] }}
                transition={{ duration: 5, repeat: Infinity, ease: "easeInOut", delay: 1 }}
                className="absolute w-[340px] h-[340px] rounded-full"
                style={{ background: "radial-gradient(circle, rgba(16,185,129,0.15) 0%, transparent 70%)" }}
            />

            {/* SVG Ring */}
            <svg className="absolute" width="200" height="200" viewBox="0 0 200 200">
                {/* Track */}
                <circle
                    cx="100" cy="100" r="90"
                    fill="none"
                    stroke="rgba(255,255,255,0.06)"
                    strokeWidth="3"
                />
                {/* Progress arc */}
                <motion.circle
                    cx="100" cy="100" r="90"
                    fill="none"
                    stroke="url(#ringGradient)"
                    strokeWidth="3"
                    strokeLinecap="round"
                    strokeDasharray={circumference}
                    strokeDashoffset={circumference * (1 - progress)}
                    transform="rotate(-90 100 100)"
                    style={{ transition: "stroke-dashoffset 1s linear" }}
                />
                {/* Glow filter for the progress end */}
                <defs>
                    <linearGradient id="ringGradient" x1="0%" y1="0%" x2="100%" y2="100%">
                        <stop offset="0%" stopColor="#3DFF88" />
                        <stop offset="100%" stopColor="#10B981" />
                    </linearGradient>
                </defs>
            </svg>

            {/* Center content */}
            <div className="relative z-10 flex flex-col items-center">
                {/* Timer */}
                <motion.div
                    key={seconds}
                    initial={{ y: 6, opacity: 0 }}
                    animate={{ y: 0, opacity: 1 }}
                    transition={{ type: "spring", stiffness: 300, damping: 30 }}
                    className="text-6xl font-extralight text-white font-mono tabular-nums tracking-tight"
                >
                    0:{seconds.toString().padStart(2, "0")}
                </motion.div>
            </div>

            {/* "Look Away" text below ring */}
            <div className="absolute bottom-16 flex flex-col items-center gap-2">
                <span className="text-xl font-semibold text-white tracking-wide">Look Away</span>
                <span className="text-sm text-white/40">Rest your eyes for a moment.</span>
            </div>
        </div>
    )
}

export function HowItWorks() {
    return (
        <section id="how-it-works" className="py-24">
            <div className="bg-white/[0.03] border border-white/[0.05] rounded-[2.5rem] mx-4 md:mx-8 px-8 md:px-16 py-16 md:py-20 overflow-hidden">
                <div className="max-w-6xl mx-auto grid md:grid-cols-2 gap-12 items-center">

                    {/* Left: Text content */}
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

                        <div className="space-y-6">
                            {steps.map((step, i) => (
                                <motion.div
                                    key={i}
                                    initial={{ opacity: 0, x: -20 }}
                                    whileInView={{ opacity: 1, x: 0 }}
                                    viewport={{ once: true }}
                                    transition={{ duration: 0.4, delay: 0.1 * i }}
                                    className="flex items-start gap-4"
                                >
                                    <div className="size-10 rounded-xl bg-primary/10 border border-primary/20 flex items-center justify-center text-lg flex-shrink-0">
                                        {step.icon}
                                    </div>
                                    <div className="pt-2">
                                        <p className="text-base text-muted-foreground leading-relaxed">{step.text}</p>
                                    </div>
                                </motion.div>
                            ))}
                        </div>
                    </div>

                    {/* Right: Animated break visualization */}
                    <motion.div
                        initial={{ opacity: 0, scale: 0.9 }}
                        whileInView={{ opacity: 1, scale: 1 }}
                        viewport={{ once: true }}
                        transition={{ duration: 0.8, type: "spring", stiffness: 100 }}
                        className="relative flex items-center justify-center"
                    >
                        <BreakVisualization />
                    </motion.div>
                </div>
            </div>
        </section>
    )
}
