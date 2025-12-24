"use client"

import { useEffect, useState } from "react"
import { motion } from "framer-motion"
import { Download, Copy, Check } from "lucide-react"
import { Button } from "@/components/ui/button"
import Link from "next/link"

export function Hero() {
    const [isCardHovered, setIsCardHovered] = useState(false)
    const [copied, setCopied] = useState(false)

    const copyToClipboard = () => {
        navigator.clipboard.writeText("brew install --cask librelook")
        setCopied(true)
        setTimeout(() => setCopied(false), 2000)
    }

    return (
        <section className="relative min-h-screen flex flex-col items-center justify-center pt-32 pb-20 px-4 overflow-hidden">
            {/* Subtle Background Pattern */}
            <div className="absolute inset-0 bg-[radial-gradient(#ffffff08_1px,transparent_1px)] bg-[size:32px_32px] pointer-events-none" />

            {/* Content Container */}
            <div className="relative z-10 w-full max-w-9xl mx-auto px-4">
                {/* Large Rounded Card */}
                <motion.div
                    initial={{ opacity: 0, y: 30 }}
                    animate={{ opacity: 1, y: 0 }}
                    transition={{ duration: 0.8, delay: 0.1 }}
                    className="relative rounded-[48px] overflow-hidden border border-white/10 bg-gradient-to-b from-white/[0.07] to-white/[0.02] backdrop-blur-xl shadow-2xl"
                    onMouseEnter={() => setIsCardHovered(true)}
                    onMouseLeave={() => setIsCardHovered(false)}
                >
                    {/* Theme-Matched Gradient Background (Green → Blue → Purple) */}
                    <div className="absolute inset-0 overflow-hidden">
                        {/* Left: Primary green/emerald gradient */}
                        <div className="absolute bottom-0 left-0 w-[55%] h-[70%] bg-gradient-to-tr from-primary/30 via-emerald-500/25 to-transparent blur-[80px]" />
                        {/* Right: Blue/cyan gradient */}
                        <div className="absolute bottom-0 right-0 w-[55%] h-[75%] bg-gradient-to-tl from-blue-500/35 via-cyan-500/25 to-transparent blur-[80px]" />
                        {/* Center: Purple blend to tie it together */}
                        <div className="absolute bottom-0 left-1/2 -translate-x-1/2 w-[40%] h-[50%] bg-gradient-to-t from-purple-500/20 to-transparent blur-[60px]" />
                    </div>

                    {/* Subtle Grid Pattern */}
                    <div className="absolute inset-0 bg-[linear-gradient(rgba(255,255,255,0.03)_1px,transparent_1px),linear-gradient(90deg,rgba(255,255,255,0.03)_1px,transparent_1px)] bg-[size:60px_60px] pointer-events-none" />

                    {/* Vertical Lines with Interactive Glowing Orbs */}
                    <div className="absolute inset-0 pointer-events-none">
                        {/* Left vertical line */}
                        <div className="absolute left-[18%] top-[15%] bottom-[15%] w-px bg-gradient-to-b from-transparent via-white/15 to-transparent">
                            {/* Left orb - moves from top to bottom on hover */}
                            <motion.div
                                animate={{ top: isCardHovered ? '85%' : '15%' }}
                                transition={{ duration: 0.3, ease: [0.4, 0, 0.2, 1] }}
                                className="absolute left-1/2 -translate-x-1/2 -translate-y-1/2 size-4 rounded-full bg-white/30 backdrop-blur-sm border border-white/40 shadow-[0_0_20px_6px_rgba(255,255,255,0.15)]"
                            />
                        </div>

                        {/* Right vertical line */}
                        <div className="absolute right-[18%] top-[15%] bottom-[15%] w-px bg-gradient-to-b from-transparent via-white/15 to-transparent">
                            {/* Right orb - moves from bottom to top on hover */}
                            <motion.div
                                animate={{ top: isCardHovered ? '15%' : '85%' }}
                                transition={{ duration: 0.3, ease: [0.4, 0, 0.2, 1] }}
                                className="absolute left-1/2 -translate-x-1/2 -translate-y-1/2 size-4 rounded-full bg-white/20 backdrop-blur-sm border border-white/30 shadow-[0_0_20px_6px_rgba(255,255,255,0.1)]"
                            />
                        </div>
                    </div>



                    {/* Content */}
                    <div className="relative z-10 px-8 md:px-16 py-24 md:py-32 text-center">
                        {/* Badge - now inside the card */}
                        <motion.div
                            initial={{ opacity: 0, y: 20 }}
                            animate={{ opacity: 1, y: 0 }}
                            transition={{ duration: 0.6 }}
                            className="flex justify-center mb-8"
                        >
                            <div className="inline-flex items-center gap-2 rounded-full border border-white/10 bg-white/5 px-4 py-1.5 text-sm text-muted-foreground backdrop-blur-md">
                                <span className="flex size-2 rounded-full bg-primary animate-pulse" />
                                v1.0 is now available
                            </div>
                        </motion.div>

                        <motion.h1
                            initial={{ opacity: 0, y: 20 }}
                            animate={{ opacity: 1, y: 0 }}
                            transition={{ duration: 0.6, delay: 0.3 }}
                            className="text-4xl md:text-6xl lg:text-7xl font-bold tracking-tight leading-[1.1] mb-6"
                        >
                            Discover a{" "}
                            <span className="text-primary glow-text">calmer</span>
                            <br />
                            screen routine
                        </motion.h1>

                        <motion.p
                            initial={{ opacity: 0, y: 20 }}
                            animate={{ opacity: 1, y: 0 }}
                            transition={{ duration: 0.6, delay: 0.4 }}
                            className="text-base md:text-lg text-muted-foreground max-w-2xl mx-auto leading-relaxed mb-12"
                        >
                            Smart, gentle reminders to look away from your screen. Protect your eyes,
                            reduce headaches, and actually feel good after a long coding session.
                        </motion.p>

                        <motion.div
                            initial={{ opacity: 0, y: 20 }}
                            animate={{ opacity: 1, y: 0 }}
                            transition={{ duration: 0.6, delay: 0.5 }}
                            className="flex flex-col sm:flex-row items-center justify-center gap-4"
                        >
                            <Button size="lg" className="w-full sm:w-auto h-14 px-8 text-base shadow-2xl shadow-primary/20" asChild>
                                <Link href="https://github.com/librelook/librelook/releases/latest/download/Librelook.dmg" target="_blank">
                                    <Download className="mr-2 size-5" /> Download for macOS
                                </Link>
                            </Button>
                            <button
                                onClick={copyToClipboard}
                                className="w-full sm:w-auto h-14 px-4 sm:px-6 text-base border border-white/20 rounded-full bg-white/5 hover:bg-white/10 transition-colors flex items-center justify-center gap-2 sm:gap-3 font-mono text-xs sm:text-sm cursor-pointer overflow-hidden"
                            >
                                <span className="text-white/50">$</span>
                                <code className="text-white/80 truncate">brew install --cask librelook</code>
                                {copied ? (
                                    <Check className="size-4 text-primary ml-2" />
                                ) : (
                                    <Copy className="size-4 text-white/40 ml-2 hover:text-white/60" />
                                )}
                            </button>
                        </motion.div>

                        <motion.p
                            initial={{ opacity: 0 }}
                            animate={{ opacity: 1 }}
                            transition={{ duration: 0.6, delay: 0.6 }}
                            className="text-sm text-muted-foreground/60 mt-8"
                        >
                            Works on macOS 13+ • No account required • Free forever
                        </motion.p>
                    </div>
                </motion.div>

                {/* Social Proof */}
                <motion.div
                    initial={{ opacity: 0 }}
                    animate={{ opacity: 1 }}
                    transition={{ duration: 1, delay: 0.9 }}
                    className="mt-24 text-center"
                >
                    <p className="text-sm text-white/20 mb-6 uppercase tracking-widest">Trusted by builders at</p>
                    <div className="flex flex-wrap justify-center gap-6 sm:gap-10 md:gap-16 opacity-40 grayscale hover:grayscale-0 transition-all duration-500">
                        {["Appwrite", "Goldman Sachs", "Intuit", "Microsoft", "Amazon", "Atlassian"].map(brand => (
                            <span key={brand} className="text-base sm:text-xl font-bold font-mono tracking-tighter text-white">{brand}</span>
                        ))}
                    </div>
                </motion.div>
            </div>
        </section>
    )
}

