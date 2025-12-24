"use client"

import { motion, AnimatePresence } from "framer-motion"
import { useEffect, useState } from "react"
import { Logo } from "@/components/ui/logo"

const steps = [
    "Librelook runs quietly in your menu bar.",
    "You choose a schedule (custom or 20-20-20).",
    "You get a gentle 'heads-up' before each break.",
    "Screen softly blurs during break; returns when done."
]

// Flip digit component for animated countdown
function FlipDigit({ digit, prevDigit }: { digit: string; prevDigit: string }) {
    const hasChanged = digit !== prevDigit

    return (
        <div className="relative w-[40px] sm:w-[52px] h-[56px] sm:h-[72px] overflow-hidden">
            {/* Minimal background - matches theme */}
            <div className="absolute inset-0 bg-white/[0.03] rounded-lg border border-white/[0.06]" />

            {/* Digit container */}
            <div className="relative w-full h-full flex items-center justify-center">
                <AnimatePresence mode="popLayout">
                    <motion.span
                        key={digit}
                        initial={hasChanged ? { y: 40, opacity: 0 } : false}
                        animate={{ y: 0, opacity: 1 }}
                        exit={{ y: -40, opacity: 0 }}
                        transition={{
                            type: "spring",
                            stiffness: 300,
                            damping: 30,
                            mass: 0.8
                        }}
                        className="text-3xl sm:text-5xl font-bold text-white font-mono tabular-nums"
                    >
                        {digit}
                    </motion.span>
                </AnimatePresence>
            </div>
        </div>
    )
}

// Animated flip countdown component
function FlipCountdown() {
    const [time, setTime] = useState({ minutes: 18, seconds: 24 })
    const [prevTime, setPrevTime] = useState({ minutes: 18, seconds: 25 })

    useEffect(() => {
        const interval = setInterval(() => {
            setTime(prev => {
                setPrevTime(prev)
                let { minutes, seconds } = prev
                seconds--
                if (seconds < 0) {
                    seconds = 59
                    minutes--
                }
                if (minutes < 0) {
                    minutes = 19
                    seconds = 59
                }
                return { minutes, seconds }
            })
        }, 1000)

        return () => clearInterval(interval)
    }, [])

    const minStr = time.minutes.toString().padStart(2, '0')
    const secStr = time.seconds.toString().padStart(2, '0')
    const prevMinStr = prevTime.minutes.toString().padStart(2, '0')
    const prevSecStr = prevTime.seconds.toString().padStart(2, '0')

    return (
        <div className="flex items-center gap-2">
            {/* Minutes */}
            <div className="flex gap-1">
                <FlipDigit digit={minStr[0]} prevDigit={prevMinStr[0]} />
                <FlipDigit digit={minStr[1]} prevDigit={prevMinStr[1]} />
            </div>

            {/* Colon separator */}
            <div className="flex flex-col gap-2 px-1">
                <motion.div
                    animate={{ opacity: [1, 0.3, 1] }}
                    transition={{ duration: 1, repeat: Infinity }}
                    className="size-2 rounded-full bg-primary"
                />
                <motion.div
                    animate={{ opacity: [1, 0.3, 1] }}
                    transition={{ duration: 1, repeat: Infinity }}
                    className="size-2 rounded-full bg-primary"
                />
            </div>

            {/* Seconds */}
            <div className="flex gap-1">
                <FlipDigit digit={secStr[0]} prevDigit={prevSecStr[0]} />
                <FlipDigit digit={secStr[1]} prevDigit={prevSecStr[1]} />
            </div>
        </div>
    )
}

