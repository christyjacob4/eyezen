import Link from "next/link";

/**
 * A link to another page, or to a place on the homepage. For a place, it's the browser's own link: Next moves in a
 * React transition, which waits for the homepage's sleeping sections (island.tsx) and so never gets there.
 */
export function Go({ href, ...rest }: Omit<React.ComponentProps<"a">, "href"> & { href: string }) {
  return href.includes("#") ? <a href={href} {...rest} /> : <Link href={href} {...rest} />;
}
