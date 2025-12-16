import { cn } from "@/lib/utils"

export function Logo({ className, iconSize = "size-8", textSize = "text-xl" }: { className?: string, iconSize?: string, textSize?: string }) {
    return (
        <div className={cn("flex items-center gap-2", className)}>
            <div className={cn("rounded-xl bg-gradient-to-br from-primary to-emerald-600 flex items-center justify-center shadow-lg shadow-primary/20", iconSize)}>
                <div className="size-3 rounded-full bg-white" />
            </div>
            <span className={cn("font-bold tracking-tight", textSize)}>Librelook</span>
        </div>
    )
}
