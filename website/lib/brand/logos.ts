/*
 * Logo candidates for Eyezen. Each one is a flat mark on a 64-unit grid and an
 * app icon on Apple's 1024 grid, drawn in components/brand/art.tsx. The icons
 * take their colours from the chosen palette, so any logo works with any
 * palette.
 */

export type LogoId =
  | "current"
  | "ring"
  | "lowercase"
  | "enso"
  | "island"
  | "focal"
  | "pause"
  | "glance"
  | "far"
  | "blink"
  | "leaf"
  | "twenty";

export type LogoInfo = {
  id: LogoId;
  name: string;
  /** One line: what the mark is. */
  idea: string;
  /** How it's built, for the boards on /brand. */
  construction: string;
};

export const logos: LogoInfo[] = [
  {
    id: "ring",
    name: "Ring",
    idea: "The break timer around a pupil, the same shape as the menu bar item.",
    construction:
      "A ring of radius 18 and weight 9, three quarters drawn from twelve o'clock with round caps, around a pupil of radius 7.",
  },
  {
    id: "lowercase",
    name: "Lowercase",
    idea: "A lowercase e drawn as the timer ring, its bar the horizon you look at.",
    construction:
      "A ring of radius 18 and weight 7, open between three o'clock and half past four, with a bar across the centre in the accent. It reads as an e, a timer and a horizon.",
  },
  {
    id: "enso",
    name: "Ensō",
    idea: "One brushed circle with a pupil at rest: the zen in the name.",
    construction:
      "A single stroke around a radius of 20, swelling to 8 units and tapering to a point just short of where it began, around a pupil of radius 5.5.",
  },
  {
    id: "island",
    name: "Island",
    idea: "The notch, with Eyezen living in it, as it does on newer Macs.",
    construction:
      "A menu bar line 4 units thick with a notch 30 wide hanging from it, its lower corners rounded at 12, and a pupil cut out of the notch.",
  },
  {
    id: "focal",
    name: "Focal",
    idea: "Your eye and a point twenty feet away, drawn like an optics diagram.",
    construction:
      "A ring of radius 11 with its pupil, sight lines from its edges converging on a point 34 units away, and that point in the accent.",
  },
  {
    id: "pause",
    name: "Pause",
    idea: "An eye with a pause sign for a pupil: a break, for your eyes.",
    construction: "An almond 48 wide and 24 tall, drawn with two quadratic curves, around two bars 11 tall in the accent.",
  },
  {
    id: "glance",
    name: "Glance",
    idea: "An eye looking up and away from the screen, which is the whole idea.",
    construction: "The same almond, with a pupil of radius 8.5 pushed up and to the right and tucked under the upper lid.",
  },
  {
    id: "far",
    name: "Far Point",
    idea: "An eye whose lower lid is the horizon, with the sun resting on it.",
    construction:
      "An upper lid arc rising 17 units over a horizon line, with a half sun of radius 10 resting on it. Reads as a sunrise at 16 pixels.",
  },
  {
    id: "blink",
    name: "Blink",
    idea: "A closed lid with three lashes: what your eyes do on a break.",
    construction:
      "A lid arc 5 units thick, dipping a third of its width, with three lashes 7 units long fanned out along it. Round caps throughout.",
  },
  {
    id: "leaf",
    name: "Leaf",
    idea: "An eye that is also a leaf: green, calm and growing.",
    construction: "A lens shape along the diagonal made of two quadratic curves, a short stem, and a pupil of radius 5.5.",
  },
  {
    id: "twenty",
    name: "Twenty",
    idea: "The 20 in 20-20-20, with the zero as an eye.",
    construction: "A 2 and a 0 drawn with 6-unit strokes, the 0 an ellipse 19 by 29 with a pupil of radius 4.5.",
  },
  {
    id: "current",
    name: "Today",
    idea: "What ships now: lines, like text on a screen, that loosen into dots.",
    construction:
      "Round-capped lines in a circle, each letting go of its end as dots that shrink. Cream on an ink tile, with 11 rows in the app icon, 7 from about 28 px and 5 below that. The app, the site and the favicon draw the same shape.",
  },
];

export const logoById = (id: string) => logos.find((l) => l.id === id) ?? logos[logos.length - 1];
export const isLogoId = (id: string): id is LogoId => logos.some((l) => l.id === id);
