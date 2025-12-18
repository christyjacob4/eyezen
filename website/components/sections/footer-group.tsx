"use client"

import { Card, CardContent } from "@/components/ui/card"
import {
    Accordion,
    AccordionContent,
    AccordionItem,
    AccordionTrigger,
} from "@/components/ui/accordion"
import { Button } from "@/components/ui/button"
import Link from "next/link"
import { Github, Twitter, Mail, Download } from "lucide-react"

export function Testimonials() {
    const testimonials = [
        { name: "Mina S.", role: "Product Designer", quote: "Using Librelook has revolutionized the way I manage my focus. It's gentle, not annoying." },
        { name: "Christy J.", role: "Software Engineer", quote: "You don't really think you need it till you use it. The difference it has made to my productivity is amazing." },
        { name: "Robert F.", role: "Senior Developer", quote: "The smart pause feature is a game changer. It knows exactly when I'm in a meeting or deep flow." },
        { name: "Ava W.", role: "Writer", quote: "My headaches have significantly decreased since I started using the 20-20-20 rule with this app." }
    ]

    return (
        <section className="py-24 px-4 bg-white/[0.02]">
            <div className="max-w-6xl mx-auto space-y-12">
                <h2 className="text-3xl font-bold text-center">See what our users say</h2>
                <div className="grid md:grid-cols-3 gap-6">
                    {testimonials.map((t, i) => (
                        <Card key={i} className="border-white/5 bg-transparent">
                            <CardContent className="pt-6 space-y-4">
                                <p className="text-lg leading-relaxed italic">&quot;{t.quote}&quot;</p>
                                <div className="flex items-center gap-3">
                                    <div className="size-8 rounded-full bg-white/10" />
                                    <div>
                                        <p className="font-bold">{t.name}</p>
                                        <p className="text-sm text-muted-foreground">{t.role}</p>
                                    </div>
                                </div>
                            </CardContent>
                        </Card>
                    ))}
                </div>
            </div>
        </section>
    )
}

export function FAQ() {
    const faqs = [
        { q: "What is Librelook?", a: "Librelook is an open-source menubar app for macOS that helps you reduce eye strain by reminding you to take breaks using the 20-20-20 rule." },
        { q: "Does it force breaks?", a: "Unlike other strict blockers, Librelook is designed to be gentle. You can always postpone or skip a break if you're in the middle of something urgent." },
        { q: "How does Smart Pause work?", a: "Librelook detects when you are in a meeting (using microphone/camera status), sharing your screen, or watching a video, and automatically pauses the timer." },
        { q: "Does Librelook collect any data?", a: "No. Librelook works entirely offline. No analytics, no tracking, no user data ever leaves your device." },
        { q: "Can I automate actions?", a: "Yes! You can run AppleScripts or Shortcuts when a break starts or ends, allowing you to dim lights, pause music, or change your status." },
        { q: "Is there a mobile companion?", a: "A mobile companion app to sync break status is planned for the future, but currently Librelook is macOS only." },
    ]

    return (
        <section id="faq" className="pt-32 pb-40 px-4 relative">
            <div className="max-w-6xl mx-auto grid md:grid-cols-12 gap-12">

                {/* Left Column: Title */}
                <div className="md:col-span-4">
                    <div className="sticky top-32">
                        <h2 className="text-5xl md:text-7xl font-bold tracking-tight mb-6">FAQs</h2>
                        <p className="text-muted-foreground text-lg">
                            Everything you need to know about the product and billing.
                        </p>
                    </div>
                </div>

                {/* Right Column: Accordion */}
                <div className="md:col-span-8">
                    <Accordion type="single" collapsible className="w-full space-y-4">
                        {faqs.map((faq, i) => (
                            <AccordionItem
                                key={i}
                                value={`item-${i}`}
                                className="border-b-0 rounded-2xl border border-white/5 bg-white/[0.02] px-6 data-[state=open]:bg-white/[0.04] data-[state=open]:border-primary/40 data-[state=open]:shadow-[0_0_40px_-10px_rgba(61,255,136,0.15)] transition-all duration-300"
                            >
                                <AccordionTrigger className="text-left text-lg py-6 hover:no-underline hover:text-primary data-[state=open]:text-primary">
                                    {faq.q}
                                </AccordionTrigger>
                                <AccordionContent className="text-muted-foreground text-base pb-6 leading-relaxed">
                                    {faq.a}
                                </AccordionContent>
                            </AccordionItem>
                        ))}
                    </Accordion>
                </div>

            </div>
        </section>
    )
}

