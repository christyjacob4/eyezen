"use client";

import { useEffect, useRef } from "react";
import { site } from "@/lib/site";
import { CopyCommand } from "./copy-command";

const steps = [
  <>Drag Eyezen to Applications and open it. When the warning appears, click <b>Done</b>.</>,
  <>Go to <b>System Settings › Privacy &amp; Security</b> and scroll down to Security.</>,
  <>Click <b>Open Anyway</b> and enter your password.</>,
];

/** Opens with any download link on the page, because macOS won't open Eyezen the first time until it's notarized. */
export function DownloadHelp() {
  const dialog = useRef<HTMLDialogElement>(null);

  useEffect(() => {
    function onClick(event: MouseEvent) {
      const link = event.target instanceof Element && event.target.closest("a");
      if (link && link.href === site.dmg && !dialog.current?.open) dialog.current?.showModal();
    }
    document.addEventListener("click", onClick);
    return () => document.removeEventListener("click", onClick);
  }, []);

  return (
    <dialog
      ref={dialog}
      aria-labelledby="download-help-title"
      // The dialog has no padding of its own, so a click on it is a click outside the panel.
      onClick={(event) => event.target === event.currentTarget && event.currentTarget.close()}
      className="m-auto w-[min(560px,calc(100vw-32px))] overflow-y-auto rounded-[10px] bg-cream text-ink backdrop:bg-ink/60"
    >
      <div className="p-6 sm:p-9">
        <h2 id="download-help-title" className="display text-[clamp(32px,6vw,44px)] leading-[1.02]">
          Opening it the first time
        </h2>
        <p className="mt-4 text-[17px] leading-[1.45] text-ink/85">
          Eyezen is downloading. Apple hasn&rsquo;t checked it yet, so macOS will stop it once. To open it:
        </p>
        <ol className="mt-6 space-y-4 text-[17px] leading-[1.45] [&_b]:font-semibold">
          {steps.map((step, i) => (
            <li key={i} className="flex gap-4">
              <span aria-hidden className="mt-px grid size-6 shrink-0 place-items-center rounded-full bg-sun text-[14px] font-medium tabular-nums">
                {i + 1}
              </span>
              <span>{step}</span>
            </li>
          ))}
        </ol>
        <p className="mt-8 border-t border-ink/15 pt-6 text-[17px] leading-[1.45] text-ink/85">
          Or skip all that. Paste this in Terminal, and Eyezen installs and opens by itself:
        </p>
        <CopyCommand onLight className="mt-4" />
        <form method="dialog" className="mt-8">
          <button type="submit" className="min-h-[52px] w-full rounded-[7px] bg-ink px-6 text-[18px] text-cream transition-colors hover:bg-[#2c3a33]">
            Got it
          </button>
        </form>
      </div>
    </dialog>
  );
}
