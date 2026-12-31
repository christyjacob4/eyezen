import Link from "next/link";
import { Tick02Icon } from "@hugeicons/core-free-icons";
import { Icon } from "@/components/ui/icon";
import { site } from "@/lib/site";
import { CopyCommand } from "./copy-command";
import { wide } from "./layout";
import { WatchingCat } from "./watching-cat";

const FIELD = { cols: 74, rows: 80 };

/** A field of darker dots that grows in from the left. */
function Field({ className }: { className?: string }) {
  return (
    <svg aria-hidden viewBox={`0 0 ${FIELD.cols} ${FIELD.rows}`} preserveAspectRatio="xMinYMid slice" className={className}>
      {Array.from({ length: FIELD.cols }, (_, x) => {
        const t = Math.min(1, x / 34);
        return (
          <path
            key={x}
            d={`M${x + 0.5} .5v${FIELD.rows - 1}.01`}
            stroke="var(--leaf-deep)"
            strokeWidth={Number((0.05 + 0.45 * t * t * (3 - 2 * t)).toFixed(3))}
            strokeLinecap="round"
            strokeDasharray="0 1"
          />
        );
      })}
    </svg>
  );
}

/** `aboutPro` links to the page about Pro, for every page but that one. */
export function Closing({ aboutPro = true }: { aboutPro?: boolean }) {
  return (
    <section id="install" aria-labelledby="closing-title" className="relative bg-leaf text-ink">
      <Field className="absolute inset-y-0 right-0 hidden h-full w-[56%] lg:block" />
      <div className={`${wide} relative grid items-end lg:min-h-[min(860px,100svh)] lg:grid-cols-[minmax(0,1fr)_minmax(0,0.92fr)]`}>
        <div className="py-20 sm:py-24 lg:self-center lg:py-28">
          <h2 id="closing-title" className="display max-w-[9em] text-[clamp(46px,5.9vw,100px)] leading-[0.95]">
            Your next break is 20 minutes away
          </h2>
          <p className="mt-6 max-w-[27em] text-[clamp(17px,1.35vw,21px)] leading-[1.45] text-ink/85">
            Get back to work. Eyezen will tell you when to look up.
          </p>
          <CopyCommand className="mt-8" />
          <ul className="mt-8 space-y-2 text-[16.5px]">
            <li className="flex items-start gap-2.5">
              <Icon icon={Tick02Icon} size={18} strokeWidth={2} className="mt-[3px] shrink-0" />
              Paste it in Terminal, and Eyezen installs and opens by itself
            </li>
            <li className="flex items-start gap-2.5">
              <Icon icon={Tick02Icon} size={18} strokeWidth={2} className="mt-[3px] shrink-0" />
              <span>
                Free to use. Pro is {site.pro.price}, once, if you want it.
                {aboutPro && (
                  <>
                    {" "}
                    <Link href="/pro" className="whitespace-nowrap underline decoration-ink/40 underline-offset-[5px] transition-colors hover:decoration-ink">
                      About Pro
                    </Link>
                  </>
                )}
              </span>
            </li>
            <li className="flex items-start gap-2.5">
              <Icon icon={Tick02Icon} size={18} strokeWidth={2} className="mt-[3px] shrink-0" />
              Needs {site.requirement}
            </li>
          </ul>
        </div>
        {/* Its paws rest on the footer. */}
        <WatchingCat className="relative z-10 mx-auto w-full max-w-[380px] translate-y-[2.2%] self-end lg:max-w-[600px]" />
      </div>
    </section>
  );
}
