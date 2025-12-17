"use client"

import { motion, useMotionTemplate, useMotionValue } from "framer-motion"
import { cn } from "@/lib/utils"

// Spotlight effect for cards
function SpotlightCard({ children, className = "" }: { children: React.ReactNode, className?: string }) {
    const mouseX = useMotionValue(0)
    const mouseY = useMotionValue(0)

    function handleMouseMove({ currentTarget, clientX, clientY }: React.MouseEvent) {
        const { left, top } = currentTarget.getBoundingClientRect()
        mouseX.set(clientX - left)
        mouseY.set(clientY - top)
    }

    return (
        <motion.div
            initial={{ opacity: 0, y: 20 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true }}
            transition={{ duration: 0.5 }}
            className={cn(
                "group relative bg-gradient-to-b from-white/[0.05] to-transparent overflow-hidden backdrop-blur-sm",
                className
            )}
            onMouseMove={handleMouseMove}
        >
            <motion.div
                className="pointer-events-none absolute -inset-px opacity-0 transition duration-300 group-hover:opacity-100"
                style={{
                    background: useMotionTemplate`
                        radial-gradient(
                            400px circle at ${mouseX}px ${mouseY}px,
                            rgba(61, 255, 136, 0.08),
                            transparent 80%
                        )
                    `,
                }}
            />
            <div className="relative h-full">{children}</div>
        </motion.div>
    )
}

// Custom SVG Illustrations
function TimerIllustration() {
    return (
        <div className="relative w-full h-48 flex items-center justify-center">
            {/* Background glow */}
            <div className="absolute inset-0 bg-gradient-to-b from-primary/10 to-transparent rounded-2xl" />

            {/* Timer ring */}
            <svg viewBox="0 0 120 120" className="w-32 h-32 relative z-10">
                {/* Outer ring */}
                <circle cx="60" cy="60" r="50" fill="none" stroke="rgba(255,255,255,0.1)" strokeWidth="8" />
                {/* Progress arc */}
                <motion.circle
                    cx="60" cy="60" r="50"
                    fill="none"
                    stroke="url(#timerGradient)"
                    strokeWidth="8"
                    strokeLinecap="round"
                    strokeDasharray="314"
                    initial={{ strokeDashoffset: 314 }}
                    whileInView={{ strokeDashoffset: 94 }}
                    viewport={{ once: true }}
                    transition={{ duration: 1.5, delay: 0.3, ease: "easeOut" }}
                    transform="rotate(-90 60 60)"
                />
                {/* Center text */}
                <text x="60" y="55" textAnchor="middle" className="fill-white text-lg font-bold">20:00</text>
                <text x="60" y="72" textAnchor="middle" className="fill-white/50 text-[8px]">NEXT BREAK</text>

                <defs>
                    <linearGradient id="timerGradient" x1="0%" y1="0%" x2="100%" y2="0%">
                        <stop offset="0%" stopColor="#3dff88" />
                        <stop offset="100%" stopColor="#10b981" />
                    </linearGradient>
                </defs>
            </svg>

            {/* Floating icons */}
            <motion.div
                initial={{ opacity: 0, scale: 0.5 }}
                whileInView={{ opacity: 1, scale: 1 }}
                viewport={{ once: true }}
                transition={{ delay: 0.5 }}
                className="absolute top-4 right-8 size-10 rounded-xl bg-blue-500/20 border border-blue-500/30 flex items-center justify-center"
            >
                <svg className="size-5 text-blue-400" fill="none" viewBox="0 0 24 24" stroke="currentColor">
                    <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M15 12a3 3 0 11-6 0 3 3 0 016 0z" />
                    <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M2.458 12C3.732 7.943 7.523 5 12 5c4.478 0 8.268 2.943 9.542 7-1.274 4.057-5.064 7-9.542 7-4.477 0-8.268-2.943-9.542-7z" />
                </svg>
            </motion.div>
            <motion.div
                initial={{ opacity: 0, scale: 0.5 }}
                whileInView={{ opacity: 1, scale: 1 }}
                viewport={{ once: true }}
                transition={{ delay: 0.7 }}
                className="absolute bottom-4 left-8 size-8 rounded-lg bg-purple-500/20 border border-purple-500/30 flex items-center justify-center"
            >
                <svg className="size-4 text-purple-400" fill="none" viewBox="0 0 24 24" stroke="currentColor">
                    <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M12 8v4l3 3m6-3a9 9 0 11-18 0 9 9 0 0118 0z" />
                </svg>
            </motion.div>
        </div>
    )
}

