"use client"

import { Button } from "@/components/ui/button"
import { Github, BookOpen, Heart, Shield, GitFork } from "lucide-react"
import Link from "next/link"
import { Card, CardHeader, CardTitle, CardContent, CardDescription, CardFooter } from "@/components/ui/card"
import { Check } from "lucide-react"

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
        <section id="pricing" className="py-24 px-4">
            <div className="max-w-5xl mx-auto space-y-16">
                <div className="text-center space-y-4">
                    <h2 className="text-3xl md:text-5xl font-bold">Transparent pricing</h2>
                    <p className="text-muted-foreground text-xl">Librelook is open source. Choose how you want to support development.</p>
                </div>

                <div className="grid md:grid-cols-2 gap-8 max-w-3xl mx-auto">
                    {/* Free Tier */}
                    <Card className="flex flex-col h-full border-white/10 bg-white/[0.02]">
                        <CardHeader>
                            <CardTitle className="text-2xl">Free (Open Source)</CardTitle>
                            <p className="text-4xl font-bold mt-4">$0</p>
                            <CardDescription>Forever free. No ads.</CardDescription>
                        </CardHeader>
                        <CardContent className="flex-1 space-y-4">
                            {["All core break features", "Custom schedules", "Smart pause", "Local-only settings"].map(feature => (
                                <div key={feature} className="flex items-center gap-3">
                                    <Check className="size-5 text-primary" />
                                    <span className="text-muted-foreground">{feature}</span>
                                </div>
                            ))}
                        </CardContent>
                        <CardFooter>
                            <Button className="w-full" asChild>
                                <Link href="#download">Download</Link>
                            </Button>
                        </CardFooter>
                    </Card>

                    {/* Supporter Tier */}
                    <Card className="flex flex-col h-full border-primary/20 bg-primary/[0.03] relative overflow-hidden">
                        <div className="absolute top-0 right-0 p-3">
                            <div className="bg-primary text-black text-xs font-bold px-2 py-1 rounded">POPULAR</div>
                        </div>
                        <CardHeader>
                            <CardTitle className="text-2xl text-primary">Supporter</CardTitle>
                            <p className="text-4xl font-bold mt-4">$19<span className="text-lg font-normal text-muted-foreground"> / year</span></p>
                            <CardDescription>Support open source development.</CardDescription>
                        </CardHeader>
                        <CardContent className="flex-1 space-y-4">
                            {["Support development", "Early access builds", "Priority issue triage", "Supporter badge"].map(feature => (
                                <div key={feature} className="flex items-center gap-3">
                                    <Heart className="size-5 text-red-400 fill-red-400" />
                                    <span className="text-foreground">{feature}</span>
                                </div>
                            ))}
                        </CardContent>
                        <CardFooter>
                            <Button className="w-full bg-white text-black hover:bg-white/90" asChild>
                                <Link href="#">Become a Supporter</Link>
                            </Button>
                        </CardFooter>
                    </Card>
                </div>

                <p className="text-center text-sm text-muted-foreground/60">Librelook remains fully functional for free.</p>
            </div>
        </section>
    )
}
