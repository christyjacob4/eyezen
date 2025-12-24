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
import { motion, useScroll, useTransform } from "framer-motion"
import { useRef } from "react"
import { Star } from "lucide-react"
import {
    Carousel,
    CarouselContent,
    CarouselItem,
    CarouselNext,
    CarouselPrevious,
} from "@/components/ui/carousel"

export function Testimonials() {
    const testimonials = [
        {
            name: "Sarah Chen",
            role: "Software Engineer at Appwrite",
            quote: "You don't really think you need it till you use it. The difference it has made to my productivity is absolutely amazing.",
            rating: 5,
            avatar: "S"
        },
        {
            name: "Marcus Rodriguez",
            role: "Software Engineer at Atlassian",
            quote: "The smart pause feature is a game changer. It knows exactly when I'm in a meeting or in deep flow state.",
            rating: 5,
            avatar: "M"
        },
        {
            name: "Elena Petrov",
            role: "Software Engineer at Microsoft",
            quote: "Using Librelook has revolutionized the way I manage my focus. It's gentle, not annoying, and actually respects my workflow.",
            rating: 5,
            avatar: "E"
        },
        {
            name: "Raj Patel",
            role: "UX Designer at Goldman Sachs",
            quote: "My headaches have significantly decreased since I started using the 20-20-20 rule with this beautiful app.",
            rating: 5,
            avatar: "R"
        },
        {
            name: "Lisa Thompson",
            role: "Principal Engineer at Amazon",
            quote: "Finally an app that doesn't interrupt my focus but still reminds me to take care of my eyes. Brilliant concept.",
            rating: 5,
            avatar: "L"
        },
        {
            name: "David Kim",
            role: "Engineering Lead at Intuit",
            quote: "The design is so thoughtful. It feels like a wellness companion, not just another timer app. Highly recommended!",
            rating: 5,
            avatar: "D"
        }
    ]

    return (
        <section className="py-32 relative overflow-hidden">
            {/* Background gradient */}
            <div className="absolute inset-0 pointer-events-none">
                <div className="absolute top-1/2 left-1/2 -translate-x-1/2 -translate-y-1/2 w-[800px] h-[400px] bg-primary/5 blur-[120px] rounded-full" />
            </div>

            <div className="max-w-7xl mx-auto px-4 relative z-10">
                {/* Header */}
                <div className="text-center space-y-6 mb-16">
                    <div className="inline-flex items-center gap-2 rounded-full border border-white/10 bg-white/5 px-4 py-1.5 text-sm text-muted-foreground backdrop-blur-md">
                        Testimonials
                    </div>
                    <h2 className="text-4xl md:text-5xl lg:text-6xl font-bold tracking-tight">
                        Don't take our word for it.
                        <br />
                        <span className="text-white/60">Over 100+ people trust us.</span>
                    </h2>
                </div>

                {/* Carousel */}
                <Carousel
                    opts={{
                        align: "center",
                        loop: true,
                    }}
                    className="w-full"
                >
                    <CarouselContent className="-ml-4">
                        {testimonials.map((t, i) => (
                            <CarouselItem key={i} className="pl-4 md:basis-1/2 lg:basis-1/3">
                                <div className="h-full p-6 rounded-2xl bg-white/[0.03] border border-white/[0.08] backdrop-blur-sm hover:bg-white/[0.05] hover:border-white/[0.12] transition-all duration-300">
                                    {/* Quote */}
                                    <p className="text-white/70 text-base leading-relaxed mb-6">
                                        "{t.quote}"
                                    </p>

                                    {/* Footer with avatar, info, and rating */}
                                    <div className="flex items-center justify-between">
                                        <div className="flex items-center gap-3">
                                            {/* Avatar */}
                                            <div className="size-10 rounded-full bg-gradient-to-br from-primary/30 to-cyan-500/30 flex items-center justify-center text-white font-semibold text-sm border border-white/10">
                                                {t.avatar}
                                            </div>
                                            {/* Name and role */}
                                            <div>
                                                <p className="font-semibold text-white text-sm">{t.name}</p>
                                                <p className="text-xs text-white/40">{t.role}</p>
                                            </div>
                                        </div>

                                        {/* Star rating */}
                                        <div className="flex gap-0.5">
                                            {Array.from({ length: t.rating }).map((_, j) => (
                                                <Star key={j} className="size-4 fill-primary text-primary" />
                                            ))}
                                        </div>
                                    </div>
                                </div>
                            </CarouselItem>
                        ))}
                    </CarouselContent>

                    {/* Navigation - hidden on mobile, users can swipe */}
                    <div className="hidden sm:flex items-center justify-center gap-4 mt-10">
                        <CarouselPrevious className="static translate-y-0 size-10 rounded-full border-white/10 bg-white/5 hover:bg-white/10 hover:border-white/20" />
                        <CarouselNext className="static translate-y-0 size-10 rounded-full border-white/10 bg-white/5 hover:bg-white/10 hover:border-white/20" />
                    </div>
                    {/* Mobile swipe hint */}
                    <p className="sm:hidden text-center text-xs text-white/30 mt-6">Swipe to see more →</p>
                </Carousel>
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
        <section id="faq" className="pt-32 pb-40 px-4 relative overflow-visible">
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
                    <Accordion type="single" collapsible className="w-full space-y-4 pb-4">
                        {faqs.map((faq, i) => (
                            <AccordionItem
                                key={i}
                                value={`item-${i}`}
                                className="border-b-0 rounded-2xl border border-white/5 bg-white/[0.02] px-6 data-[state=open]:bg-white/[0.04] data-[state=open]:border-primary/40 data-[state=open]:shadow-[0_0_40px_-10px_rgba(61,255,136,0.15)] transition-all duration-300 overflow-visible"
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
        <section className="relative overflow-hidden mt-16">
            {/* Main content area with rounded background */}
            <div className="bg-white/[0.03] border border-b-0 border-white/[0.05] rounded-t-[2.5rem] mx-4 md:mx-8">
                <div className="max-w-7xl mx-auto px-8 md:px-16 py-24 md:py-32">
                    <div className="grid md:grid-cols-12 gap-8 md:gap-8 items-end">

                        {/* Left side - Giant headline */}
                        <div className="md:col-span-7">
                            <h2 className="text-5xl sm:text-6xl md:text-7xl lg:text-8xl xl:text-[9rem] font-bold leading-[0.85] tracking-tight">
                                <span className="bg-gradient-to-br from-cyan-400 via-teal-400 to-primary bg-clip-text text-transparent">
                                    Take a
                                </span>
                                <br />
                                <span className="bg-gradient-to-br from-primary via-emerald-400 to-teal-400 bg-clip-text text-transparent animate-gradient bg-[length:200%_200%]">
                                    break.
                                </span>
                            </h2>
                        </div>

                        {/* Right side - CTA content */}
                        <div className="md:col-span-5 space-y-8">
                            <p className="text-xl md:text-2xl text-white/60 italic font-light leading-relaxed">
                                Start taking care of your eyes today. Download Librelook and feel the difference.
                            </p>

                            <div className="space-y-4">
                                <div className="flex items-center gap-4">
                                    <span className="text-white/40 text-sm min-w-[80px]">Download</span>
                                    <span className="text-white/20">—</span>
                                    <Button size="sm" className="rounded-full px-6" asChild>
                                        <Link href="#download">
                                            <Download className="mr-2 size-4" /> macOS
                                        </Link>
                                    </Button>
                                </div>

                                <div className="flex items-center gap-4">
                                    <span className="text-white/40 text-sm min-w-[80px]">Source</span>
                                    <span className="text-white/20">—</span>
                                    <Link
                                        href="https://github.com/christyjacob4/lookaway"
                                        className="text-primary hover:text-primary/80 transition-colors text-sm font-medium"
                                    >
                                        github.com/christyjacob4/lookaway
                                    </Link>
                                </div>

                                <div className="flex items-center gap-4">
                                    <span className="text-white/40 text-sm min-w-[80px]">Contact</span>
                                    <span className="text-white/20">—</span>
                                    <Link
                                        href="mailto:hello@librelook.app"
                                        className="text-primary hover:text-primary/80 transition-colors text-sm font-medium"
                                    >
                                        hello@librelook.app
                                    </Link>
                                </div>
                            </div>
                        </div>
                    </div>
                </div>
            </div>
        </section>
    )
}

import { Logo } from "@/components/ui/logo"
import { ExternalLink } from "lucide-react"

export function Footer() {
    return (
        <footer className="bg-white/[0.03] border-x border-b border-white/[0.05] mx-4 md:mx-8 rounded-b-[2.5rem] mb-8">
            <div className="max-w-7xl mx-auto px-8 md:px-16 py-8">
                {/* Separator */}
                <div className="w-full h-px bg-gradient-to-r from-transparent via-white/10 to-transparent mb-8" />

                {/* Footer content */}
                <div className="flex flex-col md:flex-row items-start md:items-center justify-between gap-8">
                    {/* Social Links */}
                    <div className="flex flex-wrap items-center gap-8 md:gap-12">
                        <Link
                            href="https://github.com/christyjacob4/lookaway"
                            className="group flex flex-col gap-0.5"
                        >
                            <span className="text-white/60 group-hover:text-primary transition-colors text-sm font-medium flex items-center gap-1">
                                GitHub <ExternalLink className="size-3" />
                            </span>
                            <span className="text-white/30 text-xs">@christyjacob4</span>
                        </Link>

                        <Link
                            href="#faq"
                            className="group flex flex-col gap-0.5"
                        >
                            <span className="text-white/60 group-hover:text-primary transition-colors text-sm font-medium">
                                FAQ
                            </span>
                            <span className="text-white/30 text-xs">Common questions</span>
                        </Link>

                        <Link
                            href="#features"
                            className="group flex flex-col gap-0.5"
                        >
                            <span className="text-white/60 group-hover:text-primary transition-colors text-sm font-medium">
                                Features
                            </span>
                            <span className="text-white/30 text-xs">What's inside</span>
                        </Link>

                        <Link
                            href="#pricing"
                            className="group flex flex-col gap-0.5"
                        >
                            <span className="text-white/60 group-hover:text-primary transition-colors text-sm font-medium">
                                Pricing
                            </span>
                            <span className="text-white/30 text-xs">It's free</span>
                        </Link>
                    </div>

                    {/* Copyright */}
                    <div className="flex flex-col items-start md:items-end gap-1">
                        <span className="text-primary text-sm font-medium">{new Date().getFullYear()}</span>
                        <span className="text-white/30 text-xs">MIT License • Open Source</span>
                    </div>
                </div>
            </div>
        </footer>
    )
}
