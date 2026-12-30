import { BrandLab } from "@/components/brand/brand-lab";
import { brandCss } from "@/lib/brand/directions";
import { brandFontVariables } from "@/lib/brand/fonts";
import { brandScript } from "@/lib/brand/script";

// Only this page uses the brand lab, so its fonts, styles and scripts load here and nowhere else.
// The scripts run before the page below them paints.

// The site has one look, in fixed colours. This page alone follows the system's light or dark.
const themeScript = `(function(){try{var r=document.documentElement;var m=window.matchMedia("(prefers-color-scheme: dark)");var apply=function(d){r.classList.toggle("dark",d);r.style.colorScheme=d?"dark":"light";};var s=localStorage.getItem("theme");apply(s?s==="dark":m.matches);m.addEventListener("change",function(e){if(!localStorage.getItem("theme"))apply(e.matches);});}catch(e){}})();`;
// The brand CSS reads the font variables on <html>, so they go there.
const classScript = `document.documentElement.className+=${JSON.stringify(` ${brandFontVariables}`)};`;

export default function BrandLayout({ children }: { children: React.ReactNode }) {
  return (
    <>
      <script dangerouslySetInnerHTML={{ __html: themeScript }} />
      <script dangerouslySetInnerHTML={{ __html: classScript }} />
      <script dangerouslySetInnerHTML={{ __html: brandScript() }} />
      <style dangerouslySetInnerHTML={{ __html: brandCss() }} />
      {children}
      <BrandLab />
    </>
  );
}