function IntegrationsIllustration() {
    return (
        <div className="relative w-full h-48 flex items-center justify-center">
            {/* Center hub */}
            <div className="relative">
                <motion.div
                    initial={{ scale: 0 }}
                    whileInView={{ scale: 1 }}
                    viewport={{ once: true }}
                    transition={{ type: "spring", stiffness: 200, delay: 0.2 }}
                    className="size-16 rounded-2xl bg-gradient-to-br from-primary to-emerald-600 flex items-center justify-center shadow-lg shadow-primary/30"
                >
                    <div className="size-4 rounded-full bg-white" />
                </motion.div>

                {/* Connection lines */}
                <svg className="absolute inset-0 w-full h-full overflow-visible" style={{ width: 250, height: 200, left: -95, top: -70 }}>
                    <motion.line
                        x1="125" y1="100" x2="40" y2="40"
                        stroke="rgba(255,255,255,0.15)"
                        strokeWidth="1"
                        strokeDasharray="4 4"
                        initial={{ pathLength: 0 }}
                        whileInView={{ pathLength: 1 }}
                        viewport={{ once: true }}
                        transition={{ duration: 0.8, delay: 0.5 }}
                    />
                    <motion.line
                        x1="125" y1="100" x2="210" y2="40"
                        stroke="rgba(255,255,255,0.15)"
                        strokeWidth="1"
                        strokeDasharray="4 4"
                        initial={{ pathLength: 0 }}
                        whileInView={{ pathLength: 1 }}
                        viewport={{ once: true }}
                        transition={{ duration: 0.8, delay: 0.6 }}
                    />
                    <motion.line
                        x1="125" y1="100" x2="40" y2="160"
                        stroke="rgba(255,255,255,0.15)"
                        strokeWidth="1"
                        strokeDasharray="4 4"
                        initial={{ pathLength: 0 }}
                        whileInView={{ pathLength: 1 }}
                        viewport={{ once: true }}
                        transition={{ duration: 0.8, delay: 0.7 }}
                    />
                    <motion.line
                        x1="125" y1="100" x2="210" y2="160"
                        stroke="rgba(255,255,255,0.15)"
                        strokeWidth="1"
                        strokeDasharray="4 4"
                        initial={{ pathLength: 0 }}
                        whileInView={{ pathLength: 1 }}
                        viewport={{ once: true }}
                        transition={{ duration: 0.8, delay: 0.8 }}
                    />
                </svg>
            </div>

            {/* Floating app icons */}
            <motion.div
                initial={{ opacity: 0, y: 10 }}
                whileInView={{ opacity: 1, y: 0 }}
                viewport={{ once: true }}
                transition={{ delay: 0.5 }}
                className="absolute top-2 left-[15%] size-10 rounded-xl bg-white/10 border border-white/20 flex items-center justify-center text-lg"
            >
                🎬
            </motion.div>
            <motion.div
                initial={{ opacity: 0, y: 10 }}
                whileInView={{ opacity: 1, y: 0 }}
                viewport={{ once: true }}
                transition={{ delay: 0.6 }}
                className="absolute top-2 right-[15%] size-10 rounded-xl bg-white/10 border border-white/20 flex items-center justify-center text-lg"
            >
                📹
            </motion.div>
            <motion.div
                initial={{ opacity: 0, y: -10 }}
                whileInView={{ opacity: 1, y: 0 }}
                viewport={{ once: true }}
                transition={{ delay: 0.7 }}
                className="absolute bottom-2 left-[15%] size-10 rounded-xl bg-white/10 border border-white/20 flex items-center justify-center text-lg"
            >
                🎮
            </motion.div>
            <motion.div
                initial={{ opacity: 0, y: -10 }}
                whileInView={{ opacity: 1, y: 0 }}
                viewport={{ once: true }}
                transition={{ delay: 0.8 }}
                className="absolute bottom-2 right-[15%] size-10 rounded-xl bg-white/10 border border-white/20 flex items-center justify-center text-lg"
            >
                💻
            </motion.div>
        </div>
    )
}

