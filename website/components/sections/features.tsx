"use client"

import { motion, useMotionTemplate, useMotionValue } from "framer-motion"
import { EyeOff, Clock, PauseCircle, ShieldCheck, Zap, MousePointer2 } from "lucide-react"
import { cn } from "@/lib/utils"

function SpotlightCard({ children, className = "" }: { children: React.ReactNode, className?: string }) {
    const mouseX = useMotionValue(0)
    const mouseY = useMotionValue(0)

    function handleMouseMove({ currentTarget, clientX, clientY }: React.MouseEvent) {
        const { left, top } = currentTarget.getBoundingClientRect()
        mouseX.set(clientX - left)
        mouseY.set(clientY - top)
    }

    return (
        <div
            className={cn(
                "group relative border border-white/10 bg-white/5 overflow-hidden rounded-xl",
                className
            )}
            onMouseMove={handleMouseMove}
        >
            <motion.div
                className="pointer-events-none absolute -inset-px rounded-xl opacity-0 transition duration-300 group-hover:opacity-100"
                style={{
                    background: useMotionTemplate`
            radial-gradient(
              650px circle at ${mouseX}px ${mouseY}px,
              rgba(61, 255, 136, 0.15),
              transparent 80%
            )
          `,
                }}
            />
            <div className="relative h-full">{children}</div>
        </div>
    )
}

export function Features() {
    return (
        <section id="features" className="py-32 px-4 relative">
            <div className="max-w-6xl mx-auto space-y-16">

                <div className="text-center space-y-4">
                    <h2 className="text-3xl md:text-5xl font-bold">Don’t fight your habits. <br /><span className="text-primary">Shape them.</span></h2>
                    <p className="text-muted-foreground text-xl max-w-2xl mx-auto">Librelook fits into your workflow with gentle, customizable nudges.</p>
                </div>

                <div className="grid grid-cols-1 md:grid-cols-3 gap-4">
                    {/* Feature 1: Mindful Breaks (Large Span) */}
                    <SpotlightCard className="md:col-span-2 p-8">
                        <div className="flex flex-col h-full justify-between gap-8">
                            <div className="space-y-2">
                                <div className="size-10 rounded-lg bg-blue-500/20 flex items-center justify-center mb-4">
                                    <Clock className="text-blue-400 size-5" />
                                </div>
                                <h3 className="text-2xl font-bold">Mindful Breaks</h3>
                                <p className="text-muted-foreground max-w-sm">
                                    Set classic 20-20-20 rules or customize your own rhythm with micro-breaks and long rests.
                                </p>
                            </div>
                            {/* Visual: Timeline */}
                            <div className="w-full h-24 rounded-lg bg-black/20 border border-white/5 relative overflow-hidden flex items-center px-4 gap-2">
                                <div className="h-2 flex-1 rounded-full bg-white/5 overflow-hidden flex items-center">
                                    <div className="h-full w-[30%] bg-primary/20" />
                                    <div className="h-4 w-1 bg-primary rounded-full mx-1 shadow-[0_0_10px_theme(colors.primary.DEFAULT)]" />
                                    <div className="h-full w-[40%] bg-primary/5" />
                                    <div className="h-4 w-1 bg-primary rounded-full mx-1" />
                                    <div className="h-full w-[20%] bg-primary/20" />
                                </div>
                                <div className="absolute top-2 right-4 text-xs font-mono text-primary/50">Next break: 12m</div>
                            </div>
                        </div>
                    </SpotlightCard>

                    {/* Feature 2: Heads-Up (Tall) */}
                    <SpotlightCard className="md:row-span-2 p-8">
                        <div className="flex flex-col h-full gap-8">
                            <div className="space-y-2">
                                <div className="size-10 rounded-lg bg-green-500/20 flex items-center justify-center mb-4">
                                    <EyeOff className="text-green-400 size-5" />
                                </div>
                                <h3 className="text-2xl font-bold">Heads-Up Display</h3>
                                <p className="text-muted-foreground">
                                    A gentle pre-break warning so you’re never surprised.
                                </p>
                            </div>
                            {/* Visual: Notification Bubble */}
                            <div className="flex-1 flex items-center justify-center relative">
                                <div className="absolute inset-0 bg-gradient-to-b from-transparent to-black/20 pointer-events-none" />
                                <div className="relative w-full aspect-square rounded-2xl bg-white/5 border border-white/10 flex items-center justify-center">
                                    <div className="absolute top-8 left-1/2 -translate-x-1/2 px-4 py-2 rounded-full bg-black/80 border border-white/10 backdrop-blur-xl flex items-center gap-3 shadow-2xl">
                                        <div className="size-2 rounded-full bg-primary animate-pulse" />
                                        <span className="text-xs font-medium text-white">Break in 30s</span>
                                    </div>
                                    <MousePointer2 className="absolute bottom-10 right-10 text-white/20 size-6" />
                                </div>
                            </div>
                        </div>
                    </SpotlightCard>

                    {/* Feature 3: Smart Pause */}
                    <SpotlightCard className="p-8">
                        <div className="flex flex-col h-full justify-between gap-8">
                            <div className="space-y-2">
                                <div className="size-10 rounded-lg bg-purple-500/20 flex items-center justify-center mb-4">
                                    <PauseCircle className="text-purple-400 size-5" />
                                </div>
                                <h3 className="text-xl font-bold">Smart Pause</h3>
                                <p className="text-muted-foreground text-sm">
                                    Auto-pauses during Zoom calls & movies.
                                </p>
                            </div>
                            {/* Visual: Player */}
                            <div className="w-full h-16 rounded-lg bg-white/5 border border-white/5 flex items-center px-4 gap-3">
                                <div className="size-8 rounded bg-white/10 flex items-center justify-center">
                                    <div className="size-3 bg-white/50 rounded-sm" />
                                </div>
                                <div className="flex-1 space-y-1">
                                    <div className="h-1.5 w-1/2 bg-white/20 rounded-full" />
                                    <div className="h-1.5 w-1/3 bg-white/10 rounded-full" />
                                </div>
                                <div className="text-[10px] font-mono text-primary bg-primary/10 px-1.5 py-0.5 rounded">PAUSED</div>
                            </div>
                        </div>
                    </SpotlightCard>

                    {/* Feature 4: Privacy First */}
                    <SpotlightCard className="p-8">
                        <div className="flex flex-col h-full justify-between gap-8">
                            <div className="space-y-2">
                                <div className="size-10 rounded-lg bg-orange-500/20 flex items-center justify-center mb-4">
                                    <ShieldCheck className="text-orange-400 size-5" />
                                </div>
                                <h3 className="text-xl font-bold">100% Offline</h3>
                                <p className="text-muted-foreground text-sm">
                                    No analytics. No tracking. Open source.
                                </p>
                            </div>
                            <div className="flex items-center gap-2 text-xs font-mono text-muted-foreground/50">
                                <Zap className="size-3" />
                                <span>Local processing only</span>
                            </div>
                        </div>
                    </SpotlightCard>

                </div>

            </div>
        </section>
    )
}
