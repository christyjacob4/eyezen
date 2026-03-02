"use client"

import { motion, AnimatePresence } from "framer-motion"
import DottedMap from "dotted-map/without-countries"
import mapJson from "./map-data.json"
import { useEffect, useMemo, useState } from "react"

const steps = [
    "Librelook runs quietly in your menu bar.",
    "You choose a schedule (custom or 20–20–20).",
    "A gentle reminder appears before each break.",
    "Your screen dims. You breathe. You return refreshed.",
]

// Scattered locations across the globe
const locations = [
    { lat: 40.7128, lng: -74.006 },
    { lat: 51.5074, lng: -0.1278 },
    { lat: 48.8566, lng: 2.3522 },
    { lat: 35.6762, lng: 139.6503 },
    { lat: -33.8688, lng: 151.2093 },
    { lat: 37.7749, lng: -122.4194 },
    { lat: 12.9716, lng: 77.5946 },
    { lat: 55.7558, lng: 37.6173 },
    { lat: -23.5505, lng: -46.6333 },
    { lat: 1.3521, lng: 103.8198 },
    { lat: 52.52, lng: 13.405 },
    { lat: 19.076, lng: 72.8777 },
    { lat: 25.2048, lng: 55.2708 },
    { lat: 37.5665, lng: 126.978 },
    { lat: -34.6037, lng: -58.3816 },
    { lat: 59.3293, lng: 18.0686 },
    { lat: 41.9028, lng: 12.4964 },
    { lat: -1.2921, lng: 36.8219 },
    { lat: 33.8688, lng: -118.2426 },
    { lat: 43.6532, lng: -79.3832 },
    { lat: 22.3193, lng: 114.1694 },
    { lat: 13.7563, lng: 100.5018 },
    { lat: 30.0444, lng: 31.2357 },
    { lat: 45.4215, lng: -75.6972 },
    { lat: -6.2088, lng: 106.8456 },
]

function WorldMap() {
    const [activeIndex, setActiveIndex] = useState(-1)

    const svgContent = useMemo(() => {
        const map = new DottedMap({ map: mapJson })
        return map.getSVG({
            radius: 0.22,
            color: "rgba(255,255,255,0.15)",
            shape: "circle",
            backgroundColor: "transparent",
        })
    }, [])

    const projected = useMemo(() => {
        const svgW = 120
        const svgH = 60
        return locations.map(loc => {
            const x = ((loc.lng + 180) / 360) * svgW
            const latRad = (loc.lat * Math.PI) / 180
            const mercN = Math.log(Math.tan(Math.PI / 4 + latRad / 2))
            const y = svgH / 2 - (svgW * mercN) / (2 * Math.PI)
            return { x, y }
        })
    }, [])

    // Cycle through random locations one at a time
    useEffect(() => {
        const pick = () => {
            setActiveIndex(Math.floor(Math.random() * locations.length))
        }
        pick()
        const interval = setInterval(pick, 2000)
        return () => clearInterval(interval)
    }, [])

    return (
        <div className="relative w-full">
            {/* Subtle ambient glow */}
            <div
                className="absolute top-1/2 left-1/2 -translate-x-1/2 -translate-y-1/2 w-[70%] h-[50%] rounded-full opacity-20 blur-[100px] pointer-events-none"
                style={{ background: "radial-gradient(ellipse, #3DFF88 0%, transparent 70%)" }}
            />

            <div className="relative">
                <img
                    src={`data:image/svg+xml;utf8,${encodeURIComponent(svgContent)}`}
                    alt="World map"
                    className="w-full h-auto"
                />

                {/* Overlay for pulse markers */}
                <svg
                    viewBox="0 0 120 60"
                    className="absolute inset-0 w-full h-full"
                    preserveAspectRatio="xMidYMid meet"
                >
                    <AnimatePresence>
                        {activeIndex >= 0 && projected[activeIndex] && (
                            <g key={activeIndex}>
                                {/* Expanding pulse ring */}
                                <motion.circle
                                    cx={projected[activeIndex].x}
                                    cy={projected[activeIndex].y}
                                    r="0.5"
                                    fill="none"
                                    stroke="#3DFF88"
                                    strokeWidth="0.12"
                                    initial={{ r: 0.4, opacity: 0.6 }}
                                    animate={{ r: 2.5, opacity: 0 }}
                                    exit={{ opacity: 0 }}
                                    transition={{ duration: 1.8, ease: "easeOut" }}
                                />
                                {/* Second ring (delayed) */}
                                <motion.circle
                                    cx={projected[activeIndex].x}
                                    cy={projected[activeIndex].y}
                                    r="0.5"
                                    fill="none"
                                    stroke="#3DFF88"
                                    strokeWidth="0.08"
                                    initial={{ r: 0.4, opacity: 0.4 }}
                                    animate={{ r: 3.5, opacity: 0 }}
                                    exit={{ opacity: 0 }}
                                    transition={{ duration: 1.8, ease: "easeOut", delay: 0.3 }}
                                />
                                {/* Center dot */}
                                <motion.circle
                                    cx={projected[activeIndex].x}
                                    cy={projected[activeIndex].y}
                                    r="0.4"
                                    fill="#3DFF88"
                                    initial={{ scale: 0, opacity: 0 }}
                                    animate={{ scale: 1, opacity: 1 }}
                                    exit={{ scale: 0, opacity: 0 }}
                                    transition={{ duration: 0.3 }}
                                />
                                {/* Soft glow behind dot */}
                                <motion.circle
                                    cx={projected[activeIndex].x}
                                    cy={projected[activeIndex].y}
                                    r="1.2"
                                    fill="#3DFF88"
                                    initial={{ opacity: 0 }}
                                    animate={{ opacity: 0.15 }}
                                    exit={{ opacity: 0 }}
                                    transition={{ duration: 0.4 }}
                                />
                            </g>
                        )}
                    </AnimatePresence>
                </svg>
            </div>
        </div>
    )
}

