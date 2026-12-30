import { Tick02Icon } from "@hugeicons/core-free-icons";
import { Icon } from "@/components/ui/icon";
import { site } from "@/lib/site";
import { CopyCommand } from "./copy-command";
import { DownloadCta } from "./cta";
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

export function Closing() {
  return (
    <section aria-labelledby="closing-title" className="relative bg-leaf text-ink">
      <Field className="absolute inset-y-0 right-0 hidden h-full w-[56%] lg:block" />
      <div className={`${wide} relative grid items-end lg:min-h-[min(860px,100svh)] lg:grid-cols-[minmax(0,1fr)_minmax(0,0.92fr)]`}>
        <div className="py-20 sm:py-24 lg:self-center lg:py-28">
          <h2 id="closing-title" className="display max-w-[9em] text-[clamp(46px,5.9vw,100px)] leading-[0.95]">
            Your next break is 20 minutes away
          </h2>
          <p className="mt-6 max-w-[27em] text-[clamp(17px,1.35vw,21px)] leading-[1.45] text-ink/85">
            Install Eyezen, pick a rhythm and get back to work. It&rsquo;ll tell you when to look up.
          </p>
          <div className="mt-8 flex flex-wrap gap-3">
            <DownloadCta />
            <CopyCommand onLight className="min-h-[52px]" />
          </div>
          <ul className="mt-8 flex flex-wrap gap-x-7 gap-y-2 text-[16.5px]">
            {["Free to use", "No account", `Needs ${site.requirement}`].map((fact) => (
              <li key={fact} className="flex items-center gap-2.5">
                <Icon icon={Tick02Icon} size={18} strokeWidth={2} />
                {fact}
              </li>
            ))}
          </ul>
        </div>
        {/* Its paws rest on the footer. */}
        <WatchingCat className="relative z-10 mx-auto w-full max-w-[380px] translate-y-[2.2%] self-end lg:max-w-[600px]" />
      </div>
    </section>
  );
}