function KeyboardIllustration() {
    return (
        <div className="relative w-full h-32 flex items-center justify-center">
            <motion.div
                initial={{ opacity: 0, y: 10 }}
                whileInView={{ opacity: 1, y: 0 }}
                viewport={{ once: true }}
                className="flex items-center gap-3 px-6 py-4 rounded-2xl bg-white/5 border border-white/10"
            >
                {/* Command key */}
                <div className="size-12 rounded-xl bg-white/10 border border-white/20 flex items-center justify-center">
                    <span className="text-xl text-white/70">⌘</span>
                </div>
                <span className="text-white/30 text-xl">+</span>
                {/* Shift key */}
                <div className="size-12 rounded-xl bg-white/10 border border-white/20 flex items-center justify-center">
                    <span className="text-lg text-white/70">⇧</span>
                </div>
                <span className="text-white/30 text-xl">+</span>
                {/* B key */}
                <div className="size-12 rounded-xl bg-primary/20 border border-primary/40 flex items-center justify-center shadow-[0_0_15px_rgba(61,255,136,0.2)]">
                    <span className="text-lg font-bold text-primary">B</span>
                </div>
            </motion.div>
            <div className="absolute -bottom-1 left-1/2 -translate-x-1/2 text-xs text-white/40 font-medium">Quick Break</div>
        </div>
    )
}

function MenuBarIllustration() {
    return (
        <div className="relative w-full h-32 flex flex-col items-center justify-start pt-2">
            {/* macOS menu bar */}
            <motion.div
                initial={{ opacity: 0, y: -10 }}
                whileInView={{ opacity: 1, y: 0 }}
                viewport={{ once: true }}
                className="w-full max-w-[220px] h-7 rounded-lg bg-white/5 border border-white/10 flex items-center justify-between px-3"
            >
                <div className="flex items-center gap-1.5">
                    <div className="size-2.5 rounded-full bg-red-400/60" />
                    <div className="size-2.5 rounded-full bg-yellow-400/60" />
                    <div className="size-2.5 rounded-full bg-green-400/60" />
                </div>
                <div className="flex items-center gap-2">
                    <div className="size-3 rounded-sm bg-white/20" />
                    <div className="size-3 rounded-sm bg-white/20" />
                    <div className="size-4 rounded-full bg-primary/40 flex items-center justify-center">
                        <div className="size-1.5 rounded-full bg-primary" />
                    </div>
                </div>
            </motion.div>

            {/* Dropdown */}
            <motion.div
                initial={{ opacity: 0, y: 5, scale: 0.95 }}
                whileInView={{ opacity: 1, y: 0, scale: 1 }}
                viewport={{ once: true }}
                transition={{ delay: 0.3 }}
                className="mt-1 w-44 rounded-xl bg-black/80 border border-white/10 backdrop-blur-xl p-2 space-y-1"
            >
                <div className="flex items-center gap-2 px-2 py-1.5 rounded-lg bg-primary/10">
                    <div className="size-2 rounded-full bg-primary animate-pulse" />
                    <span className="text-[10px] text-white font-medium">Break in 12:34</span>
                </div>
                <div className="flex items-center gap-2 px-2 py-1.5 rounded-lg hover:bg-white/5">
                    <div className="size-2 rounded-full bg-white/30" />
                    <span className="text-[10px] text-white/60">Skip this break</span>
                </div>
                <div className="flex items-center gap-2 px-2 py-1.5 rounded-lg hover:bg-white/5">
                    <div className="size-2 rounded-full bg-white/30" />
                    <span className="text-[10px] text-white/60">Pause for 1 hour</span>
                </div>
            </motion.div>
        </div>
    )
}

