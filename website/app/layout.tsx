import type { Metadata } from "next";
import { Plus_Jakarta_Sans } from "next/font/google";
import "./globals.css";
import { cn } from "@/lib/utils";

const jakarta = Plus_Jakarta_Sans({
  variable: "--font-jakarta",
  subsets: ["latin"],
  display: "swap",
});

export const metadata: Metadata = {
  title: "Librelook — Open-source smart breaks for healthy eyes",
  description: "Smart, gentle reminders to look away from your screen. Protect your eyes, reduce headaches, and actually feel good after a long coding session.",
  icons: {
    icon: '/icon.svg',
    apple: '/apple-icon.png',
  },
};

export default function RootLayout({
  children,
}: Readonly<{
  children: React.ReactNode;
}>) {
  return (
    <html lang="en" className={cn("dark", jakarta.variable)}>
      <body
        className={cn(
          jakarta.className,
          "min-h-screen bg-background text-foreground antialiased selection:bg-primary/20 selection:text-primary"
        )}
      >
        {children}
      </body>
    </html>
  );
}
