"use client";

import { useEffect, useRef } from "react";
import { Dots } from "@/components/dots/dot-picture";
import art from "@/lib/dots/pictures/hero-cat.json";
import { stamp, type Rows } from "@/lib/dots/rows";

/** Rows in the picture, counted from the ground. The box shows as many as its height allows. */
const ROWS = 66;
const COLS = 300;
const CAT_ROW = ROWS - art.rows.length - 2;
const DOT = 0.86;

/** How wide the grass's dots are on a row: nothing up in the sky, nearly touching at the ground. */
function grass(row: number) {
  const height = ROWS - 1 - row;
  if (height > 50) return 0;
  const t = Math.min(1, (51 - height) / 26);
  return 0.09 + 0.67 * t * t * (3 - 2 * t);
}
const isGround = (row: number) => row >= ROWS - 3;

const VERTEX = `#version 300 es
in vec2 p;
void main() { gl_Position = vec4(p, 0., 1.); }`;

// The same picture as the SVG, dot for dot, with a breeze through the grass.
const FRAGMENT = `#version 300 es
precision highp float;
uniform vec2 size;
uniform float pitch, time, wind;
uniform vec2 cat;
uniform sampler2D sprite;
uniform sampler2D meadow;
uniform vec3 inks[4];
uniform vec3 leaf, deep;
out vec4 color;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
  vec2 i = floor(p), f = fract(p);
  f = f * f * (3. - 2. * f);
  return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void main() {
  vec2 at = vec2(gl_FragCoord.x - size.x * .5, gl_FragCoord.y) / pitch;
  ivec2 cell = ivec2(floor(at.x), ${ROWS - 1} - int(floor(at.y)));
  float away = length(fract(at) - .5);
  float soft = .75 / pitch;

  ivec2 on = cell - ivec2(cat);
  int ink = 0;
  if (all(greaterThanEqual(on, ivec2(0))) && all(lessThan(on, textureSize(sprite, 0)))) ink = int(texelFetch(sprite, on, 0).r * 255. + .5);

  float radius = ${(DOT / 2).toFixed(2)};
  vec3 tint;
  if (ink > 0) {
    tint = inks[ink - 1];
  } else {
    if (cell.y < 0) discard;
    radius = texelFetch(meadow, ivec2(0, cell.y), 0).r * .5;
    float lift = smoothstep(.06, .3, radius);
    vec2 q = vec2(cell) * vec2(.045, .09);
    float gust = noise(q - vec2(time * .55, time * .06)) * .65 + noise(q * 2.7 - vec2(time * 1.1, 0.)) * .35;
    radius *= 1. + wind * lift * (gust - .5) * .62;
    radius = min(radius, .47);
    tint = cell.y >= ${ROWS - 3} ? deep : leaf;
  }
  float a = smoothstep(radius + soft, radius - soft, away);
  color = vec4(tint * a, a);
}`;

const INKS = ["k", "c", "y", "s"];

function toTexture(rows: Rows) {
  const width = rows[0].length;
  const data = new Uint8Array(width * rows.length);
  rows.forEach((row, y) => {
    for (let x = 0; x < width; x++) data[y * width + x] = INKS.indexOf(row[x]) + 1;
  });
  return data;
}

const hex = (value: string) => [1, 3, 5].map((i) => parseInt(value.trim().slice(i, i + 2), 16) / 255);

