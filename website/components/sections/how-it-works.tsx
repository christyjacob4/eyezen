"use client"

import { motion } from "framer-motion"
import DottedMap from "dotted-map/without-countries"
import mapJson from "./map-data.json"
import { useMemo } from "react"

const steps = [
    "Librelook runs quietly in your menu bar.",
    "You choose a schedule (custom or 20–20–20).",
    "A gentle reminder appears before each break.",
    "Your screen dims. You breathe. You return refreshed.",
]

// Cities where people are "taking breaks"
const pins = [
    { lat: 40.7128, lng: -74.006, label: "New York" },
    { lat: 51.5074, lng: -0.1278, label: "London" },
    { lat: 48.8566, lng: 2.3522, label: "Paris" },
    { lat: 35.6762, lng: 139.6503, label: "Tokyo" },
    { lat: -33.8688, lng: 151.2093, label: "Sydney" },
    { lat: 37.7749, lng: -122.4194, label: "San Francisco" },
    { lat: 12.9716, lng: 77.5946, label: "Bangalore" },
    { lat: 55.7558, lng: 37.6173, label: "Moscow" },
    { lat: -23.5505, lng: -46.6333, label: "São Paulo" },
    { lat: 1.3521, lng: 103.8198, label: "Singapore" },
    { lat: 52.52, lng: 13.405, label: "Berlin" },
    { lat: 19.076, lng: 72.8777, label: "Mumbai" },
    { lat: 25.2048, lng: 55.2708, label: "Dubai" },
    { lat: 37.5665, lng: 126.978, label: "Seoul" },
    { lat: -34.6037, lng: -58.3816, label: "Buenos Aires" },
]

// Arcs connecting some cities
const arcs = [
    { from: { lat: 40.7128, lng: -74.006 }, to: { lat: 51.5074, lng: -0.1278 } },
    { from: { lat: 51.5074, lng: -0.1278 }, to: { lat: 12.9716, lng: 77.5946 } },
    { from: { lat: 37.7749, lng: -122.4194 }, to: { lat: 35.6762, lng: 139.6503 } },
    { from: { lat: 48.8566, lng: 2.3522 }, to: { lat: 55.7558, lng: 37.6173 } },
    { from: { lat: 1.3521, lng: 103.8198 }, to: { lat: -33.8688, lng: 151.2093 } },
    { from: { lat: 19.076, lng: 72.8777 }, to: { lat: 25.2048, lng: 55.2708 } },
    { from: { lat: 52.52, lng: 13.405 }, to: { lat: 37.5665, lng: 126.978 } },
]