function PrivacyIllustration() {
    return (
        <div className="relative w-full h-32 flex items-center justify-center">
            <motion.div
                initial={{ opacity: 0, scale: 0.8 }}
                whileInView={{ opacity: 1, scale: 1 }}
                viewport={{ once: true }}
                className="relative"
            >
                {/* Shield */}
                <svg viewBox="0 0 64 80" className="w-20 h-24">
                    <defs>
                        <linearGradient id="shieldGradient" x1="0%" y1="0%" x2="100%" y2="100%">
                            <stop offset="0%" stopColor="#3dff88" stopOpacity="0.3" />
                            <stop offset="100%" stopColor="#10b981" stopOpacity="0.1" />
                        </linearGradient>
                    </defs>
                    <path
                        d="M32 4 L4 16 L4 36 C4 54 32 76 32 76 C32 76 60 54 60 36 L60 16 L32 4Z"
                        fill="url(#shieldGradient)"
                        stroke="#3dff88"
                        strokeWidth="2"
                        strokeOpacity="0.5"
                    />
                    {/* Checkmark */}
                    <motion.path
                        d="M22 40 L28 48 L42 32"
                        fill="none"
                        stroke="#3dff88"
                        strokeWidth="4"
                        strokeLinecap="round"
                        strokeLinejoin="round"
                        initial={{ pathLength: 0 }}
                        whileInView={{ pathLength: 1 }}
                        viewport={{ once: true }}
                        transition={{ duration: 0.5, delay: 0.5 }}
                    />
                </svg>

                {/* Floating labels */}
                <motion.div
                    initial={{ opacity: 0, x: 10 }}
                    whileInView={{ opacity: 1, x: 0 }}
                    viewport={{ once: true }}
                    transition={{ delay: 0.6 }}
                    className="absolute -right-16 top-2 text-[10px] px-2 py-0.5 rounded-full bg-primary/10 text-primary border border-primary/20"
                >
                    Open Source
                </motion.div>
                <motion.div
                    initial={{ opacity: 0, x: -10 }}
                    whileInView={{ opacity: 1, x: 0 }}
                    viewport={{ once: true }}
                    transition={{ delay: 0.7 }}
                    className="absolute -left-12 bottom-4 text-[10px] px-2 py-0.5 rounded-full bg-blue-500/10 text-blue-400 border border-blue-500/20"
                >
                    Offline
                </motion.div>
            </motion.div>
        </div>
    )
}

