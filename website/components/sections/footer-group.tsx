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
        { q: "Does it force breaks or can I postpone?", a: "Unlike other strict blockers, Librelook is designed to be gentle. You can always postpone or skip a break if you're in the middle of something urgent." },
        { q: "How does Smart Pause work?", a: "Librelook detects when you are in a meeting (using microphone/camera status), sharing your screen, or watching a video, and automatically pauses the timer." },
        { q: "Does Librelook collect any data?", a: "No. Librelook works entirely offline. No analytics, no tracking, no user data ever leaves your device." },
        { q: "Can I automate actions during breaks?", a: "Yes! You can run AppleScripts or Shortcuts when a break starts or ends, allowing you to dim lights, pause music, or change your status." },
        { q: "Is there a mobile companion?", a: "A mobile companion app to sync break status is planned for the future, but currently Librelook is macOS only." },
    ]

    return (
        <section id="faq" className="py-24 px-4 max-w-3xl mx-auto space-y-12">
            <h2 className="text-3xl font-bold text-center">Frequently asked questions</h2>
            <Accordion type="single" collapsible className="w-full">
                {faqs.map((faq, i) => (
                    <AccordionItem key={i} value={`item-${i}`}>
                        <AccordionTrigger className="text-left text-lg">{faq.q}</AccordionTrigger>
                        <AccordionContent className="text-muted-foreground text-base">
                            {faq.a}
                        </AccordionContent>
                    </AccordionItem>
                ))}
            </Accordion>
        </section>
    )
}

export function FinalCTA() {
    return (
        <section className="py-32 px-4 relative overflow-hidden">
            <div className="absolute inset-0 bg-gradient-to-t from-primary/20 via-primary/5 to-transparent pointer-events-none" />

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
        </section>
    )
}

export function Footer() {
    return (
        <footer className="py-12 px-4 border-t border-white/5 bg-black">
            <div className="max-w-7xl mx-auto flex flex-col md:flex-row items-center justify-between gap-8">
                <div className="flex items-center gap-2">
                    <div className="size-6 rounded-full bg-primary/20 flex items-center justify-center">
                        <div className="size-3 rounded-full bg-primary" />
                    </div>
                    <span className="font-bold text-lg">Librelook</span>
                </div>

                <div className="flex flex-wrap items-center justify-center gap-8 text-sm text-muted-foreground">
                    <Link href="#features" className="hover:text-foreground">Features</Link>
                    <Link href="#pricing" className="hover:text-foreground">Pricing</Link>
                    <Link href="#" className="hover:text-foreground">Docs</Link>
                    <Link href="https://github.com/librelook/librelook" className="hover:text-foreground">GitHub</Link>
                    <Link href="#" className="hover:text-foreground">Changelog</Link>
                </div>

                <div className="flex items-center gap-4">
                    <Link href="#" className="text-muted-foreground hover:text-foreground"><Github className="size-5" /></Link>
                    <Link href="#" className="text-muted-foreground hover:text-foreground"><Twitter className="size-5" /></Link>
                    <Link href="#" className="text-muted-foreground hover:text-foreground"><Mail className="size-5" /></Link>
                </div>
            </div>
            <div className="text-center mt-12 text-xs text-muted-foreground/40">
                © {new Date().getFullYear()} Librelook • Open Source
            </div>
        </footer>
    )
}
