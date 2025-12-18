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

// Bento Card with mouse-following glow
function BentoCard({
    children,
    className = "",
    glowColor = "rgba(61, 255, 136, 0.15)",
    delay = 0
}: {
    children: React.ReactNode,
    className?: string,
    glowColor?: string,
    delay?: number
}) {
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
            transition={{ delay }}
            className={cn(
                "group relative bg-[#111] rounded-2xl overflow-hidden",
                className
            )}
            onMouseMove={handleMouseMove}
        >
            {/* Mouse-following glow */}
            <motion.div
                className="pointer-events-none absolute -inset-px opacity-0 transition duration-500 group-hover:opacity-100"
                style={{
                    background: useMotionTemplate`
                        radial-gradient(
                            350px circle at ${mouseX}px ${mouseY}px,
                            ${glowColor},
                            transparent 70%
                        )
                    `,
                }}
            />
            {children}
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
        <div className="relative w-full h-24 flex items-center justify-center">
            <motion.div
                initial={{ opacity: 0, scale: 0.8 }}
                whileInView={{ opacity: 1, scale: 1 }}
                viewport={{ once: true }}
                className="relative"
            >
                {/* Shield */}
                <svg viewBox="0 0 64 80" className="w-16 h-20">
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
            </motion.div>
        </div>
    )
}

