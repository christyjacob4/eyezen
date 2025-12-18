"use client"

import { motion, useMotionTemplate, useMotionValue } from "framer-motion"
import { cn } from "@/lib/utils"

// Bento Card with mouse-following glow
function BentoCard({
    children,
    className = "",
    glowColor = "rgba(61, 255, 136, 0.12)",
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
            transition={{ delay, duration: 0.5 }}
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

export function Workflow() {
    return (
        <section className="py-24 px-4">
            <div className="max-w-6xl mx-auto space-y-12">

                {/* Header */}
                <div className="text-center space-y-4">
                    <motion.div
                        initial={{ opacity: 0, y: 10 }}
                        whileInView={{ opacity: 1, y: 0 }}
                        viewport={{ once: true }}
                        className="inline-flex items-center gap-2 rounded-full border border-primary/30 bg-primary/10 px-4 py-1.5 text-sm text-primary mx-auto"
                    >
                        <span className="size-1.5 rounded-full bg-primary" />
                        Smart Detection
                    </motion.div>
                    <motion.h2
                        initial={{ opacity: 0, y: 10 }}
                        whileInView={{ opacity: 1, y: 0 }}
                        viewport={{ once: true }}
                        transition={{ delay: 0.1 }}
                        className="text-3xl md:text-5xl font-bold"
                    >
                        Fits your workflow <span className="text-primary">like a glove</span>
                    </motion.h2>
                    <motion.p
                        initial={{ opacity: 0, y: 10 }}
                        whileInView={{ opacity: 1, y: 0 }}
                        viewport={{ once: true }}
                        transition={{ delay: 0.2 }}
                        className="text-muted-foreground text-lg max-w-2xl mx-auto"
                    >
                        Intelligently pauses when you're busy and resumes when you're ready. No interruptions, no hassle.
                    </motion.p>
                </div>

                {/* Bento Grid - Symmetric 3x2 layout */}
                <div className="grid grid-cols-1 md:grid-cols-3 gap-4">

                    {/* Card 1: Auto Pause */}
                    <BentoCard className="p-6" delay={0} glowColor="rgba(61, 255, 136, 0.15)">
                        {/* Background decorations */}
                        <div className="absolute inset-0 pointer-events-none overflow-hidden">
                            <div className="absolute -top-10 -left-10 w-32 h-32 bg-gradient-to-br from-primary/15 to-transparent rounded-full blur-2xl" />
                            <div className="absolute -bottom-8 -right-8 w-24 h-24 bg-gradient-to-tl from-emerald-500/10 to-transparent rounded-full blur-xl" />
                        </div>

                        {/* Illustration */}
                        <div className="relative z-10 flex items-center justify-center py-6">
                            <motion.div
                                initial={{ scale: 0.8, opacity: 0 }}
                                whileInView={{ scale: 1, opacity: 1 }}
                                viewport={{ once: true }}
                                transition={{ delay: 0.2 }}
                                className="relative"
                            >
                                <div className="size-16 rounded-2xl bg-primary/20 border border-primary/30 flex items-center justify-center">
                                    <svg className="size-8 text-primary" fill="none" viewBox="0 0 24 24" stroke="currentColor" strokeWidth="1.5">
                                        <path strokeLinecap="round" strokeLinejoin="round" d="M15.75 5.25a3 3 0 013 3m3 0a6 6 0 01-7.029 5.912c-.563-.097-1.159.026-1.563.43L10.5 17.25H8.25v2.25H6v2.25H2.25v-2.818c0-.597.237-1.17.659-1.591l6.499-6.499c.404-.404.527-1 .43-1.563A6 6 0 1121.75 8.25z" />
                                    </svg>
                                </div>
                                <motion.div
                                    initial={{ opacity: 0 }}
                                    whileInView={{ opacity: 1 }}
                                    viewport={{ once: true }}
                                    transition={{ delay: 0.4 }}
                                    className="absolute -top-1 -right-1 size-5 rounded-full bg-primary/30 border border-primary/50 flex items-center justify-center"
                                >
                                    <div className="size-2 rounded-full bg-primary" />
                                </motion.div>
                            </motion.div>
                        </div>

                        {/* Text */}
                        <div className="relative z-10">
                            <h4 className="text-lg font-semibold text-white mb-2">Auto Pause</h4>
                            <p className="text-sm text-white/40 leading-relaxed">
                                Detects when you're busy and pauses automatically. Resumes when you're free.
                            </p>
                        </div>
                    </BentoCard>

                    {/* Card 2: Meetings & Calls */}
                    <BentoCard className="p-6" delay={0.05} glowColor="rgba(61, 255, 136, 0.12)">
                        {/* Background decorations */}
                        <div className="absolute inset-0 pointer-events-none overflow-hidden">
                            <div className="absolute -top-8 -left-8 w-28 h-28 bg-gradient-to-br from-emerald-500/15 to-transparent rounded-full blur-2xl" />
                            <div className="absolute -bottom-6 -right-6 w-20 h-20 bg-gradient-to-tl from-primary/10 to-transparent rounded-full blur-xl" />
                        </div>

                        {/* Illustration */}
                        <div className="relative z-10 flex items-center justify-center py-6">
                            <motion.div
                                initial={{ scale: 0.8, opacity: 0 }}
                                whileInView={{ scale: 1, opacity: 1 }}
                                viewport={{ once: true }}
                                transition={{ delay: 0.2 }}
                                className="relative"
                            >
                                <div className="size-16 rounded-2xl bg-emerald-500/20 border border-emerald-500/30 flex items-center justify-center">
                                    <svg className="size-8 text-emerald-400" fill="none" viewBox="0 0 24 24" stroke="currentColor" strokeWidth="1.5">
                                        <path strokeLinecap="round" strokeLinejoin="round" d="M2.25 6.75c0 8.284 6.716 15 15 15h2.25a2.25 2.25 0 002.25-2.25v-1.372c0-.516-.351-.966-.852-1.091l-4.423-1.106c-.44-.11-.902.055-1.173.417l-.97 1.293c-.282.376-.769.542-1.21.38a12.035 12.035 0 01-7.143-7.143c-.162-.441.004-.928.38-1.21l1.293-.97c.363-.271.527-.734.417-1.173L6.963 3.102a1.125 1.125 0 00-1.091-.852H4.5A2.25 2.25 0 002.25 4.5v2.25z" />
                                    </svg>
                                </div>
                                <motion.div
                                    initial={{ opacity: 0, scale: 0.8 }}
                                    whileInView={{ opacity: 1, scale: 1 }}
                                    viewport={{ once: true }}
                                    transition={{ delay: 0.4 }}
                                    className="absolute -top-1 -right-1 size-5 rounded-full bg-green-500/30 border border-green-500/50 flex items-center justify-center"
                                >
                                    <motion.div
                                        animate={{ scale: [1, 1.2, 1], opacity: [1, 0.5, 1] }}
                                        transition={{ duration: 1.5, repeat: Infinity }}
                                        className="size-2 rounded-full bg-green-400"
                                    />
                                </motion.div>
                            </motion.div>
                        </div>

                        {/* Text */}
                        <div className="relative z-10">
                            <h4 className="text-lg font-semibold text-white mb-2">Meetings & Calls</h4>
                            <p className="text-sm text-white/40 leading-relaxed">
                                Pauses during Zoom, Meet, Teams, and FaceTime calls.
                            </p>
                        </div>
                    </BentoCard>

                    {/* Card 3: Fullscreen & Gaming */}
                    <BentoCard className="p-6" delay={0.1} glowColor="rgba(61, 255, 136, 0.12)">
                        {/* Background decorations */}
                        <div className="absolute inset-0 pointer-events-none overflow-hidden">
                            <div className="absolute -top-10 -right-10 w-32 h-32 bg-gradient-to-bl from-teal-500/12 to-transparent rounded-full blur-2xl" />
                            <div className="absolute -bottom-8 -left-8 w-24 h-24 bg-gradient-to-tr from-primary/10 to-transparent rounded-full blur-xl" />
                        </div>

                        {/* Illustration */}
                        <div className="relative z-10 flex items-center justify-center py-6">
                            <motion.div
                                initial={{ scale: 0.8, opacity: 0 }}
                                whileInView={{ scale: 1, opacity: 1 }}
                                viewport={{ once: true }}
                                transition={{ delay: 0.2 }}
                                className="relative"
                            >
                                <div className="size-16 rounded-2xl bg-teal-500/20 border border-teal-500/30 flex items-center justify-center">
                                    <svg className="size-8 text-teal-400" fill="none" viewBox="0 0 24 24" stroke="currentColor" strokeWidth="1.5">
                                        <path strokeLinecap="round" strokeLinejoin="round" d="M3.75 3.75v4.5m0-4.5h4.5m-4.5 0L9 9M3.75 20.25v-4.5m0 4.5h4.5m-4.5 0L9 15M20.25 3.75h-4.5m4.5 0v4.5m0-4.5L15 9m5.25 11.25h-4.5m4.5 0v-4.5m0 4.5L15 15" />
                                    </svg>
                                </div>
                            </motion.div>
                        </div>

                        {/* Text */}
                        <div className="relative z-10">
                            <h4 className="text-lg font-semibold text-white mb-2">Fullscreen & Gaming</h4>
                            <p className="text-sm text-white/40 leading-relaxed">
                                No interruptions during games, movies, or presentations.
                            </p>
                        </div>
                    </BentoCard>

                    {/* Card 4: Screen Recording */}
                    <BentoCard className="p-6" delay={0.15} glowColor="rgba(61, 255, 136, 0.12)">
                        {/* Background decorations */}
                        <div className="absolute inset-0 pointer-events-none overflow-hidden">
                            <div className="absolute -top-10 right-0 w-28 h-28 bg-gradient-to-bl from-primary/12 to-transparent rounded-full blur-2xl" />
                            <div className="absolute -bottom-8 -left-8 w-24 h-24 bg-gradient-to-tr from-emerald-500/10 to-transparent rounded-full blur-xl" />
                        </div>

                        {/* Illustration */}
                        <div className="relative z-10 flex items-center justify-center py-6">
                            <motion.div
                                initial={{ scale: 0.8, opacity: 0 }}
                                whileInView={{ scale: 1, opacity: 1 }}
                                viewport={{ once: true }}
                                transition={{ delay: 0.2 }}
                                className="relative"
                            >
                                <div className="size-16 rounded-2xl bg-primary/20 border border-primary/30 flex items-center justify-center">
                                    <svg className="size-8 text-primary" fill="none" viewBox="0 0 24 24" stroke="currentColor" strokeWidth="1.5">
                                        <path strokeLinecap="round" strokeLinejoin="round" d="m15.75 10.5 4.72-4.72a.75.75 0 0 1 1.28.53v11.38a.75.75 0 0 1-1.28.53l-4.72-4.72M4.5 18.75h9a2.25 2.25 0 0 0 2.25-2.25v-9a2.25 2.25 0 0 0-2.25-2.25h-9A2.25 2.25 0 0 0 2.25 7.5v9a2.25 2.25 0 0 0 2.25 2.25Z" />
                                    </svg>
                                </div>
                                {/* Recording indicator */}
                                <motion.div
                                    initial={{ opacity: 0 }}
                                    whileInView={{ opacity: 1 }}
                                    viewport={{ once: true }}
                                    transition={{ delay: 0.4 }}
                                    className="absolute -top-1 -right-1 size-5 rounded-full bg-primary/40 border border-primary/60 flex items-center justify-center"
                                >
                                    <motion.div
                                        animate={{ opacity: [1, 0.3, 1] }}
                                        transition={{ duration: 1, repeat: Infinity }}
                                        className="size-2 rounded-full bg-primary"
                                    />
                                </motion.div>
                            </motion.div>
                        </div>

                        {/* Text */}
                        <div className="relative z-10">
                            <h4 className="text-lg font-semibold text-white mb-2">Screen Recording</h4>
                            <p className="text-sm text-white/40 leading-relaxed">
                                Stays quiet while you're recording your screen.
                            </p>
                        </div>
                    </BentoCard>

                    {/* Card 5: Absence Detection */}
                    <BentoCard className="p-6" delay={0.2} glowColor="rgba(61, 255, 136, 0.12)">
                        {/* Background decorations */}
                        <div className="absolute inset-0 pointer-events-none overflow-hidden">
                            <div className="absolute -top-10 -right-10 w-32 h-32 bg-gradient-to-bl from-emerald-500/15 to-transparent rounded-full blur-2xl" />
                            <div className="absolute -bottom-8 -left-8 w-24 h-24 bg-gradient-to-tr from-teal-500/10 to-transparent rounded-full blur-xl" />
                        </div>

                        {/* Illustration */}
                        <div className="relative z-10 flex items-center justify-center py-6">
                            <motion.div
                                initial={{ scale: 0.8, opacity: 0 }}
                                whileInView={{ scale: 1, opacity: 1 }}
                                viewport={{ once: true }}
                                transition={{ delay: 0.2 }}
                                className="relative"
                            >
                                <div className="size-16 rounded-2xl bg-emerald-500/20 border border-emerald-500/30 flex items-center justify-center">
                                    <svg className="size-8 text-emerald-400" fill="none" viewBox="0 0 24 24" stroke="currentColor" strokeWidth="1.5">
                                        <path strokeLinecap="round" strokeLinejoin="round" d="M15.75 6a3.75 3.75 0 11-7.5 0 3.75 3.75 0 017.5 0zM4.501 20.118a7.5 7.5 0 0114.998 0A17.933 17.933 0 0112 21.75c-2.676 0-5.216-.584-7.499-1.632z" />
                                    </svg>
                                </div>
                                {/* Away indicator */}
                                <motion.div
                                    initial={{ opacity: 0 }}
                                    whileInView={{ opacity: 1 }}
                                    viewport={{ once: true }}
                                    transition={{ delay: 0.4 }}
                                    className="absolute -top-1 -right-1 size-5 rounded-full bg-primary/30 border border-primary/50 flex items-center justify-center"
                                >
                                    <div className="size-2 rounded-full bg-primary" />
                                </motion.div>
                            </motion.div>
                        </div>

                        {/* Text */}
                        <div className="relative z-10">
                            <h4 className="text-lg font-semibold text-white mb-2">Absence Detection</h4>
                            <p className="text-sm text-white/40 leading-relaxed">
                                Pauses when you step away and resumes when you return.
                            </p>
                        </div>
                    </BentoCard>

                    {/* Card 6: Custom Schedule */}
                    <BentoCard className="p-6" delay={0.25} glowColor="rgba(61, 255, 136, 0.12)">
                        {/* Background decorations */}
                        <div className="absolute inset-0 pointer-events-none overflow-hidden">
                            <div className="absolute -top-8 left-1/2 -translate-x-1/2 w-36 h-20 bg-gradient-to-b from-primary/12 to-transparent rounded-full blur-2xl" />
                            <div className="absolute -bottom-6 -right-6 w-20 h-20 bg-gradient-to-tl from-emerald-500/10 to-transparent rounded-full blur-xl" />
                        </div>

                        {/* Illustration */}
                        <div className="relative z-10 flex items-center justify-center py-6">
                            <motion.div
                                initial={{ scale: 0.8, opacity: 0 }}
                                whileInView={{ scale: 1, opacity: 1 }}
                                viewport={{ once: true }}
                                transition={{ delay: 0.2 }}
                                className="relative"
                            >
                                <div className="size-16 rounded-2xl bg-primary/20 border border-primary/30 flex items-center justify-center">
                                    <svg className="size-8 text-primary" fill="none" viewBox="0 0 24 24" stroke="currentColor" strokeWidth="1.5">
                                        <path strokeLinecap="round" strokeLinejoin="round" d="M12 6v6h4.5m4.5 0a9 9 0 11-18 0 9 9 0 0118 0z" />
                                    </svg>
                                </div>
                            </motion.div>
                        </div>

                        {/* Text */}
                        <div className="relative z-10">
                            <h4 className="text-lg font-semibold text-white mb-2">Custom Schedule</h4>
                            <p className="text-sm text-white/40 leading-relaxed">
                                Set your own work and break intervals or use the 20-20-20 rule.
                            </p>
                        </div>
                    </BentoCard>

                </div>

            </div>
        </section>
    )
}