/** Runs the scene on the canvas until the returned function is called. Null when the browser can't. */
function play(canvas: HTMLCanvasElement, onFirstFrame: () => void) {
  const gl = canvas.getContext("webgl2", { alpha: true, antialias: false, powerPreference: "low-power" });
  if (!gl) return null;
  const program = gl.createProgram();
  for (const [type, source] of [
    [gl.VERTEX_SHADER, VERTEX],
    [gl.FRAGMENT_SHADER, FRAGMENT],
  ] as const) {
    const shader = gl.createShader(type)!;
    gl.shaderSource(shader, source);
    gl.compileShader(shader);
    gl.attachShader(program, shader);
  }
  gl.linkProgram(program);
  if (!gl.getProgramParameter(program, gl.LINK_STATUS)) return null;
  gl.useProgram(program);
  gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer());
  gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 3, -1, -1, 3]), gl.STATIC_DRAW);
  gl.enableVertexAttribArray(gl.getAttribLocation(program, "p"));
  gl.vertexAttribPointer(gl.getAttribLocation(program, "p"), 2, gl.FLOAT, false, 0, 0);
  const at = (name: string) => gl.getUniformLocation(program, name);

  const css = getComputedStyle(document.documentElement);
  gl.uniform3fv(at("inks"), INKS.flatMap((ink) => hex(css.getPropertyValue({ k: "--ink", c: "--cream", y: "--sun", s: "--sky" }[ink]!))));
  gl.uniform3fv(at("leaf"), hex(css.getPropertyValue("--leaf")));
  gl.uniform3fv(at("deep"), hex(css.getPropertyValue("--leaf-deep")));

  gl.pixelStorei(gl.UNPACK_ALIGNMENT, 1);
  const texture = (unit: number, name: string) => {
    gl.activeTexture(gl.TEXTURE0 + unit);
    gl.bindTexture(gl.TEXTURE_2D, gl.createTexture());
    for (const key of [gl.TEXTURE_MIN_FILTER, gl.TEXTURE_MAG_FILTER]) gl.texParameteri(gl.TEXTURE_2D, key, gl.NEAREST);
    for (const key of [gl.TEXTURE_WRAP_S, gl.TEXTURE_WRAP_T]) gl.texParameteri(gl.TEXTURE_2D, key, gl.CLAMP_TO_EDGE);
    gl.uniform1i(at(name), unit);
  };
  texture(1, "meadow");
  gl.texImage2D(gl.TEXTURE_2D, 0, gl.R8, 1, ROWS, 0, gl.RED, gl.UNSIGNED_BYTE, Uint8Array.from({ length: ROWS }, (_, y) => Math.round(grass(y) * 255)));
  texture(0, "sprite");

  let pose = "";
  const pictures = new Map<string, Uint8Array>();
  const setPose = (tail: number, lids: number) => {
    const key = `${tail} ${lids}`;
    if (key === pose) return;
    pose = key;
    if (!pictures.has(key)) {
      let rows: Rows = stamp(art.rows, art.tail[tail]);
      if (lids) rows = stamp(rows, art.blink[lids - 1]);
      pictures.set(key, toTexture(rows));
    }
    gl.texImage2D(gl.TEXTURE_2D, 0, gl.R8, art.rows[0].length, art.rows.length, 0, gl.RED, gl.UNSIGNED_BYTE, pictures.get(key)!);
  };

  const fit = () => {
    const ratio = Math.min(2, window.devicePixelRatio || 1);
    const box = canvas.getBoundingClientRect();
    canvas.width = Math.round(box.width * ratio);
    canvas.height = Math.round(box.height * ratio);
    gl.viewport(0, 0, canvas.width, canvas.height);
    const style = getComputedStyle(canvas);
    gl.uniform2f(at("size"), canvas.width, canvas.height);
    gl.uniform1f(at("pitch"), (canvas.offsetWidth ? parseFloat(style.lineHeight) : 10) * ratio);
    gl.uniform2f(at("cat"), parseFloat(style.getPropertyValue("--cat")), CAT_ROW);
  };
  const resized = new ResizeObserver(fit);
  resized.observe(canvas);
  fit();

  const began = performance.now();
  let nextBlink = 2.6;
  let last = -1;
  let frame = 0;
  let shown = false;
  const draw = (now: number) => {
    frame = requestAnimationFrame(draw);
    const time = (now - began) / 1000;
    // Thirty frames a second is plenty for a breeze.
    if (time - last < 1 / 32) return;
    last = time;

    // The tail sways, then rests for a while.
    const mood = Math.max(0, Math.sin(time * 0.31 + 1.2));
    const tail = Math.round((Math.sin(time * 1.7) * mood + 1) * 4);
    const since = time - nextBlink;
    const lids = since < 0 || since > 0.42 ? 0 : since < 0.08 || since > 0.34 ? 1 : 2;
    if (since > 0.5) nextBlink = time + 3.2 + ((time * 7.3) % 3.4);
    setPose(tail, lids);

    gl.uniform1f(at("time"), time);
    // The breeze picks up from still air, so the canvas takes over from the SVG without a jump.
    gl.uniform1f(at("wind"), Math.min(1, time / 2.5));
    gl.drawArrays(gl.TRIANGLES, 0, 3);
    if (!shown) {
      shown = true;
      onFirstFrame();
    }
  };

  const seen = new IntersectionObserver(([entry]) => {
    cancelAnimationFrame(frame);
    if (entry.isIntersecting) frame = requestAnimationFrame(draw);
  });
  seen.observe(canvas);

  return () => {
    cancelAnimationFrame(frame);
    seen.disconnect();
    resized.disconnect();
  };
}

/**
 * The hero's picture: a cat on an open laptop with its back to the screen, in
 * a meadow of halftone. It's drawn as an SVG first; where WebGL runs and
 * motion is welcome, a canvas takes over with a breeze and a swaying tail.
 *
 * `--pitch` is a dot's width on the page and `--cat` the cat's first column,
 * counted from the middle.
 */
export function Meadow() {
  const canvas = useRef<HTMLCanvasElement>(null);
  const still = useRef<SVGSVGElement>(null);

  useEffect(() => {
    if (!canvas.current || window.matchMedia("(prefers-reduced-motion: reduce)").matches) return;
    const el = canvas.current;
    const stop = play(el, () => {
      el.style.visibility = "visible";
      if (still.current) still.current.style.visibility = "hidden";
    });
    const svg = still.current;
    return () => {
      stop?.();
      el.style.visibility = "hidden";
      if (svg) svg.style.visibility = "visible";
    };
  }, []);

  return (
    <div role="img" aria-label="A cat sitting on an open laptop, its back to the screen, looking at something far away" className="absolute inset-0 overflow-hidden">
      <svg
        ref={still}
        aria-hidden
        viewBox={`0 0 ${COLS} ${ROWS}`}
        className="absolute bottom-0 left-1/2 max-w-none -translate-x-1/2"
        style={{ width: `calc(${COLS} * var(--pitch))`, height: `calc(${ROWS} * var(--pitch))` }}
      >
        {Array.from({ length: ROWS }, (_, y) =>
          grass(y) > 0 ? (
            <path
              key={y}
              d={`M.5 ${y + 0.5}h${COLS - 1}.01`}
              stroke={isGround(y) ? "var(--leaf-deep)" : "var(--leaf)"}
              strokeWidth={Number(grass(y).toFixed(3))}
              strokeLinecap="round"
              strokeDasharray="0 1"
            />
          ) : null,
        )}
        <g style={{ transform: `translate(calc(${COLS / 2}px + var(--cat) * 1px), ${CAT_ROW}px)` }}>
          <Dots rows={art.rows} size={DOT} />
        </g>
      </svg>
      {/* The line height carries the dot's width to the script, resolved to pixels. */}
      <canvas ref={canvas} aria-hidden className="invisible absolute inset-0 size-full" style={{ lineHeight: "var(--pitch)" }} />
    </div>
  );
}