export function Features() {
    return (
        <section id="features" className="py-32 px-4 relative">
            <div className="max-w-6xl mx-auto space-y-16">

                {/* Header */}
                <div className="text-center space-y-4">
                    <motion.div
                        initial={{ opacity: 0, y: 10 }}
                        whileInView={{ opacity: 1, y: 0 }}
                        viewport={{ once: true }}
                        className="inline-flex items-center gap-2 rounded-full border border-primary/30 bg-primary/10 px-4 py-1.5 text-sm text-primary mx-auto"
                    >
                        <span className="size-1.5 rounded-full bg-primary" />
                        Built for focus
                    </motion.div>
                    <motion.h2
                        initial={{ opacity: 0, y: 10 }}
                        whileInView={{ opacity: 1, y: 0 }}
                        viewport={{ once: true }}
                        transition={{ delay: 0.1 }}
                        className="text-3xl md:text-5xl font-bold"
                    >
                        Don't fight your habits. <br /><span className="text-primary">Shape them.</span>
                    </motion.h2>
                    <motion.p
                        initial={{ opacity: 0, y: 10 }}
                        whileInView={{ opacity: 1, y: 0 }}
                        viewport={{ once: true }}
                        transition={{ delay: 0.2 }}
                        className="text-muted-foreground text-lg max-w-2xl mx-auto"
                    >
                        Librelook fits into your workflow with gentle, customizable nudges.
                    </motion.p>
                </div>

                {/* Bento Grid - 2 rows: first row 2 cards, second row 3 cards */}
                <div className="rounded-3xl overflow-hidden border border-white/10 bg-gradient-to-b from-white/[0.03] to-transparent">

                    {/* Row 1: 2 large cards */}
                    <div className="grid grid-cols-1 md:grid-cols-2">
                        {/* Card 1: Smart Timer */}
                        <SpotlightCard className="p-8 flex flex-col border-r border-b border-white/10 rounded-none min-h-[320px]">
                            <div className="flex-1">
                                <TimerIllustration />
                            </div>
                            <div className="pt-6">
                                <h3 className="text-xl font-bold mb-2">Smart 20-20-20 Timer</h3>
                                <p className="text-muted-foreground text-sm leading-relaxed">
                                    Customize break intervals to match your workflow. Classic 20-20-20 or your own rhythm.
                                </p>
                            </div>
                        </SpotlightCard>

                        {/* Card 2: Smart Detection */}
                        <SpotlightCard className="p-8 flex flex-col border-b border-white/10 rounded-none min-h-[320px]">
                            <div className="flex-1">
                                <IntegrationsIllustration />
                            </div>
                            <div className="pt-6">
                                <h3 className="text-xl font-bold mb-2">Smart Detection</h3>
                                <p className="text-muted-foreground text-sm leading-relaxed">
                                    Auto-pauses during video calls, movies, and fullscreen apps. You're never interrupted.
                                </p>
                            </div>
                        </SpotlightCard>
                    </div>

                    {/* Row 2: 3 smaller cards */}
                    <div className="grid grid-cols-1 md:grid-cols-3">
                        {/* Card 3: Menu Bar */}
                        <SpotlightCard className="p-6 flex flex-col border-r border-white/10 rounded-none min-h-[240px]">
                            <div className="flex-1 flex items-center justify-center">
                                <MenuBarIllustration />
                            </div>
                            <div className="pt-4">
                                <h3 className="text-lg font-bold mb-1">Menu Bar App</h3>
                                <p className="text-muted-foreground text-xs leading-relaxed">
                                    Always accessible from your menu bar, never in the way.
                                </p>
                            </div>
                        </SpotlightCard>

                        {/* Card 4: Privacy */}
                        <SpotlightCard className="p-6 flex flex-col border-r border-white/10 rounded-none min-h-[240px]">
                            <div className="flex-1 flex items-center justify-center">
                                <PrivacyIllustration />
                            </div>
                            <div className="pt-4">
                                <h3 className="text-lg font-bold mb-1">100% Private</h3>
                                <p className="text-muted-foreground text-xs leading-relaxed">
                                    Open source, offline, no tracking. Your data stays on your Mac.
                                </p>
                            </div>
                        </SpotlightCard>

                        {/* Card 5: Keyboard Shortcuts */}
                        <SpotlightCard className="p-6 flex flex-col rounded-none min-h-[240px]">
                            <div className="flex-1 flex items-center justify-center">
                                <KeyboardIllustration />
                            </div>
                            <div className="pt-4">
                                <h3 className="text-lg font-bold mb-1">Keyboard Shortcuts</h3>
                                <p className="text-muted-foreground text-xs leading-relaxed">
                                    Boost productivity with intuitive keyboard shortcuts.
                                </p>
                            </div>
                        </SpotlightCard>
                    </div>

                </div>


            </div>
        </section>
    )
}