export function Features() {
    return (
        <section id="features" className="pt-24 pb-32 px-4 relative">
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

                {/* Bento Grid - 3 column layout matching reference */}
                <div className="grid grid-cols-1 md:grid-cols-3 gap-3">

                    {/* Card 1: 20-20-20 Timer (spans 2 rows) */}
                    <motion.div
                        initial={{ opacity: 0, y: 20 }}
                        whileInView={{ opacity: 1, y: 0 }}
                        viewport={{ once: true }}
                        className="md:row-span-2 bg-[#111] rounded-2xl p-6 flex flex-col relative overflow-hidden"
                    >
                        {/* Background decorations */}
                        <div className="absolute inset-0 pointer-events-none overflow-hidden">
                            {/* Radial gradient base */}
                            <div className="absolute inset-0 bg-[radial-gradient(ellipse_at_center,rgba(61,255,136,0.08)_0%,transparent_60%)]" />

                            {/* Aurora gradient blobs */}
                            <div className="absolute -top-20 -left-20 w-60 h-60 bg-gradient-to-br from-primary/15 to-transparent rounded-full blur-3xl" />
                            <div className="absolute -bottom-10 -right-10 w-48 h-48 bg-gradient-to-tl from-emerald-400/10 to-transparent rounded-full blur-3xl" />
                            <div className="absolute top-1/2 -left-10 w-32 h-64 bg-gradient-to-r from-cyan-500/8 to-transparent rounded-full blur-2xl transform -rotate-45" />

                            {/* Diagonal light rays */}
                            <svg className="absolute inset-0 w-full h-full opacity-[0.07]" viewBox="0 0 400 500" preserveAspectRatio="none">
                                <line x1="0" y1="0" x2="150" y2="500" stroke="#3dff88" strokeWidth="1" />
                                <line x1="50" y1="0" x2="200" y2="500" stroke="#3dff88" strokeWidth="0.5" />
                                <line x1="350" y1="0" x2="500" y2="500" stroke="#10b981" strokeWidth="1" />
                                <line x1="300" y1="0" x2="450" y2="500" stroke="#10b981" strokeWidth="0.5" />
                            </svg>

                            {/* Subtle noise texture overlay */}
                            <div className="absolute inset-0 opacity-[0.015]" style={{ backgroundImage: 'url("data:image/svg+xml,%3Csvg viewBox=\'0 0 256 256\' xmlns=\'http://www.w3.org/2000/svg\'%3E%3Cfilter id=\'noise\'%3E%3CfeTurbulence type=\'fractalNoise\' baseFrequency=\'0.8\' numOctaves=\'4\' stitchTiles=\'stitch\'/%3E%3C/filter%3E%3Crect width=\'100%25\' height=\'100%25\' filter=\'url(%23noise)\'/%3E%3C/svg%3E")' }} />
                        </div>

                        {/* Illustration */}
                        <div className="flex-1 flex items-center justify-center py-8 relative z-10">
                            <div className="relative">
                                {/* Timer ring */}
                                <svg viewBox="0 0 120 120" className="w-32 h-32">
                                    <circle cx="60" cy="60" r="50" fill="none" stroke="rgba(255,255,255,0.1)" strokeWidth="6" />
                                    <motion.circle
                                        cx="60" cy="60" r="50"
                                        fill="none"
                                        stroke="url(#timerGradientBento)"
                                        strokeWidth="6"
                                        strokeLinecap="round"
                                        strokeDasharray="314"
                                        initial={{ strokeDashoffset: 314 }}
                                        whileInView={{ strokeDashoffset: 80 }}
                                        viewport={{ once: true }}
                                        transition={{ duration: 1.5, delay: 0.3 }}
                                        transform="rotate(-90 60 60)"
                                    />
                                    <text x="60" y="55" textAnchor="middle" className="fill-white text-lg font-bold">20:00</text>
                                    <text x="60" y="72" textAnchor="middle" className="fill-white/40 text-[8px]">NEXT BREAK</text>
                                    <defs>
                                        <linearGradient id="timerGradientBento" x1="0%" y1="0%" x2="100%" y2="0%">
                                            <stop offset="0%" stopColor="#3dff88" />
                                            <stop offset="100%" stopColor="#10b981" />
                                        </linearGradient>
                                    </defs>
                                </svg>
                                {/* Floating indicator */}
                                <div className="absolute -top-2 -right-2 size-6 rounded-full bg-primary/20 border border-primary/40 flex items-center justify-center">
                                    <div className="size-2 rounded-full bg-primary animate-pulse" />
                                </div>
                            </div>
                        </div>
                        {/* Text */}
                        <div className="relative z-10">
                            <h4 className="text-lg font-semibold text-white mb-2">Smart 20-20-20 Timer</h4>
                            <p className="text-sm text-white/40 leading-relaxed">
                                Customizable break intervals that adapt to your workflow. Classic 20-20-20 or set your own rhythm.
                            </p>
                        </div>
                    </motion.div>

                    {/* Card 2: Private & Secure */}
                    <motion.div
                        initial={{ opacity: 0, y: 20 }}
                        whileInView={{ opacity: 1, y: 0 }}
                        viewport={{ once: true }}
                        transition={{ delay: 0.05 }}
                        className="bg-[#111] rounded-2xl p-6 flex flex-col relative overflow-hidden"
                    >
                        {/* Background decorations */}
                        <div className="absolute inset-0 pointer-events-none overflow-hidden">
                            <div className="absolute -top-10 -right-10 w-32 h-32 bg-gradient-to-bl from-primary/15 to-transparent rounded-full blur-2xl" />
                            <div className="absolute -bottom-10 -left-10 w-24 h-24 bg-gradient-to-tr from-cyan-500/10 to-transparent rounded-full blur-2xl" />
                            {/* Horizontal light lines */}
                            <svg className="absolute inset-0 w-full h-full opacity-[0.04]" viewBox="0 0 200 200" preserveAspectRatio="none">
                                <line x1="0" y1="60" x2="200" y2="60" stroke="#3dff88" strokeWidth="0.5" />
                                <line x1="0" y1="80" x2="200" y2="80" stroke="#3dff88" strokeWidth="0.3" />
                                <line x1="0" y1="140" x2="200" y2="140" stroke="#3dff88" strokeWidth="0.5" />
                            </svg>
                        </div>
                        {/* Illustration */}
                        <div className="flex-1 flex items-center justify-center py-6 relative z-10">
                            <div className="size-16 rounded-2xl bg-[#111] border border-primary/20 flex items-center justify-center shadow-[0_0_20px_rgba(61,255,136,0.1)]">
                                <div className="size-full rounded-2xl bg-primary/10 flex items-center justify-center">
                                    <svg className="size-8 text-primary" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.5">
                                        <path strokeLinecap="round" strokeLinejoin="round" d="M9 12.75L11.25 15 15 9.75m-3-7.036A11.959 11.959 0 013.598 6 11.99 11.99 0 003 9.749c0 5.592 3.824 10.29 9 11.623 5.176-1.332 9-6.03 9-11.622 0-1.31-.21-2.571-.598-3.751h-.152c-3.196 0-6.1-1.248-8.25-3.285z" />
                                    </svg>
                                </div>
                            </div>
                        </div>
                        {/* Text */}
                        <div className="relative z-10">
                            <h4 className="text-lg font-semibold text-white mb-2">100% Private</h4>
                            <p className="text-sm text-white/40 leading-relaxed">
                                Runs entirely offline. No accounts, no tracking, no data collection.
                            </p>
                        </div>
                    </motion.div>

                    {/* Card 3: Keyboard Shortcut */}
                    <motion.div
                        initial={{ opacity: 0, y: 20 }}
                        whileInView={{ opacity: 1, y: 0 }}
                        viewport={{ once: true }}
                        transition={{ delay: 0.1 }}
                        className="bg-[#111] rounded-2xl p-6 flex flex-col relative overflow-hidden"
                    >
                        {/* Background decorations */}
                        <div className="absolute inset-0 pointer-events-none overflow-hidden">
                            <div className="absolute -top-8 left-1/2 -translate-x-1/2 w-40 h-20 bg-gradient-to-b from-sky-500/10 to-transparent rounded-full blur-2xl" />
                            <div className="absolute -bottom-8 -right-8 w-24 h-24 bg-gradient-to-tl from-cyan-500/8 to-transparent rounded-full blur-xl" />
                            {/* Curved arc */}
                            <svg className="absolute inset-0 w-full h-full opacity-[0.05]" viewBox="0 0 200 200" preserveAspectRatio="none">
                                <path d="M-20,150 Q100,50 220,150" fill="none" stroke="#38bdf8" strokeWidth="1" />
                                <path d="M-20,170 Q100,80 220,170" fill="none" stroke="#38bdf8" strokeWidth="0.5" />
                            </svg>
                        </div>
                        {/* Illustration */}
                        <div className="flex-1 flex items-center justify-center py-6 relative z-10">
                            <div className="flex items-center gap-3 text-white/60">
                                <span className="text-2xl">⌘</span>
                                <span className="text-lg">+</span>
                                <span className="text-2xl font-medium text-white">K</span>
                            </div>
                        </div>
                        {/* Text */}
                        <div className="relative z-10">
                            <h4 className="text-lg font-semibold text-white mb-2">Keyboard Shortcuts</h4>
                            <p className="text-sm text-white/40 leading-relaxed">
                                Quick actions at your fingertips. Skip, pause, or start breaks instantly.
                            </p>
                        </div>
                    </motion.div>

                    {/* Card 4: Smart Pause */}
                    <motion.div
                        initial={{ opacity: 0, y: 20 }}
                        whileInView={{ opacity: 1, y: 0 }}
                        viewport={{ once: true }}
                        transition={{ delay: 0.15 }}
                        className="bg-[#111] rounded-2xl p-6 flex flex-col relative overflow-hidden"
                    >
                        {/* Background decorations */}
                        <div className="absolute inset-0 pointer-events-none overflow-hidden">
                            <div className="absolute -top-10 -left-10 w-28 h-28 bg-gradient-to-br from-blue-500/10 to-transparent rounded-full blur-2xl" />
                            <div className="absolute top-1/2 -right-8 w-20 h-20 bg-gradient-to-l from-primary/10 to-transparent rounded-full blur-xl" />
                            <div className="absolute -bottom-8 left-1/3 w-24 h-24 bg-gradient-to-t from-cyan-500/8 to-transparent rounded-full blur-xl" />
                            {/* Flowing wave */}
                            <svg className="absolute inset-0 w-full h-full opacity-[0.04]" viewBox="0 0 200 200" preserveAspectRatio="none">
                                <path d="M0,100 Q50,80 100,100 T200,100" fill="none" stroke="#3b82f6" strokeWidth="1" />
                                <path d="M0,120 Q50,100 100,120 T200,120" fill="none" stroke="#22d3ee" strokeWidth="0.5" />
                            </svg>
                        </div>
                        {/* Illustration */}
                        <div className="flex-1 flex items-center justify-center py-6 relative z-10">
                            <div className="flex items-center gap-3">
                                <div className="size-10 rounded-xl bg-primary/20 flex items-center justify-center">
                                    <svg className="size-5 text-primary" fill="none" viewBox="0 0 24 24" stroke="currentColor" strokeWidth="2">
                                        <path strokeLinecap="round" strokeLinejoin="round" d="M15.75 5.25a3 3 0 013 3m3 0a6 6 0 01-7.029 5.912c-.563-.097-1.159.026-1.563.43L10.5 17.25H8.25v2.25H6v2.25H2.25v-2.818c0-.597.237-1.17.659-1.591l6.499-6.499c.404-.404.527-1 .43-1.563A6 6 0 1121.75 8.25z" />
                                    </svg>
                                </div>
                                <div className="size-10 rounded-xl bg-sky-500/20 flex items-center justify-center">
                                    <svg className="size-5 text-sky-400" fill="none" viewBox="0 0 24 24" stroke="currentColor" strokeWidth="2">
                                        <path strokeLinecap="round" strokeLinejoin="round" d="M15 10l4.553-2.276A1 1 0 0121 8.618v6.764a1 1 0 01-1.447.894L15 14M5 18h8a2 2 0 002-2V8a2 2 0 00-2-2H5a2 2 0 00-2 2v8a2 2 0 002 2z" />
                                    </svg>
                                </div>
                                <div className="size-10 rounded-xl bg-cyan-500/20 flex items-center justify-center">
                                    <svg className="size-5 text-cyan-400" fill="none" viewBox="0 0 24 24" stroke="currentColor" strokeWidth="2">
                                        <path strokeLinecap="round" strokeLinejoin="round" d="M9 17.25v1.007a3 3 0 01-.879 2.122L7.5 21h9l-.621-.621A3 3 0 0115 18.257V17.25m6-12V15a2.25 2.25 0 01-2.25 2.25H5.25A2.25 2.25 0 013 15V5.25m18 0A2.25 2.25 0 0018.75 3H5.25A2.25 2.25 0 003 5.25m18 0V12a2.25 2.25 0 01-2.25 2.25H5.25A2.25 2.25 0 013 12V5.25" />
                                    </svg>
                                </div>
                            </div>
                        </div>
                        {/* Text */}
                        <div className="relative z-10">
                            <h4 className="text-lg font-semibold text-white mb-2">Smart Pause</h4>
                            <p className="text-sm text-white/40 leading-relaxed">
                                Auto-pause during meetings, videos, and fullscreen apps.
                            </p>
                        </div>
                    </motion.div>

                    {/* Card 5: Customizable (spans 2 rows) */}
                    <motion.div
                        initial={{ opacity: 0, y: 20 }}
                        whileInView={{ opacity: 1, y: 0 }}
                        viewport={{ once: true }}
                        transition={{ delay: 0.2 }}
                        className="md:row-span-2 bg-[#111] rounded-2xl p-6 flex flex-col relative overflow-hidden"
                    >
                        {/* Background decorations */}
                        <div className="absolute inset-0 pointer-events-none overflow-hidden">
                            <div className="absolute inset-0 bg-[radial-gradient(ellipse_at_bottom_right,rgba(14,165,233,0.05)_0%,transparent_50%)]" />
                            <div className="absolute -top-16 -right-16 w-48 h-48 bg-gradient-to-bl from-sky-500/8 to-transparent rounded-full blur-3xl" />
                            <div className="absolute -bottom-12 -left-12 w-40 h-40 bg-gradient-to-tr from-primary/8 to-transparent rounded-full blur-2xl" />
                            {/* Horizontal stripes */}
                            <svg className="absolute inset-0 w-full h-full opacity-[0.03]" viewBox="0 0 200 400" preserveAspectRatio="none">
                                <line x1="0" y1="100" x2="200" y2="100" stroke="#38bdf8" strokeWidth="0.5" />
                                <line x1="0" y1="200" x2="200" y2="200" stroke="#3dff88" strokeWidth="0.5" />
                                <line x1="0" y1="300" x2="200" y2="300" stroke="#38bdf8" strokeWidth="0.5" />
                            </svg>
                        </div>
                        {/* Illustration - Settings sliders */}
                        <div className="flex-1 flex flex-col justify-center py-4 space-y-4 relative z-10">
                            <div className="space-y-1.5">
                                <div className="flex justify-between text-xs">
                                    <span className="text-white/30">Work interval</span>
                                    <span className="text-primary font-medium">20 min</span>
                                </div>
                                <div className="h-1.5 bg-white/5 rounded-full overflow-hidden">
                                    <motion.div
                                        initial={{ width: 0 }}
                                        whileInView={{ width: '65%' }}
                                        viewport={{ once: true }}
                                        transition={{ duration: 0.8, delay: 0.3 }}
                                        className="h-full bg-gradient-to-r from-primary to-primary/50 rounded-full"
                                    />
                                </div>
                            </div>
                            <div className="space-y-1.5">
                                <div className="flex justify-between text-xs">
                                    <span className="text-white/30">Break duration</span>
                                    <span className="text-primary font-medium">20 sec</span>
                                </div>
                                <div className="h-1.5 bg-white/5 rounded-full overflow-hidden">
                                    <motion.div
                                        initial={{ width: 0 }}
                                        whileInView={{ width: '30%' }}
                                        viewport={{ once: true }}
                                        transition={{ duration: 0.8, delay: 0.4 }}
                                        className="h-full bg-gradient-to-r from-primary to-primary/50 rounded-full"
                                    />
                                </div>
                            </div>
                            <div className="space-y-1.5">
                                <div className="flex justify-between text-xs">
                                    <span className="text-white/30">Notification sound</span>
                                    <span className="text-white/50 font-medium">Gentle</span>
                                </div>
                                <div className="h-1.5 bg-white/5 rounded-full overflow-hidden">
                                    <motion.div
                                        initial={{ width: 0 }}
                                        whileInView={{ width: '45%' }}
                                        viewport={{ once: true }}
                                        transition={{ duration: 0.8, delay: 0.5 }}
                                        className="h-full bg-white/20 rounded-full"
                                    />
                                </div>
                            </div>
                        </div>
                        {/* Text */}
                        <div className="relative z-10">
                            <h4 className="text-lg font-semibold text-white mb-2">Fully Customizable</h4>
                            <p className="text-sm text-white/40 leading-relaxed">
                                Fine-tune every aspect of your break schedule. Set intervals, durations, sounds, and notification styles.
                            </p>
                        </div>
                    </motion.div>

                    {/* Card 6: Menu Bar */}
                    <motion.div
                        initial={{ opacity: 0, y: 20 }}
                        whileInView={{ opacity: 1, y: 0 }}
                        viewport={{ once: true }}
                        transition={{ delay: 0.25 }}
                        className="bg-[#111] rounded-2xl p-6 flex flex-col relative overflow-hidden"
                    >
                        {/* Background decorations */}
                        <div className="absolute inset-0 pointer-events-none overflow-hidden">
                            <div className="absolute -top-8 -left-8 w-28 h-28 bg-gradient-to-br from-cyan-500/10 to-transparent rounded-full blur-2xl" />
                            <div className="absolute -bottom-6 -right-6 w-20 h-20 bg-gradient-to-tl from-teal-500/8 to-transparent rounded-full blur-xl" />
                            {/* Single accent line */}
                            <svg className="absolute inset-0 w-full h-full opacity-[0.05]" viewBox="0 0 200 200" preserveAspectRatio="none">
                                <line x1="180" y1="0" x2="180" y2="200" stroke="#22d3ee" strokeWidth="1" />
                            </svg>
                        </div>
                        {/* Illustration */}
                        <div className="flex-1 flex items-center justify-center py-4 relative z-10">
                            <div className="flex items-center gap-2 bg-white/5 rounded-lg px-3 py-1.5 border border-white/10">
                                <div className="size-4 rounded-full bg-primary/30 flex items-center justify-center">
                                    <div className="size-2 rounded-full bg-primary" />
                                </div>
                                <div className="h-3 w-12 bg-white/10 rounded" />
                            </div>
                        </div>
                        {/* Text */}
                        <div className="relative z-10">
                            <h4 className="text-lg font-semibold text-white mb-2">Menu Bar Native</h4>
                            <p className="text-sm text-white/40 leading-relaxed">
                                Lives quietly in your menu bar. Always accessible, never intrusive.
                            </p>
                        </div>
                    </motion.div>

                    {/* Card 7: Open Source */}
                    <motion.div
                        initial={{ opacity: 0, y: 20 }}
                        whileInView={{ opacity: 1, y: 0 }}
                        viewport={{ once: true }}
                        transition={{ delay: 0.3 }}
                        className="bg-[#111] rounded-2xl p-6 flex flex-col relative overflow-hidden"
                    >
                        {/* Background decorations */}
                        <div className="absolute inset-0 pointer-events-none overflow-hidden">
                            <div className="absolute -top-10 right-0 w-32 h-32 bg-gradient-to-bl from-white/5 to-transparent rounded-full blur-2xl" />
                            <div className="absolute -bottom-8 -left-8 w-28 h-28 bg-gradient-to-tr from-slate-400/8 to-transparent rounded-full blur-xl" />
                            {/* Corner accent */}
                            <svg className="absolute inset-0 w-full h-full opacity-[0.04]" viewBox="0 0 200 200" preserveAspectRatio="none">
                                <path d="M150,0 L200,0 L200,50" fill="none" stroke="#ffffff" strokeWidth="1" />
                                <path d="M0,150 L0,200 L50,200" fill="none" stroke="#ffffff" strokeWidth="1" />
                            </svg>
                        </div>
                        {/* Illustration */}
                        <div className="flex-1 flex items-center justify-center py-4 relative z-10">
                            <div className="size-14 rounded-2xl bg-white/5 border border-white/10 flex items-center justify-center">
                                <svg className="size-7 text-white/70" fill="currentColor" viewBox="0 0 24 24">
                                    <path d="M12 0c-6.626 0-12 5.373-12 12 0 5.302 3.438 9.8 8.207 11.387.599.111.793-.261.793-.577v-2.234c-3.338.726-4.033-1.416-4.033-1.416-.546-1.387-1.333-1.756-1.333-1.756-1.089-.745.083-.729.083-.729 1.205.084 1.839 1.237 1.839 1.237 1.07 1.834 2.807 1.304 3.492.997.107-.775.418-1.305.762-1.604-2.665-.305-5.467-1.334-5.467-5.931 0-1.311.469-2.381 1.236-3.221-.124-.303-.535-1.524.117-3.176 0 0 1.008-.322 3.301 1.23.957-.266 1.983-.399 3.003-.404 1.02.005 2.047.138 3.006.404 2.291-1.552 3.297-1.23 3.297-1.23.653 1.653.242 2.874.118 3.176.77.84 1.235 1.911 1.235 3.221 0 4.609-2.807 5.624-5.479 5.921.43.372.823 1.102.823 2.222v3.293c0 .319.192.694.801.576 4.765-1.589 8.199-6.086 8.199-11.386 0-6.627-5.373-12-12-12z" />
                                </svg>
                            </div>
                        </div>
                        {/* Text */}
                        <div className="relative z-10">
                            <h4 className="text-lg font-semibold text-white mb-2">Open Source</h4>
                            <p className="text-sm text-white/40 leading-relaxed">
                                Fully open source. Audit the code, contribute, or fork it.
                            </p>
                        </div>
                    </motion.div>

                </div>

            </div>
        </section>
    )
}