export function FinalCTA() {
    return (
        <section className="py-32 px-4 relative overflow-hidden">
            {/* Subtle ambient glow */}
            <div className="absolute inset-0 pointer-events-none">
                <div className="absolute top-1/2 left-1/2 -translate-x-1/2 -translate-y-1/2 w-[600px] h-[400px] bg-primary/8 blur-[120px] rounded-full" />
            </div>

            <div className="max-w-4xl mx-auto text-center space-y-8 relative z-10">
                <h2 className="text-4xl md:text-6xl font-bold tracking-tight">Take control of your screen habits today</h2>
                <p className="text-xl text-muted-foreground">Download Librelook and start feeling better after long sessions.</p>

                <div className="flex flex-col sm:flex-row items-center justify-center gap-4 pt-4">
                    <Button size="lg" className="w-full sm:w-auto h-14 text-lg" asChild>
                        <Link href="#download">
                            <Download className="mr-2 size-5" /> Download for macOS
                        </Link>
                    </Button>
                    <Button size="lg" variant="outline" className="w-full sm:w-auto h-14 text-lg" asChild>
                        <Link href="https://github.com/librelook/librelook">
                            <Github className="mr-2 size-5" /> View on GitHub
                        </Link>
                    </Button>
                </div>
            </div>

            {/* Bottom fade transition to footer */}
            <div className="absolute bottom-0 left-0 right-0 h-32 bg-gradient-to-b from-transparent to-background pointer-events-none" />
        </section>
    )
}

import { Logo } from "@/components/ui/logo"

export function Footer() {
    return (
        <footer className="relative pt-16 pb-12 px-4 overflow-hidden">
            {/* Subtle aurora background */}
            <div className="absolute inset-0 pointer-events-none overflow-hidden">
                {/* Soft centered glow */}
                <div className="absolute top-0 left-1/2 -translate-x-1/2 w-[600px] h-[200px] bg-primary/5 blur-[80px] rounded-full" />

                {/* Bottom corner accents */}
                <div className="absolute bottom-0 left-0 w-[400px] h-[300px] bg-gradient-to-tr from-primary/5 to-transparent blur-[60px] rounded-full" />
                <div className="absolute bottom-0 right-0 w-[400px] h-[300px] bg-gradient-to-tl from-cyan-500/5 to-transparent blur-[60px] rounded-full" />
            </div>

            <div className="max-w-7xl mx-auto flex flex-col items-center justify-between gap-12 relative z-10">

                {/* Brand & Links Stack */}
                <div className="flex flex-col md:flex-row w-full items-start md:items-center justify-between gap-12">
                    <div className="space-y-4 max-w-sm">
                        <Logo textSize="text-2xl" />
                        <p className="text-muted-foreground text-lg">
                            Open source eye care for the modern web. Built for focus, designed for health.
                        </p>
                    </div>

                    <div className="flex flex-wrap gap-x-12 gap-y-4 text-sm font-medium">
                        <Link href="#features" className="text-muted-foreground hover:text-primary transition-colors">Features</Link>
                        <Link href="#pricing" className="text-muted-foreground hover:text-primary transition-colors">Pricing</Link>
                        <Link href="#" className="text-muted-foreground hover:text-primary transition-colors">Docs</Link>
                        <Link href="https://github.com/librelook/librelook" className="text-muted-foreground hover:text-primary transition-colors">GitHub</Link>
                        <Link href="#" className="text-muted-foreground hover:text-primary transition-colors">Changelog</Link>
                    </div>
                </div>

                {/* Separator */}
                <div className="w-full h-px bg-gradient-to-r from-transparent via-white/10 to-transparent" />

                {/* Bottom Bar */}
                <div className="flex flex-col md:flex-row items-center justify-between w-full gap-6">
                    <div className="text-sm text-muted-foreground/60">
                        © {new Date().getFullYear()} Librelook • Open Source under MIT License
                    </div>

                    <div className="flex items-center gap-6">
                        <Link href="#" className="text-muted-foreground/60 hover:text-white transition-colors"><Github className="size-5" /></Link>
                        <Link href="#" className="text-muted-foreground/60 hover:text-white transition-colors"><Twitter className="size-5" /></Link>
                        <Link href="#" className="text-muted-foreground/60 hover:text-white transition-colors"><Mail className="size-5" /></Link>
                    </div>
                </div>
            </div>
        </footer>
    )
}
