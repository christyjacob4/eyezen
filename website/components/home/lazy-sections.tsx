"use client";

import { island } from "./island";

/** The product tour: the replicas, their sample data and the motion library load as it nears the screen. */
export const Tour = island(() => import("./tour").then((m) => m.Tour));

/** The questions: Radix's accordion loads as they near the screen. */
export const Faq = island(() => import("./faq").then((m) => m.Faq));
