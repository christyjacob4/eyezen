"use client"

import { Card, CardHeader, CardTitle, CardDescription, CardContent } from "@/components/ui/card"
import { motion } from "framer-motion"
import { EyeOff, Clock, PauseCircle } from "lucide-react"

const features = [
    {
        title: "Mindful Breaks",
        description: "Set classic 20-20-20 or customize your own rhythm with micro + long breaks.",
        icon: Clock,
        gradient: "from-blue-500/20 to-cyan-500/20"
    },
    {
        title: "Heads-Up + Floating Countdown",
        description: "A quiet pre-break warning and an on-cursor countdown so you’re never surprised.",
        icon: EyeOff,
        gradient: "from-primary/20 to-emerald-500/20"
    },
    {
        title: "Smart Pause",
        description: "Auto-delay breaks during calls, screen sharing, video playback, or deep-focus apps.",
        icon: PauseCircle,
        gradient: "from-purple-500/20 to-pink-500/20"
    }
]

export function Features() {
    return (
        <section id="features" className="py-24 px-4 relative">
            <div className="max-w-6xl mx-auto space-y-16">

                <div className="text-center space-y-4">
                    <h2 className="text-3xl md:text-5xl font-bold">Don’t fight your habits. <br /><span className="text-primary">Shape them.</span></h2>
                    <p className="text-muted-foreground text-xl max-w-2xl mx-auto">Librelook fits into your workflow with gentle, customizable nudges.</p>
                </div>

                <div className="grid md:grid-cols-3 gap-6">
                    {features.map((feature, i) => (
                        <motion.div
                            key={feature.title}
                            initial={{ opacity: 0, y: 20 }}
                            whileInView={{ opacity: 1, y: 0 }}
                            viewport={{ once: true }}
                            transition={{ delay: i * 0.1 }}
                        >
                            <Card className="h-full border-white/5 bg-white/[0.02] hover:bg-white/[0.05] transition-colors group">
                                <CardHeader>
                                    <div className={`size-12 rounded-xl bg-gradient-to-br ${feature.gradient} flex items-center justify-center mb-4 group-hover:scale-110 transition-transform`}>
                                        <feature.icon className="text-white size-6" />
                                    </div>
                                    <CardTitle className="text-xl">{feature.title}</CardTitle>
                                    <CardDescription className="text-base leading-relaxed">{feature.description}</CardDescription>
                                </CardHeader>
                                <CardContent>
                                    {/* Abstract UI Placeholder */}
                                    <div className="mt-4 h-24 rounded-lg bg-white/5 border border-white/5 w-full overflow-hidden relative">
                                        <div className="absolute inset-x-4 top-4 h-2 rounded-full bg-white/10" />
                                        <div className="absolute inset-x-4 top-8 h-2 w-2/3 rounded-full bg-white/10" />
                                        <div className="absolute bottom-0 right-0 p-2">
                                            <div className="size-8 rounded-full bg-primary/20 blur-xl" />
                                        </div>
                                    </div>
                                </CardContent>
                            </Card>
                        </motion.div>
                    ))}
                </div>

            </div>
        </section>
    )
}
