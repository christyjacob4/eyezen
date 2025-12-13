"use client"

import * as React from "react"
import Link from "next/link"
import { Eye, Menu, X } from "lucide-react"
import { Button } from "@/components/ui/button"
import { cn } from "@/lib/utils"

export function Navbar() {
    const [isScrolled, setIsScrolled] = React.useState(false)
    const [isMobileMenuOpen, setIsMobileMenuOpen] = React.useState(false)

    React.useEffect(() => {
        const handleScroll = () => {
            setIsScrolled(window.scrollY > 50)
        }
        window.addEventListener("scroll", handleScroll)
        return () => window.removeEventListener("scroll", handleScroll)
    }, [])

    const navLinks = [
        { name: "Features", href: "#features" },
        { name: "How it works", href: "#how-it-works" },
        { name: "Pricing", href: "#pricing" },
        { name: "FAQ", href: "#faq" },
        { name: "Open Source", href: "#open-source" },
    ]

    return (
        <header
            className={cn(
                "fixed top-0 left-0 right-0 z-50 flex justify-center p-4 transition-all duration-300",
                isScrolled ? "py-4" : "py-6"
            )}
        >
            <nav
                className={cn(
                    "flex items-center justify-between px-6 py-3 rounded-full transition-all duration-300 w-full max-w-5xl",
                    isScrolled || isMobileMenuOpen ? "glass bg-black/40 backdrop-blur-md" : "bg-transparent border-transparent"
                )}
            >
                <div className="flex items-center gap-2">
                    <div className="size-8 rounded-full bg-primary/20 flex items-center justify-center">
                        <Eye className="size-5 text-primary" />
                    </div>
                    <span className="font-bold text-lg tracking-tight">Librelook</span>
                </div>

                {/* Desktop Nav */}
                <div className="hidden md:flex items-center gap-8">
                    {navLinks.map((link) => (
                        <Link
                            key={link.name}
                            href={link.href}
                            className="text-sm font-medium text-muted-foreground hover:text-foreground transition-colors"
                        >
                            {link.name}
                        </Link>
                    ))}
                </div>

                <div className="hidden md:flex items-center gap-4">
                    <Button size="sm" asChild>
                        <Link href="#download">Download</Link>
                    </Button>
                </div>

                {/* Mobile Toggle */}
                <button
                    className="md:hidden p-2 text-muted-foreground hover:text-foreground"
                    onClick={() => setIsMobileMenuOpen(!isMobileMenuOpen)}
                >
                    {isMobileMenuOpen ? <X /> : <Menu />}
                </button>
            </nav>

            {/* Mobile Menu */}
            {isMobileMenuOpen && (
                <div className="absolute top-20 inset-x-4 glass rounded-3xl p-6 flex flex-col gap-4 md:hidden animate-in fade-in slide-in-from-top-4">
                    {navLinks.map((link) => (
                        <Link
                            key={link.name}
                            href={link.href}
                            className="text-lg font-medium p-2 hover:bg-white/5 rounded-lg"
                            onClick={() => setIsMobileMenuOpen(false)}
                        >
                            {link.name}
                        </Link>
                    ))}
                    <Button className="w-full mt-4" asChild>
                        <Link href="#download">Download for macOS</Link>
                    </Button>
                </div>
            )}
        </header>
    )
}