function WorldMap() {
    const svgContent = useMemo(() => {
        const map = new DottedMap({ map: mapJson })

        pins.forEach(pin => {
            map.addPin({
                lat: pin.lat,
                lng: pin.lng,
                svgOptions: { color: "#3DFF88", radius: 0.6 },
            })
        })

        return map.getSVG({
            radius: 0.22,
            color: "rgba(255,255,255,0.18)",
            shape: "circle",
            backgroundColor: "transparent",
        })
    }, [])

    const projectedPins = useMemo(() => {
        const map = new DottedMap({ map: mapJson })
        const allPoints = map.getPoints()
        const svgW = 120 // default SVG width ratio at height 60
        const svgH = 60

        return pins.map(pin => {
            // Mercator projection (same as dotted-map default)
            const x = ((pin.lng + 180) / 360) * svgW
            const latRad = (pin.lat * Math.PI) / 180
            const mercN = Math.log(Math.tan(Math.PI / 4 + latRad / 2))
            const y = svgH / 2 - (svgW * mercN) / (2 * Math.PI)
            return { x, y, label: pin.label }
        })
    }, [])

    const projectedArcs = useMemo(() => {
        const svgW = 120
        const svgH = 60
        const project = (lat: number, lng: number) => {
            const x = ((lng + 180) / 360) * svgW
            const latRad = (lat * Math.PI) / 180
            const mercN = Math.log(Math.tan(Math.PI / 4 + latRad / 2))
            const y = svgH / 2 - (svgW * mercN) / (2 * Math.PI)
            return { x, y }
        }
        return arcs.map(arc => ({
            from: project(arc.from.lat, arc.from.lng),
            to: project(arc.to.lat, arc.to.lng),
        }))
    }, [])

    return (
        <div className="relative w-full">
            {/* Background glow under the map */}
            <div
                className="absolute top-1/2 left-1/2 -translate-x-1/2 -translate-y-1/2 w-[80%] h-[60%] rounded-full opacity-30 blur-[80px]"
                style={{ background: "radial-gradient(ellipse, #3DFF88 0%, transparent 70%)" }}
            />

            {/* Map SVG */}
            <div className="relative">
                <img
                    src={`data:image/svg+xml;utf8,${encodeURIComponent(svgContent)}`}
                    alt="World map"
                    className="w-full h-auto"
                />

                {/* Overlay SVG for pins + arcs */}
                <svg
                    viewBox="0 0 120 60"
                    className="absolute inset-0 w-full h-full"
                    preserveAspectRatio="xMidYMid meet"
                >
                    {/* Connection arcs */}
                    {projectedArcs.map((arc, i) => {
                        const midX = (arc.from.x + arc.to.x) / 2
                        const midY = Math.min(arc.from.y, arc.to.y) - Math.abs(arc.to.x - arc.from.x) * 0.15
                        return (
                            <motion.path
                                key={`arc-${i}`}
                                d={`M ${arc.from.x} ${arc.from.y} Q ${midX} ${midY} ${arc.to.x} ${arc.to.y}`}
                                fill="none"
                                stroke="url(#arcGradient)"
                                strokeWidth="0.15"
                                initial={{ pathLength: 0, opacity: 0 }}
                                whileInView={{ pathLength: 1, opacity: 0.6 }}
                                viewport={{ once: true }}
                                transition={{ duration: 1.5, delay: 0.3 + i * 0.15, ease: "easeInOut" }}
                            />
                        )
                    })}

                    {/* Glowing pins */}
                    {projectedPins.map((pin, i) => (
                        <g key={`pin-${i}`}>
                            {/* Pulse ring */}
                            <circle cx={pin.x} cy={pin.y} r="0.4" fill="none" stroke="#3DFF88" strokeWidth="0.08" opacity="0.4">
                                <animate attributeName="r" values="0.4;1.2;0.4" dur={`${3 + (i % 3)}s`} repeatCount="indefinite" />
                                <animate attributeName="opacity" values="0.4;0;0.4" dur={`${3 + (i % 3)}s`} repeatCount="indefinite" />
                            </circle>
                            {/* Pin dot */}
                            <circle cx={pin.x} cy={pin.y} r="0.35" fill="#3DFF88" opacity="0.9">
                                <animate attributeName="opacity" values="0.9;0.5;0.9" dur="2s" begin={`${i * 0.2}s`} repeatCount="indefinite" />
                            </circle>
                        </g>
                    ))}

                    <defs>
                        <linearGradient id="arcGradient" x1="0%" y1="0%" x2="100%" y2="0%">
                            <stop offset="0%" stopColor="#3DFF88" stopOpacity="0.8" />
                            <stop offset="50%" stopColor="#10B981" stopOpacity="0.3" />
                            <stop offset="100%" stopColor="#3DFF88" stopOpacity="0.8" />
                        </linearGradient>
                    </defs>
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

                    {/* Top: heading + steps */}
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

                    {/* Bottom: world map */}
                    <motion.div
                        initial={{ opacity: 0, y: 30 }}
                        whileInView={{ opacity: 1, y: 0 }}
                        viewport={{ once: true }}
                        transition={{ duration: 0.8 }}
                    >
                        <WorldMap />
                        <p className="text-center text-xs text-white/25 mt-4">
                            People taking mindful breaks around the world, right now.
                        </p>
                    </motion.div>
                </div>
            </div>
        </section>
    )
}
