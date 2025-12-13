"use client"

import { useEffect, useState } from "react"
import { motion } from "framer-motion"
import { Download, Github } from "lucide-react"
import { Button } from "@/components/ui/button"
import Link from "next/link"

export function Hero() {
    const [particles, setParticles] = useState<Array<{
        width: string;
        height: string;
        left: string;
        top: string;
        opacity: number;
        duration: number;
        delay: number;
    }>>([])

    useEffect(() => {
        // eslint-disable-next-line react-hooks/exhaustive-deps
        setParticles([...Array(20)].map(() => ({
            width: Math.random() * 2 + 1 + "px",
            height: Math.random() * 2 + 1 + "px",
            left: Math.random() * 100 + "%",
            top: Math.random() * 100 + "%",
            opacity: Math.random() * 0.5 + 0.1,
            duration: Math.random() * 10 + 10,
            delay: Math.random() * 10
        })))
    }, [])

    return (
        <section className="relative min-h-screen flex flex-col items-center justify-center pt-32 pb-20 px-4 overflow-hidden">
            {/* Aurora Background */}
            <div className="absolute inset-0 overflow-hidden pointer-events-none">
                <motion.div
                    animate={{
                        opacity: [0.3, 0.5, 0.3],
                        scale: [1, 1.2, 1],
                        filter: ["blur(100px)", "blur(120px)", "blur(100px)"]
                    }}
                    transition={{ duration: 10, repeat: Infinity, ease: "easeInOut" }}
                    className="absolute top-[-20%] left-1/2 -translate-x-1/2 w-[80vw] h-[80vh] bg-primary/10 rounded-full mix-blend-screen"
                />
                <motion.div
                    animate={{ x: [-50, 50, -50], y: [-20, 20, -20] }}
                    transition={{ duration: 8, repeat: Infinity, ease: "easeInOut" }}
                    className="absolute top-[10%] left-[20%] w-[400px] h-[400px] bg-blue-500/10 rounded-full blur-[80px] mix-blend-screen"
                />
                <motion.div
                    animate={{ x: [50, -50, 50], y: [20, -20, 20] }}
                    transition={{ duration: 9, repeat: Infinity, ease: "easeInOut" }}
                    className="absolute top-[10%] right-[20%] w-[400px] h-[400px] bg-purple-500/10 rounded-full blur-[80px] mix-blend-screen"
                />
            </div>

            {/* Spotlight Beam */}
            <div className="absolute top-0 left-1/2 -translate-x-1/2 w-full max-w-[800px] h-[600px] opacity-40 pointer-events-none overflow-hidden mix-blend-screen">
                <div className="absolute inset-0 bg-[conic-gradient(from_180deg_at_50%_0%,transparent_0deg,var(--color-primary)_180deg,transparent_360deg)] opacity-30 blur-[60px]"
                    style={{ maskImage: "linear-gradient(to bottom, black 0%, transparent 80%)" }} />
                <div className="absolute top-0 left-1/2 -translate-x-1/2 w-[300px] h-[600px] bg-primary/20 blur-[80px] rounded-[100%] origin-top transform -scale-x-100" />
            </div>

            {/* Particles */}
            <div className="absolute inset-0 overflow-hidden pointer-events-none">
                {particles.map((p, i) => (
                    <motion.div
                        key={i}
                        className="absolute bg-white rounded-full"
                        style={{
                            width: p.width,
                            height: p.height,
                            left: p.left,
                            top: p.top,
                            opacity: p.opacity,
                        }}
                        animate={{
                            y: [0, -100],
                            opacity: [0, 0.5, 0],
                        }}
                        transition={{
                            duration: p.duration,
                            repeat: Infinity,
                            delay: p.delay,
                            ease: "linear",
                        }}
                    />
                ))}
            </div>

            {/* Grid Background */}
            <div className="absolute inset-0 bg-[linear-gradient(to_right,#ffffff0a_1px,transparent_1px),linear-gradient(to_bottom,#ffffff0a_1px,transparent_1px)] bg-[size:4rem_4rem] [mask-image:radial-gradient(ellipse_60%_50%_at_50%_0%,#000_70%,transparent_100%)] pointer-events-none" />

            {/* Content */}
            <div className="relative z-10 flex flex-col items-center text-center max-w-4xl mx-auto space-y-8">

                <motion.div
                    initial={{ opacity: 0, y: 20 }}
                    animate={{ opacity: 1, y: 0 }}
                    transition={{ duration: 0.6 }}
                    className="inline-flex items-center gap-2 rounded-full border border-white/10 bg-white/5 px-3 py-1 text-xs text-muted-foreground backdrop-blur-md"
                >
                    <span className="flex size-2 rounded-full bg-primary animate-pulse" />
                    v1.0 is now available
                </motion.div>

                <motion.h1
                    initial={{ opacity: 0, y: 20 }}
                    animate={{ opacity: 1, y: 0 }}
                    transition={{ duration: 0.6, delay: 0.1 }}
                    className="text-5xl md:text-7xl font-bold tracking-tight leading-[1.1]"
                >
                    Discover a <span className="text-primary glow-text">calmer</span> screen routine for healthier eyes.
                </motion.h1>

                <motion.p
                    initial={{ opacity: 0, y: 20 }}
                    animate={{ opacity: 1, y: 0 }}
                    transition={{ duration: 0.6, delay: 0.2 }}
                    className="text-lg md:text-xl text-muted-foreground max-w-2xl leading-relaxed"
                >
                    Librelook helps you take gentle, timed breaks that reduce eye strain and digital fatigue — with open-source transparency and privacy-first defaults.
                </motion.p>

                <motion.div
                    initial={{ opacity: 0, y: 20 }}
                    animate={{ opacity: 1, y: 0 }}
                    transition={{ duration: 0.6, delay: 0.3 }}
                    className="flex flex-col sm:flex-row items-center gap-4 pt-4"
                >
                    <Button size="lg" className="w-full sm:w-auto shadow-2xl shadow-primary/20" asChild>
                        <Link href="https://github.com/librelook/librelook/releases/latest/download/Librelook.dmg" target="_blank">
                            <Download className="mr-2 size-5" /> Download for macOS
                        </Link>
                    </Button>
                    <Button variant="outline" size="lg" className="w-full sm:w-auto" asChild>
                        <Link href="https://github.com/librelook/librelook" target="_blank">
                            <Github className="mr-2 size-5" /> View on GitHub
                        </Link>
                    </Button>
                </motion.div>

                <motion.p
                    initial={{ opacity: 0 }}
                    animate={{ opacity: 1 }}
                    transition={{ duration: 0.6, delay: 0.5 }}
                    className="text-xs text-muted-foreground/60"
                >
                    Works on macOS 13+ • No account required
                </motion.p>

                {/* Social Proof */}
                <motion.div
                    initial={{ opacity: 0 }}
                    animate={{ opacity: 1 }}
                    transition={{ duration: 1, delay: 0.8 }}
                    className="pt-20 w-full"
                >
                    <p className="text-sm text-white/20 mb-6 uppercase tracking-widest text-center">Trusted by builders at</p>
                    <div className="flex flex-wrap justify-center gap-10 md:gap-16 opacity-50 grayscale hover:grayscale-0 transition-all duration-500">
                        {/* Placeholders for logos - mimicking the screenshot's subtle look */}
                        {["Raycast", "Figma", "Vercel", "Linear", "Stripe"].map(brand => (
                            <span key={brand} className="text-xl font-bold font-mono tracking-tighter text-white">{brand}</span>
                        ))}
                    </div>
                </motion.div>

            </div>
        </section>
    )
}