export function HowItWorks() {
    return (
        <section id="how-it-works" className="py-24">
            <div className="bg-white/[0.03] border border-white/[0.05] rounded-[2.5rem] mx-4 md:mx-8 px-8 md:px-16 py-16 md:py-20 overflow-hidden">
                <div className="max-w-7xl mx-auto space-y-16">

                    {/* Heading + steps */}
                    <div className="max-w-3xl mx-auto text-center space-y-10">
                        <motion.h2
                            initial={{ opacity: 0, y: 20 }}
                            whileInView={{ opacity: 1, y: 0 }}
                            viewport={{ once: true }}
                            transition={{ duration: 0.5 }}
                            className="text-3xl md:text-5xl font-bold leading-tight"
                        >
                            Mindful screen breaks without breaking your flow.
                        </motion.h2>

                        <div className="flex flex-wrap justify-center gap-6 md:gap-10">
                            {steps.map((step, i) => (
                                <motion.div
                                    key={i}
                                    initial={{ opacity: 0, y: 12 }}
                                    whileInView={{ opacity: 1, y: 0 }}
                                    viewport={{ once: true }}
                                    transition={{ duration: 0.4, delay: 0.08 * i }}
                                    className="flex items-center gap-3 max-w-[260px]"
                                >
                                    <div className="size-7 rounded-full bg-primary/10 border border-primary/25 flex items-center justify-center text-primary font-bold text-xs flex-shrink-0">
                                        {i + 1}
                                    </div>
                                    <p className="text-sm text-muted-foreground text-left leading-snug">{step}</p>
                                </motion.div>
                            ))}
                        </div>
                    </div>

                    {/* World map */}
                    <motion.div
                        initial={{ opacity: 0, y: 30 }}
                        whileInView={{ opacity: 1, y: 0 }}
                        viewport={{ once: true }}
                        transition={{ duration: 0.8 }}
                    >
                        <WorldMap />
                        <p className="text-center text-xs text-white/20 mt-4 tracking-wide">
                            Someone just took a mindful break.
                        </p>
                    </motion.div>
                </div>
            </div>
        </section>
    )
}
