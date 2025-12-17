"use client"

import { Button } from "@/components/ui/button"
import { Github, BookOpen, Shield, GitFork, Check } from "lucide-react"
import Link from "next/link"
import { Card, CardHeader, CardTitle, CardContent, CardDescription, CardFooter } from "@/components/ui/card"

export function OpenSource() {
    return (
        <section id="open-source" className="py-24 px-4 bg-primary/5 border-y border-white/5 relative overflow-hidden">
            <div className="absolute inset-0 bg-[url('/grid.svg')] opacity-[0.05] pointer-events-none" />

            <div className="max-w-5xl mx-auto text-center space-y-12 relative z-10">
                <div className="space-y-4">
                    <h2 className="text-3xl md:text-5xl font-bold">Open source. Auditable. Yours.</h2>
                    <p className="text-muted-foreground text-xl max-w-2xl mx-auto">Librelook is built with transparency at its core. No hidden trackers, no dark patterns.</p>
                </div>

                <div className="grid md:grid-cols-3 gap-8 text-left">
                    <div className="space-y-4 p-6 rounded-2xl bg-white/5 border border-white/10">
                        <div className="size-12 rounded-full bg-blue-500/20 flex items-center justify-center">
                            <BookOpen className="text-blue-400 size-6" />
                        </div>
                        <h3 className="text-xl font-bold">Transparent by design</h3>
                        <p className="text-muted-foreground">Our code is public and community-reviewed. You know exactly what runs on your machine.</p>
                    </div>
                    <div className="space-y-4 p-6 rounded-2xl bg-white/5 border border-white/10">
                        <div className="size-12 rounded-full bg-green-500/20 flex items-center justify-center">
                            <Shield className="text-green-400 size-6" />
                        </div>
                        <h3 className="text-xl font-bold">Privacy-first</h3>
                        <p className="text-muted-foreground">No account required. No data collection. All settings and logic live locally on your Mac.</p>
                    </div>
                    <div className="space-y-4 p-6 rounded-2xl bg-white/5 border border-white/10">
                        <div className="size-12 rounded-full bg-purple-500/20 flex items-center justify-center">
                            <GitFork className="text-purple-400 size-6" />
                        </div>
                        <h3 className="text-xl font-bold">Forkable & Extensible</h3>
                        <p className="text-muted-foreground">Missing a feature? Contribute it, build a plugin, or fork the project to make it yours.</p>
                    </div>
                </div>

                <div className="flex justify-center gap-4 pt-4">
                    <Button size="lg" variant="outline" asChild>
                        <Link href="https://github.com/librelook/librelook" target="_blank">
                            <Github className="mr-2 size-5" /> Star on GitHub
                        </Link>
                    </Button>
                    <Button size="lg" variant="ghost" asChild>
                        <Link href="#">
                            <BookOpen className="mr-2 size-5" /> Read the Docs
                        </Link>
                    </Button>
                </div>
            </div>
        </section>
    )
}

export function Pricing() {
    return (
        <section id="pricing" className="py-32 px-4 relative overflow-hidden">
            {/* Background Glow */}
            <div className="absolute top-1/2 left-1/2 -translate-x-1/2 -translate-y-1/2 w-[600px] h-[600px] bg-primary/5 blur-[120px] rounded-full pointer-events-none" />

            <div className="max-w-4xl mx-auto space-y-16 relative z-10">
                <div className="text-center space-y-4">
                    <h2 className="text-3xl md:text-5xl font-bold">Simple, transparent pricing.</h2>
                    <p className="text-muted-foreground text-xl">No credit card required. No hidden fees. Just healthy eyes.</p>
                </div>

                <div className="max-w-md mx-auto">
                    <Card className="flex flex-col border-primary/20 bg-black/40 backdrop-blur-xl shadow-2xl shadow-primary/10 relative overflow-hidden group hover:border-primary/40 transition-colors">
                        <div className="absolute inset-0 bg-gradient-to-b from-primary/5 to-transparent pointer-events-none" />

                        <CardHeader className="text-center pb-2 relative">
                            <div className="mx-auto mb-4 bg-primary/10 text-primary text-xs font-bold px-3 py-1 rounded-full border border-primary/20">
                                MOST POPULAR
                            </div>
                            <CardTitle className="text-xl text-muted-foreground">Community Edition</CardTitle>
                            <div className="flex items-baseline justify-center gap-1 mt-4">
                                <span className="text-5xl font-bold text-white">$0</span>
                                <span className="text-muted-foreground">/ forever</span>
                            </div>
                            <CardDescription className="pt-2"> Seriously. It&apos;s free. </CardDescription>
                        </CardHeader>

                        <CardContent className="flex-1 space-y-6 pt-6 relative">
                            <div className="space-y-4">
                                {[
                                    "Unlimited breaks",
                                    "Full customization",
                                    "Smart pause integrations",
                                    "Strictly local (Offline)",
                                    "Open Source code",
                                    "No account required"
                                ].map(feature => (
                                    <div key={feature} className="flex items-center gap-3">
                                        <div className="size-5 rounded-full bg-primary/20 flex items-center justify-center shrink-0">
                                            <Check className="size-3 text-primary" />
                                        </div>
                                        <span className="text-foreground/80">{feature}</span>
                                    </div>
                                ))}
                            </div>
                        </CardContent>

                        <CardFooter className="relative pt-6">
                            <Button size="lg" className="w-full shadow-lg shadow-primary/20" asChild>
                                <Link href="https://github.com/librelook/librelook/releases/latest/download/Librelook.dmg" target="_blank">
                                    <Github className="mr-2 size-4" /> Download for macOS
                                </Link>
                            </Button>
                        </CardFooter>
                    </Card>

                    <p className="text-center text-xs text-muted-foreground mt-8">
                        * There is no catch. We just want you to stop staring at the screen.
                    </p>
                </div>
            </div>
        </section>
    )
}
