"use client"

import { Button } from "@/components/ui/button"
import { motion } from "framer-motion"

const steps = [
    "Librelook runs quietly in your menu bar.",
    "You choose a schedule (custom or 20-20-20).",
    "You get a gentle 'heads-up' before each break.",
    "Screen softly blurs during break; returns when done."
]

export function HowItWorks() {
    return (
        <section id="how-it-works" className="py-24 px-4 bg-white/[0.02] border-y border-white/5">
            <div className="max-w-6xl mx-auto grid md:grid-cols-2 gap-16 items-center">

                <div className="space-y-8">
                    <h2 className="text-3xl md:text-5xl font-bold leading-tight">Mindful screen breaks without breaking your flow.</h2>

                    <div className="space-y-0 relative">
                        {/* Vertical line */}
                        <div className="absolute left-[15px] top-4 bottom-4 w-0.5 bg-white/10" />

                        {steps.map((step, i) => (
                            <div key={i} className="relative flex items-start gap-6 pb-8 last:pb-0">
                                <div className="z-10 bg-black box-content border-4 border-black relative rounded-full">
                                    <div className="size-8 rounded-full bg-primary/10 border border-primary/30 flex items-center justify-center text-primary font-bold text-sm">
                                        {i + 1}
                                    </div>
                                </div>
                                <p className="pt-1 text-lg text-muted-foreground">{step}</p>
                            </div>
                        ))}
                    </div>
                </div>

                <div className="relative">
                    {/* Mock Break Overlay */}
                    <motion.div
                        initial={{ opacity: 0, scale: 0.95 }}
                        whileInView={{ opacity: 1, scale: 1 }}
                        viewport={{ once: true }}
                        className="aspect-square max-h-[500px] rounded-2xl bg-black/80 border border-white/10 relative flex items-center justify-center p-8 shadow-2xl"
                    >
                        {/* Background blur effect */}
                        <div className="absolute inset-0 bg-primary/5 blur-3xl pointer-events-none" />

                        <div className="text-center space-y-6 relative z-10 w-full max-w-sm">
                            <div className="size-20 rounded-full bg-white/5 border border-white/10 mx-auto flex items-center justify-center">
                                <div className="size-16 rounded-full bg-primary/20 animate-pulse" />
                            </div>

                            <div>
                                <h3 className="text-2xl font-bold">Almost time</h3>
                                <p className="text-muted-foreground text-4xl font-mono mt-2">01:00</p>
                            </div>

                            <div className="grid grid-cols-3 gap-4 pt-4">
                                <Button variant="secondary" className="w-full">Skip</Button>
                                <Button variant="secondary" className="w-full">+1 min</Button>
                                <Button className="w-full text-black font-bold">Start</Button>
                            </div>
                        </div>
                    </motion.div>
                </div>

            </div>
        </section>
    )
}
