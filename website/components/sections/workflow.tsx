"use client"

import { Card, CardHeader, CardTitle, CardContent } from "@/components/ui/card"
import { Mic, Video, Gamepad2, Laptop, Calendar, PlayCircle, Command, Terminal } from "lucide-react"
import { Badge } from "@/components/ui/badge"

const workflowItems = [
    { name: "Meetings & Calls", icon: Mic },
    { name: "Screen Recording", icon: Video },
    { name: "Video Playback", icon: PlayCircle },
    { name: "Fullscreen / Gaming", icon: Gamepad2 },
    { name: "Deep Focus Apps", icon: Laptop },
    { name: "Office Hours", icon: Calendar },
]

export function Workflow() {
    return (
        <section className="py-24 px-4">
            <div className="max-w-5xl mx-auto space-y-16">

                <div className="text-center space-y-4">
                    <h2 className="text-3xl md:text-5xl font-bold">Fits your workflow like a glove</h2>
                    <p className="text-muted-foreground text-xl">Works only when you do. Gets out of your way when you don’t.</p>
                </div>

                <div className="grid grid-cols-2 md:grid-cols-3 gap-4 md:gap-8">
                    {workflowItems.map((item) => (
                        <div key={item.name} className="flex flex-col items-center justify-center p-8 rounded-2xl border border-white/5 bg-white/[0.02] hover:bg-white/[0.04] transition-colors gap-4 text-center">
                            <item.icon className="size-8 text-primary/80" />
                            <span className="font-medium text-lg">{item.name}</span>
                        </div>
                    ))}
                </div>

                {/* Power Features */}
                <div className="pt-8">
                    <div className="flex justify-center mb-8">
                        <Badge variant="outline" className="bg-primary/10 text-primary border-primary/20 px-4 py-1 text-sm rounded-full">Developer-friendly</Badge>
                    </div>

                    <div className="grid md:grid-cols-2 gap-8">
                        <Card className="bg-gradient-to-br from-white/5 to-transparent border-white/10">
                            <CardHeader>
                                <div className="flex items-center gap-3 mb-2">
                                    <Command className="size-6 text-purple-400" />
                                    <CardTitle>Automations</CardTitle>
                                </div>
                            </CardHeader>
                            <CardContent className="space-y-2 text-muted-foreground">
                                <p>› Run shortcuts when breaks start/end</p>
                                <p>› Pause music automatically</p>
                                <p>› Toggle Do Not Disturb mode</p>
                            </CardContent>
                        </Card>

                        <Card className="bg-gradient-to-br from-white/5 to-transparent border-white/10">
                            <CardHeader>
                                <div className="flex items-center gap-3 mb-2">
                                    <Terminal className="size-6 text-green-400" />
                                    <CardTitle>Scripting & Control</CardTitle>
                                </div>
                            </CardHeader>
                            <CardContent className="space-y-2 text-muted-foreground">
                                <p>› Full AppleScript support</p>
                                <p>› Control via Raycast / Alfred</p>
                                <p>› <code className="bg-black/50 px-2 py-0.5 rounded text-xs font-mono">tell app &quot;Librelook&quot; to pause</code></p>
                            </CardContent>
                        </Card>
                    </div>
                </div>

            </div>
        </section>
    )
}