function MeteorShower() {
    const [meteors, setMeteors] = useState<Array<{ id: number; left: string; top: string; duration: number; delay: number; direction: 'horizontal' | 'vertical' }>>([])

    useEffect(() => {
        const count = 12; // Fewer particles for cleaner look
        const newMeteors = Array.from({ length: count }).map((_, i) => ({
            id: i,
            left: Math.floor(Math.random() * 100) + '%',
            top: Math.floor(Math.random() * 100) + '%',
            duration: Math.random() * 2 + 2, // 2s to 4s (slower, smoother)
            delay: Math.random() * 5,
            direction: Math.random() > 0.5 ? 'horizontal' : 'vertical' as 'horizontal' | 'vertical',
        }))
        setMeteors(newMeteors)
    }, [])

    return (
        <div className="absolute inset-0 overflow-hidden pointer-events-none">
            {meteors.map((m) => (
                <motion.div
                    key={m.id}
                    initial={{
                        opacity: 0,
                        x: 0,
                        y: 0
                    }}
                    animate={
                        m.direction === 'horizontal'
                            ? {
                                opacity: [0, 1, 1, 0],
                                x: [0, 200], // Move 200px right
                            }
                            : {
                                opacity: [0, 1, 1, 0],
                                y: [0, 200], // Move 200px down
                            }
                    }
                    transition={{
                        duration: m.duration,
                        repeat: Infinity,
                        delay: m.delay,
                        repeatDelay: Math.random() * 3 + 2,
                        ease: "linear"
                    }}
                    style={{
                        position: 'absolute',
                        left: m.left,
                        top: m.top,
                    }}
                >
                    {/* Glowing Orb (No tail) */}
                    <div className="size-1 rounded-full bg-white/60 shadow-[0_0_8px_2px_rgba(255,255,255,0.4)]" />
                </motion.div>
            ))}
        </div>
    )
}
