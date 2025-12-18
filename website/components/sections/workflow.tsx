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
                        className="inline-flex items-center gap-2 rounded-full border border-sky-500/30 bg-sky-500/10 px-4 py-1.5 text-sm text-sky-400 mx-auto"
                    >
                        <span className="size-1.5 rounded-full bg-sky-400" />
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

                {/* Bento Grid */}
                <div className="grid grid-cols-1 md:grid-cols-3 gap-3">

                    {/* Card 1: Smart Pause - Hero Card (spans 2 columns) */}
                    <BentoCard className="md:col-span-2 p-6" delay={0} glowColor="rgba(61, 255, 136, 0.15)">
                        {/* Background decorations */}
                        <div className="absolute inset-0 pointer-events-none overflow-hidden">
                            <div className="absolute inset-0 bg-[radial-gradient(ellipse_at_center,rgba(61,255,136,0.06)_0%,transparent_60%)]" />
                            <div className="absolute -top-20 -left-20 w-60 h-60 bg-gradient-to-br from-primary/15 to-transparent rounded-full blur-3xl" />
                            <div className="absolute -bottom-10 -right-10 w-48 h-48 bg-gradient-to-tl from-cyan-500/10 to-transparent rounded-full blur-3xl" />
                            {/* Flowing lines */}
                            <svg className="absolute inset-0 w-full h-full opacity-[0.06]" viewBox="0 0 600 300" preserveAspectRatio="none">
                                <path d="M0,100 Q150,50 300,100 T600,100" fill="none" stroke="#3dff88" strokeWidth="1" />
                                <path d="M0,150 Q150,100 300,150 T600,150" fill="none" stroke="#22d3ee" strokeWidth="0.5" />
                                <path d="M0,200 Q150,150 300,200 T600,200" fill="none" stroke="#3dff88" strokeWidth="0.5" />
                            </svg>
                        </div>

                        <div className="relative z-10 flex flex-col md:flex-row items-center gap-8">
                            {/* Illustration */}
                            <div className="flex-shrink-0 relative">
                                <div className="relative">
                                    {/* Central brain/AI icon */}
                                    <motion.div
                                        initial={{ scale: 0.8, opacity: 0 }}
                                        whileInView={{ scale: 1, opacity: 1 }}
                                        viewport={{ once: true }}
                                        transition={{ delay: 0.2, type: "spring", stiffness: 200 }}
                                        className="size-24 rounded-3xl bg-gradient-to-br from-primary/30 to-emerald-600/20 border border-primary/30 flex items-center justify-center shadow-lg shadow-primary/20"
                                    >
                                        <svg className="size-12 text-primary" fill="none" viewBox="0 0 24 24" stroke="currentColor" strokeWidth="1.5">
                                            <path strokeLinecap="round" strokeLinejoin="round" d="M9.75 3.104v5.714a2.25 2.25 0 01-.659 1.591L5 14.5M9.75 3.104c-.251.023-.501.05-.75.082m.75-.082a24.301 24.301 0 014.5 0m0 0v5.714c0 .597.237 1.17.659 1.591L19.8 15.3M14.25 3.104c.251.023.501.05.75.082M19.8 15.3l-1.57.393A9.065 9.065 0 0112 15a9.065 9.065 0 00-6.23.693L5 14.5m14.8.8l1.402 1.402c1.232 1.232.65 3.318-1.067 3.611A48.309 48.309 0 0112 21c-2.773 0-5.491-.235-8.135-.687-1.718-.293-2.3-2.379-1.067-3.61L5 14.5" />
                                        </svg>
                                    </motion.div>

                                    {/* Orbiting indicators */}
                                    <motion.div
                                        initial={{ opacity: 0, scale: 0 }}
                                        whileInView={{ opacity: 1, scale: 1 }}
                                        viewport={{ once: true }}
                                        transition={{ delay: 0.4 }}
                                        className="absolute -top-2 -right-2 size-8 rounded-xl bg-sky-500/20 border border-sky-500/30 flex items-center justify-center"
                                    >
                                        <svg className="size-4 text-sky-400" fill="none" viewBox="0 0 24 24" stroke="currentColor" strokeWidth="2">
                                            <path strokeLinecap="round" strokeLinejoin="round" d="M15.75 5.25a3 3 0 013 3m3 0a6 6 0 01-7.029 5.912c-.563-.097-1.159.026-1.563.43L10.5 17.25H8.25v2.25H6v2.25H2.25v-2.818c0-.597.237-1.17.659-1.591l6.499-6.499c.404-.404.527-1 .43-1.563A6 6 0 1121.75 8.25z" />
                                        </svg>
                                    </motion.div>
                                    <motion.div
                                        initial={{ opacity: 0, scale: 0 }}
                                        whileInView={{ opacity: 1, scale: 1 }}
                                        viewport={{ once: true }}
                                        transition={{ delay: 0.5 }}
                                        className="absolute -bottom-2 -left-2 size-8 rounded-xl bg-purple-500/20 border border-purple-500/30 flex items-center justify-center"
                                    >
                                        <svg className="size-4 text-purple-400" fill="none" viewBox="0 0 24 24" stroke="currentColor" strokeWidth="2">
                                            <path strokeLinecap="round" strokeLinejoin="round" d="M2.036 12.322a1.012 1.012 0 010-.639C3.423 7.51 7.36 4.5 12 4.5c4.638 0 8.573 3.007 9.963 7.178.07.207.07.431 0 .639C20.577 16.49 16.64 19.5 12 19.5c-4.638 0-8.573-3.007-9.963-7.178z" />
                                            <path strokeLinecap="round" strokeLinejoin="round" d="M15 12a3 3 0 11-6 0 3 3 0 016 0z" />
                                        </svg>
                                    </motion.div>
                                </div>
                            </div>

                            {/* Text content */}
                            <div className="flex-1 text-center md:text-left">
                                <h3 className="text-2xl font-bold text-white mb-3">Smart Pause Technology</h3>
                                <p className="text-white/50 leading-relaxed mb-4">
                                    Librelook uses intelligent detection to understand when you're in the zone. It automatically pauses during meetings, video calls, gaming sessions, presentations, and screen recordings—then seamlessly resumes when you're ready.
                                </p>
                                <div className="flex flex-wrap gap-2 justify-center md:justify-start">
                                    <span className="px-3 py-1 rounded-full bg-primary/10 border border-primary/20 text-xs text-primary">Auto-detect</span>
                                    <span className="px-3 py-1 rounded-full bg-sky-500/10 border border-sky-500/20 text-xs text-sky-400">Zero config</span>
                                    <span className="px-3 py-1 rounded-full bg-purple-500/10 border border-purple-500/20 text-xs text-purple-400">Context-aware</span>
                                </div>
                            </div>
                        </div>
                    </BentoCard>

                    {/* Card 2: Absence Detection */}
                    <BentoCard className="p-6" delay={0.05} glowColor="rgba(168, 85, 247, 0.15)">
                        {/* Background decorations */}
                        <div className="absolute inset-0 pointer-events-none overflow-hidden">
                            <div className="absolute -top-10 -right-10 w-32 h-32 bg-gradient-to-bl from-purple-500/15 to-transparent rounded-full blur-2xl" />
                            <div className="absolute -bottom-8 -left-8 w-24 h-24 bg-gradient-to-tr from-violet-500/10 to-transparent rounded-full blur-xl" />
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
                                <div className="size-16 rounded-2xl bg-purple-500/20 border border-purple-500/30 flex items-center justify-center">
                                    <svg className="size-8 text-purple-400" fill="none" viewBox="0 0 24 24" stroke="currentColor" strokeWidth="1.5">
                                        <path strokeLinecap="round" strokeLinejoin="round" d="M15.75 6a3.75 3.75 0 11-7.5 0 3.75 3.75 0 017.5 0zM4.501 20.118a7.5 7.5 0 0114.998 0A17.933 17.933 0 0112 21.75c-2.676 0-5.216-.584-7.499-1.632z" />
                                    </svg>
                                </div>
                                {/* Away indicator */}
                                <motion.div
                                    initial={{ opacity: 0 }}
                                    whileInView={{ opacity: 1 }}
                                    viewport={{ once: true }}
                                    transition={{ delay: 0.4 }}
                                    className="absolute -top-1 -right-1 size-5 rounded-full bg-amber-500/30 border border-amber-500/50 flex items-center justify-center"
                                >
                                    <div className="size-2 rounded-full bg-amber-400" />
                                </motion.div>
                            </motion.div>
                        </div>

                        {/* Text */}
                        <div className="relative z-10">
                            <h4 className="text-lg font-semibold text-white mb-2">Absence Detection</h4>
                            <p className="text-sm text-white/40 leading-relaxed">
                                Pauses automatically when you step away. Resumes when you return.
                            </p>
                        </div>
                    </BentoCard>

                    {/* Card 3: Meetings & Calls */}
                    <BentoCard className="p-6" delay={0.1} glowColor="rgba(14, 165, 233, 0.15)">
                        {/* Background decorations */}
                        <div className="absolute inset-0 pointer-events-none overflow-hidden">
                            <div className="absolute -top-8 -left-8 w-28 h-28 bg-gradient-to-br from-sky-500/15 to-transparent rounded-full blur-2xl" />
                            <div className="absolute -bottom-6 -right-6 w-20 h-20 bg-gradient-to-tl from-blue-500/10 to-transparent rounded-full blur-xl" />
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
                                <div className="size-16 rounded-2xl bg-sky-500/20 border border-sky-500/30 flex items-center justify-center">
                                    <svg className="size-8 text-sky-400" fill="none" viewBox="0 0 24 24" stroke="currentColor" strokeWidth="1.5">
                                        <path strokeLinecap="round" strokeLinejoin="round" d="M15 10.5a3 3 0 11-6 0 3 3 0 016 0z" />
                                        <path strokeLinecap="round" strokeLinejoin="round" d="M19.5 10.5c0 7.142-7.5 11.25-7.5 11.25S4.5 17.642 4.5 10.5a7.5 7.5 0 1115 0z" />
                                    </svg>
                                </div>
                                {/* Call waves */}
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
                                Auto-pauses during Zoom, Meet, Teams, and FaceTime calls.
                            </p>
                        </div>
                    </BentoCard>

                    {/* Card 4: Screen Recording */}
                    <BentoCard className="p-6" delay={0.15} glowColor="rgba(239, 68, 68, 0.15)">
                        {/* Background decorations */}
                        <div className="absolute inset-0 pointer-events-none overflow-hidden">
                            <div className="absolute -top-10 right-0 w-28 h-28 bg-gradient-to-bl from-red-500/12 to-transparent rounded-full blur-2xl" />
                            <div className="absolute -bottom-8 -left-8 w-24 h-24 bg-gradient-to-tr from-rose-500/10 to-transparent rounded-full blur-xl" />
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
                                <div className="size-16 rounded-2xl bg-red-500/20 border border-red-500/30 flex items-center justify-center">
                                    <svg className="size-8 text-red-400" fill="none" viewBox="0 0 24 24" stroke="currentColor" strokeWidth="1.5">
                                        <path strokeLinecap="round" strokeLinejoin="round" d="m15.75 10.5 4.72-4.72a.75.75 0 0 1 1.28.53v11.38a.75.75 0 0 1-1.28.53l-4.72-4.72M4.5 18.75h9a2.25 2.25 0 0 0 2.25-2.25v-9a2.25 2.25 0 0 0-2.25-2.25h-9A2.25 2.25 0 0 0 2.25 7.5v9a2.25 2.25 0 0 0 2.25 2.25Z" />
                                    </svg>
                                </div>
                                {/* Recording indicator */}
                                <motion.div
                                    initial={{ opacity: 0 }}
                                    whileInView={{ opacity: 1 }}
                                    viewport={{ once: true }}
                                    transition={{ delay: 0.4 }}
                                    className="absolute -top-1 -right-1 size-5 rounded-full bg-red-500/40 border border-red-500/60 flex items-center justify-center"
                                >
                                    <motion.div
                                        animate={{ opacity: [1, 0.3, 1] }}
                                        transition={{ duration: 1, repeat: Infinity }}
                                        className="size-2 rounded-full bg-red-400"
                                    />
                                </motion.div>
                            </motion.div>
                        </div>

                        {/* Text */}
                        <div className="relative z-10">
                            <h4 className="text-lg font-semibold text-white mb-2">Screen Recording</h4>
                            <p className="text-sm text-white/40 leading-relaxed">
                                Detects when you're recording and stays quiet until done.
                            </p>
                        </div>
                    </BentoCard>

                    {/* Card 5: Deep Focus */}
                    <BentoCard className="p-6" delay={0.2} glowColor="rgba(34, 211, 238, 0.15)">
                        {/* Background decorations */}
                        <div className="absolute inset-0 pointer-events-none overflow-hidden">
                            <div className="absolute -top-8 left-1/2 -translate-x-1/2 w-36 h-20 bg-gradient-to-b from-cyan-500/12 to-transparent rounded-full blur-2xl" />
                            <div className="absolute -bottom-6 -right-6 w-20 h-20 bg-gradient-to-tl from-teal-500/10 to-transparent rounded-full blur-xl" />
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
                                <div className="size-16 rounded-2xl bg-cyan-500/20 border border-cyan-500/30 flex items-center justify-center">
                                    <svg className="size-8 text-cyan-400" fill="none" viewBox="0 0 24 24" stroke="currentColor" strokeWidth="1.5">
                                        <path strokeLinecap="round" strokeLinejoin="round" d="M9 17.25v1.007a3 3 0 01-.879 2.122L7.5 21h9l-.621-.621A3 3 0 0115 18.257V17.25m6-12V15a2.25 2.25 0 01-2.25 2.25H5.25A2.25 2.25 0 013 15V5.25m18 0A2.25 2.25 0 0018.75 3H5.25A2.25 2.25 0 003 5.25m18 0V12a2.25 2.25 0 01-2.25 2.25H5.25A2.25 2.25 0 013 12V5.25" />
                                    </svg>
                                </div>
                                {/* Focus ring */}
                                <motion.div
                                    initial={{ opacity: 0, scale: 0.5 }}
                                    whileInView={{ opacity: 1, scale: 1 }}
                                    viewport={{ once: true }}
                                    transition={{ delay: 0.4 }}
                                    className="absolute -inset-3 rounded-3xl border border-cyan-500/20"
                                />
                            </motion.div>
                        </div>

                        {/* Text */}
                        <div className="relative z-10">
                            <h4 className="text-lg font-semibold text-white mb-2">Deep Focus Apps</h4>
                            <p className="text-sm text-white/40 leading-relaxed">
                                Pauses when using focus apps like IDEs, Notion, or Figma.
                            </p>
                        </div>
                    </BentoCard>

                    {/* Card 6: Fullscreen Mode (spans 2 columns) */}
                    <BentoCard className="md:col-span-2 p-6" delay={0.25} glowColor="rgba(249, 115, 22, 0.12)">
                        {/* Background decorations */}
                        <div className="absolute inset-0 pointer-events-none overflow-hidden">
                            <div className="absolute -top-16 -right-16 w-48 h-48 bg-gradient-to-bl from-orange-500/10 to-transparent rounded-full blur-3xl" />
                            <div className="absolute -bottom-12 -left-12 w-40 h-40 bg-gradient-to-tr from-amber-500/8 to-transparent rounded-full blur-2xl" />
                            {/* Diagonal lines */}
                            <svg className="absolute inset-0 w-full h-full opacity-[0.04]" viewBox="0 0 600 200" preserveAspectRatio="none">
                                <line x1="0" y1="200" x2="200" y2="0" stroke="#f97316" strokeWidth="0.5" />
                                <line x1="100" y1="200" x2="300" y2="0" stroke="#f97316" strokeWidth="0.3" />
                                <line x1="400" y1="200" x2="600" y2="0" stroke="#fbbf24" strokeWidth="0.5" />
                            </svg>
                        </div>

                        <div className="relative z-10 flex flex-col md:flex-row items-center gap-6">
                            {/* Illustration - Fullscreen with gaming icons */}
                            <div className="flex items-center gap-4">
                                <motion.div
                                    initial={{ scale: 0.8, opacity: 0 }}
                                    whileInView={{ scale: 1, opacity: 1 }}
                                    viewport={{ once: true }}
                                    transition={{ delay: 0.3 }}
                                    className="size-14 rounded-2xl bg-orange-500/20 border border-orange-500/30 flex items-center justify-center"
                                >
                                    <svg className="size-7 text-orange-400" fill="none" viewBox="0 0 24 24" stroke="currentColor" strokeWidth="1.5">
                                        <path strokeLinecap="round" strokeLinejoin="round" d="M3.75 3.75v4.5m0-4.5h4.5m-4.5 0L9 9M3.75 20.25v-4.5m0 4.5h4.5m-4.5 0L9 15M20.25 3.75h-4.5m4.5 0v4.5m0-4.5L15 9m5.25 11.25h-4.5m4.5 0v-4.5m0 4.5L15 15" />
                                    </svg>
                                </motion.div>
                                <motion.div
                                    initial={{ scale: 0.8, opacity: 0 }}
                                    whileInView={{ scale: 1, opacity: 1 }}
                                    viewport={{ once: true }}
                                    transition={{ delay: 0.4 }}
                                    className="size-14 rounded-2xl bg-violet-500/20 border border-violet-500/30 flex items-center justify-center"
                                >
                                    <svg className="size-7 text-violet-400" fill="none" viewBox="0 0 24 24" stroke="currentColor" strokeWidth="1.5">
                                        <path strokeLinecap="round" strokeLinejoin="round" d="M14.25 6.087c0-.355.186-.676.401-.959.221-.29.349-.634.349-1.003 0-1.036-1.007-1.875-2.25-1.875s-2.25.84-2.25 1.875c0 .369.128.713.349 1.003.215.283.401.604.401.959v0a.64.64 0 01-.657.643 48.39 48.39 0 01-4.163-.3c.186 1.613.293 3.25.315 4.907a.656.656 0 01-.658.663v0c-.355 0-.676-.186-.959-.401a1.647 1.647 0 00-1.003-.349c-1.036 0-1.875 1.007-1.875 2.25s.84 2.25 1.875 2.25c.369 0 .713-.128 1.003-.349.283-.215.604-.401.959-.401v0c.31 0 .555.26.532.57a48.039 48.039 0 01-.642 5.056c1.518.19 3.058.309 4.616.354a.64.64 0 00.657-.643v0c0-.355-.186-.676-.401-.959a1.647 1.647 0 01-.349-1.003c0-1.035 1.008-1.875 2.25-1.875 1.243 0 2.25.84 2.25 1.875 0 .369-.128.713-.349 1.003-.215.283-.4.604-.4.959v0c0 .333.277.599.61.58a48.1 48.1 0 005.427-.63 48.05 48.05 0 00.582-4.717.532.532 0 00-.533-.57v0c-.355 0-.676.186-.959.401-.29.221-.634.349-1.003.349-1.035 0-1.875-1.007-1.875-2.25s.84-2.25 1.875-2.25c.37 0 .713.128 1.003.349.283.215.604.401.96.401v0a.656.656 0 00.658-.663 48.422 48.422 0 00-.37-5.36c-1.886.342-3.81.574-5.766.689a.578.578 0 01-.61-.58v0z" />
                                    </svg>
                                </motion.div>
                                <motion.div
                                    initial={{ scale: 0.8, opacity: 0 }}
                                    whileInView={{ scale: 1, opacity: 1 }}
                                    viewport={{ once: true }}
                                    transition={{ delay: 0.5 }}
                                    className="size-14 rounded-2xl bg-pink-500/20 border border-pink-500/30 flex items-center justify-center"
                                >
                                    <svg className="size-7 text-pink-400" fill="none" viewBox="0 0 24 24" stroke="currentColor" strokeWidth="1.5">
                                        <path strokeLinecap="round" strokeLinejoin="round" d="M3.375 19.5h17.25m-17.25 0a1.125 1.125 0 01-1.125-1.125M3.375 19.5h1.5C5.496 19.5 6 18.996 6 18.375m-3.75 0V5.625m0 12.75v-1.5c0-.621.504-1.125 1.125-1.125m18.375 2.625V5.625m0 12.75c0 .621-.504 1.125-1.125 1.125m1.125-1.125v-1.5c0-.621-.504-1.125-1.125-1.125m0 3.75h-1.5A1.125 1.125 0 0118 18.375M20.625 4.5H3.375m17.25 0c.621 0 1.125.504 1.125 1.125M20.625 4.5h-1.5C18.504 4.5 18 5.004 18 5.625m3.75 0v1.5c0 .621-.504 1.125-1.125 1.125M3.375 4.5c-.621 0-1.125.504-1.125 1.125M3.375 4.5h1.5C5.496 4.5 6 5.004 6 5.625m-3.75 0v1.5c0 .621.504 1.125 1.125 1.125m0 0h1.5m-1.5 0c-.621 0-1.125.504-1.125 1.125v1.5c0 .621.504 1.125 1.125 1.125m1.5-3.75C5.496 8.25 6 7.746 6 7.125v-1.5M4.875 8.25C5.496 8.25 6 8.754 6 9.375v1.5m0-5.25v5.25m0-5.25C6 5.004 6.504 4.5 7.125 4.5h9.75c.621 0 1.125.504 1.125 1.125m1.125 2.625h1.5m-1.5 0A1.125 1.125 0 0118 7.125v-1.5m1.125 2.625c-.621 0-1.125.504-1.125 1.125v1.5m2.625-2.625c.621 0 1.125.504 1.125 1.125v1.5c0 .621-.504 1.125-1.125 1.125M18 5.625v5.25M7.125 12h9.75m-9.75 0A1.125 1.125 0 016 10.875M7.125 12C6.504 12 6 12.504 6 13.125m0-2.25C6 11.496 5.496 12 4.875 12M18 10.875c0 .621-.504 1.125-1.125 1.125M18 10.875c0 .621.504 1.125 1.125 1.125m-2.25 0c.621 0 1.125.504 1.125 1.125m-12 5.25v-5.25m0 5.25c0 .621.504 1.125 1.125 1.125h9.75c.621 0 1.125-.504 1.125-1.125m-12 0v-1.5c0-.621-.504-1.125-1.125-1.125M18 18.375v-5.25m0 5.25v-1.5c0-.621.504-1.125 1.125-1.125M18 13.125v1.5c0 .621.504 1.125 1.125 1.125M18 13.125c0-.621.504-1.125 1.125-1.125M6 13.125v1.5c0 .621-.504 1.125-1.125 1.125M6 13.125C6 12.504 5.496 12 4.875 12m-1.5 0h1.5m-1.5 0c-.621 0-1.125.504-1.125 1.125v1.5c0 .621.504 1.125 1.125 1.125M19.125 12h1.5m0 0c.621 0 1.125.504 1.125 1.125v1.5c0 .621-.504 1.125-1.125 1.125m-17.25 0h1.5m14.25 0h1.5" />
                                    </svg>
                                </motion.div>
                            </div>

                            {/* Text content */}
                            <div className="flex-1 text-center md:text-left">
                                <h4 className="text-xl font-bold text-white mb-2">Fullscreen & Gaming Mode</h4>
                                <p className="text-sm text-white/50 leading-relaxed">
                                    Never get interrupted during games, movies, or presentations. Librelook detects fullscreen apps and waits until you exit before resuming break reminders.
                                </p>
                            </div>
                        </div>
                    </BentoCard>

                </div>

            </div>
        </section>
    )
}