export function HowItWorks() {
    return (
        <section id="how-it-works" className="py-24">
            <div className="bg-white/[0.03] border border-white/[0.05] rounded-[2.5rem] mx-4 md:mx-8 px-8 md:px-16 py-16 md:py-20">
                <div className="max-w-6xl mx-auto grid md:grid-cols-2 gap-16 items-center">

                    <div className="space-y-8">
                        <h2 className="text-3xl md:text-5xl font-bold leading-tight">Mindful screen breaks without breaking your flow.</h2>

                        <div className="space-y-0">
                            {steps.map((step, i) => (
                                <div key={i} className="flex flex-col">
                                    {/* Step row - circle and text aligned */}
                                    <div className="flex items-center gap-4">
                                        <div className="size-8 rounded-full bg-primary/10 border border-primary/30 flex items-center justify-center text-primary font-semibold text-sm flex-shrink-0">
                                            {i + 1}
                                        </div>
                                        <p className="text-base text-muted-foreground">{step}</p>
                                    </div>
                                    {/* Connector line (not on last item) */}
                                    {i < steps.length - 1 && (
                                        <div className="flex">
                                            <div className="w-8 flex justify-center">
                                                <div className="w-px h-6 bg-gradient-to-b from-primary/30 to-primary/10" />
                                            </div>
                                        </div>
                                    )}
                                </div>
                            ))}
                        </div>
                    </div>

                    <div className="relative flex items-center justify-center">
                        {/* Background glow effects */}
                        <div className="absolute inset-0 pointer-events-none">
                            <div className="absolute top-1/2 left-1/2 -translate-x-1/2 -translate-y-1/2 w-80 h-80 bg-primary/20 rounded-full blur-[100px]" />
                            <div className="absolute top-1/4 right-1/4 w-40 h-40 bg-cyan-500/15 rounded-full blur-[60px]" />
                        </div>

                        {/* MenuBar Dialog Mockup */}
                        <motion.div
                            initial={{ opacity: 0, y: 20 }}
                            whileInView={{ opacity: 1, y: 0 }}
                            viewport={{ once: true }}
                            transition={{ duration: 0.6 }}
                            className="relative w-full max-w-[420px]"
                        >
                            {/* Outer glow ring */}
                            <div className="absolute -inset-1 bg-gradient-to-b from-primary/20 via-transparent to-cyan-500/20 rounded-[20px] blur-sm" />

                            <div className="relative bg-gradient-to-b from-[#1e1e1e] to-[#141414] rounded-2xl border border-white/10 shadow-2xl shadow-black/60 overflow-hidden">
                                {/* Header */}
                                <div className="flex items-center justify-between px-5 py-4 bg-white/[0.02]">
                                    <Logo iconSize="size-8" textSize="text-[15px]" />
                                    <button className="flex items-center gap-2 text-white/40 hover:text-white/60 transition-colors text-sm px-3 py-1.5 rounded-lg hover:bg-white/5">
                                        <svg className="size-4" fill="none" viewBox="0 0 24 24" stroke="currentColor" strokeWidth="1.5">
                                            <path strokeLinecap="round" strokeLinejoin="round" d="M9.594 3.94c.09-.542.56-.94 1.11-.94h2.593c.55 0 1.02.398 1.11.94l.213 1.281c.063.374.313.686.645.87.074.04.147.083.22.127.324.196.72.257 1.075.124l1.217-.456a1.125 1.125 0 011.37.49l1.296 2.247a1.125 1.125 0 01-.26 1.431l-1.003.827c-.293.24-.438.613-.431.992a6.759 6.759 0 010 .255c-.007.378.138.75.43.99l1.005.828c.424.35.534.954.26 1.43l-1.298 2.247a1.125 1.125 0 01-1.369.491l-1.217-.456c-.355-.133-.75-.072-1.076.124a6.57 6.57 0 01-.22.128c-.331.183-.581.495-.644.869l-.213 1.28c-.09.543-.56.941-1.11.941h-2.594c-.55 0-1.02-.398-1.11-.94l-.213-1.281c-.062-.374-.312-.686-.644-.87a6.52 6.52 0 01-.22-.127c-.325-.196-.72-.257-1.076-.124l-1.217.456a1.125 1.125 0 01-1.369-.49l-1.297-2.247a1.125 1.125 0 01.26-1.431l1.004-.827c.292-.24.437-.613.43-.992a6.932 6.932 0 010-.255c.007-.378-.138-.75-.43-.99l-1.004-.828a1.125 1.125 0 01-.26-1.43l1.297-2.247a1.125 1.125 0 011.37-.491l1.216.456c.356.133.751.072 1.076-.124.072-.044.146-.087.22-.128.332-.183.582-.495.644-.869l.214-1.281z" />
                                            <path strokeLinecap="round" strokeLinejoin="round" d="M15 12a3 3 0 11-6 0 3 3 0 016 0z" />
                                        </svg>
                                    </button>
                                </div>

                                {/* Timer Section */}
                                <div className="px-6 py-10 text-center relative">
                                    {/* Subtle radial glow behind timer */}
                                    <div className="absolute inset-0 bg-[radial-gradient(circle_at_center,rgba(61,255,136,0.05)_0%,transparent_70%)] pointer-events-none" />

                                    {/* Status Badge - condensed */}
                                    <motion.div
                                        initial={{ opacity: 0, y: -10 }}
                                        whileInView={{ opacity: 1, y: 0 }}
                                        viewport={{ once: true }}
                                        transition={{ delay: 0.2 }}
                                        className="inline-flex items-center gap-1.5 px-3 py-1 rounded-full bg-primary/10 border border-primary/20 mb-8"
                                    >
                                        <span className="relative flex size-1.5">
                                            <span className="animate-ping absolute inline-flex h-full w-full rounded-full bg-primary opacity-75" />
                                            <span className="relative inline-flex rounded-full size-1.5 bg-primary" />
                                        </span>
                                        <span className="text-xs text-primary/80 font-medium">Focusing</span>
                                    </motion.div>

                                    {/* Flip Timer Display */}
                                    <motion.div
                                        initial={{ opacity: 0, scale: 0.9 }}
                                        whileInView={{ opacity: 1, scale: 1 }}
                                        viewport={{ once: true }}
                                        transition={{ delay: 0.3, type: "spring", stiffness: 200 }}
                                        className="flex justify-center mb-8"
                                    >
                                        <FlipCountdown />
                                    </motion.div>

                                    {/* Progress Bar */}
                                    <div className="relative mx-6 mb-10">
                                        <div className="h-2 bg-white/5 rounded-full overflow-hidden border border-white/5">
                                            <motion.div
                                                className="h-full rounded-full relative overflow-hidden"
                                                style={{
                                                    background: "linear-gradient(90deg, #3dff88 0%, #10b981 50%, #06b6d4 100%)"
                                                }}
                                                initial={{ width: "0%" }}
                                                whileInView={{ width: "72%" }}
                                                viewport={{ once: true }}
                                                transition={{ duration: 1.5, delay: 0.5, ease: "easeOut" }}
                                            >
                                                {/* Animated shine */}
                                                <motion.div
                                                    className="absolute inset-0 bg-gradient-to-r from-transparent via-white/30 to-transparent"
                                                    animate={{ x: ["-100%", "200%"] }}
                                                    transition={{ duration: 2, repeat: Infinity, repeatDelay: 1 }}
                                                />
                                            </motion.div>
                                        </div>
                                        <div className="flex justify-between mt-2 text-xs text-white/30">
                                            <span>Next break</span>
                                            <span>72%</span>
                                        </div>
                                    </div>

                                    {/* Action Buttons */}
                                    <div className="flex items-center justify-center gap-3">
                                        {/* Pause Button */}
                                        <motion.button
                                            whileHover={{ scale: 1.05 }}
                                            whileTap={{ scale: 0.95 }}
                                            className="size-14 rounded-2xl bg-gradient-to-b from-primary/20 to-primary/10 border border-primary/30 flex items-center justify-center shadow-lg shadow-primary/10 hover:shadow-primary/20 transition-shadow"
                                        >
                                            <svg className="size-6 text-primary" fill="currentColor" viewBox="0 0 24 24">
                                                <path d="M6 4h4v16H6V4zm8 0h4v16h-4V4z" />
                                            </svg>
                                        </motion.button>

                                        {/* Start Break Button */}
                                        <motion.button
                                            whileHover={{ scale: 1.02 }}
                                            whileTap={{ scale: 0.98 }}
                                            className="h-14 px-6 rounded-2xl bg-gradient-to-b from-white/10 to-white/5 border border-white/10 flex items-center gap-3 hover:from-white/15 hover:to-white/8 transition-all shadow-lg"
                                        >
                                            <svg className="size-5 text-white/60" fill="none" viewBox="0 0 24 24" stroke="currentColor" strokeWidth="1.5">
                                                <path strokeLinecap="round" strokeLinejoin="round" d="M12 8v4l3 3m6-3a9 9 0 11-18 0 9 9 0 0118 0z" />
                                            </svg>
                                            <span className="text-white font-medium">Start Break</span>
                                        </motion.button>
                                    </div>
                                </div>

                                {/* Footer */}
                                <div className="flex items-center justify-end px-5 py-3 border-t border-white/[0.06] bg-black/20">
                                    <span className="text-xs text-red-400/50 flex items-center gap-1.5 cursor-pointer hover:text-red-400/80 transition-colors">
                                        <svg className="size-3" fill="none" viewBox="0 0 24 24" stroke="currentColor" strokeWidth="2">
                                            <path strokeLinecap="round" strokeLinejoin="round" d="M5.636 5.636a9 9 0 1012.728 0M12 3v9" />
                                        </svg>
                                        Quit
                                    </span>
                                </div>
                            </div>
                        </motion.div>
                    </div>

                </div>
            </div>
        </section>
    )
}
