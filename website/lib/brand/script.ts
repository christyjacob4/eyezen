import { defaultSelection, directions, selectionFor } from "@/lib/brand/directions";

export const STORAGE_KEY = "eyezen-brand-lab";

/**
 * Runs before first paint (see app/layout.tsx), so a shared link or a saved
 * choice never flashes the default look. Mirrors readSelection/applySelection.
 */
export function brandScript(): string {
  const dirs = Object.fromEntries(directions.map((d) => [d.id, selectionFor(d)]));
  return `(function(){try{if(location.pathname.indexOf("/brand")!==0)return;var D=${JSON.stringify(dirs)};var d=${JSON.stringify(defaultSelection)};var s=d;var st=localStorage.getItem(${JSON.stringify(STORAGE_KEY)});if(st){try{s=Object.assign({},d,JSON.parse(st));}catch(e){}}var p=new URLSearchParams(location.search);var b=p.get("brand");if(b&&D[b])s=D[b];["palette","display","body","mono","icon"].forEach(function(k){var v=p.get(k);if(v)s[k]=v;});var r=document.documentElement;var a=function(n,v,f){if(v===f)r.removeAttribute(n);else r.setAttribute(n,v);};a("data-brand-palette",s.palette,"current");a("data-brand-display",s.display,"geist");a("data-brand-body",s.body,"geist");a("data-brand-mono",s.mono,"geist-mono");}catch(e){}})();`;
}
