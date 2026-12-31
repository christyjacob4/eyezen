import type { BreakIdea } from "./scene";

/** Seconds of itself a loop has again at each end. The middle, a whole number of seconds, is what goes round. */
const SPARE = 0.25;
/** Fades a loop's last moments into the copy before its start, so it runs on without a click. */
const join = (buffer: AudioBuffer) => {
  const [start, blend] = [Math.round(SPARE * buffer.sampleRate), Math.round(0.05 * buffer.sampleRate)];
  const end = start + Math.floor(buffer.duration) * buffer.sampleRate;
  for (let c = 0; c < buffer.numberOfChannels; c++) {
    const x = buffer.getChannelData(c);
    for (let i = 0; i < blend; i++) x[end - blend + i] += (x[start - blend + i] - x[end - blend + i]) * (i / blend);
  }
  return buffer;
};
/** As loud as the app is until someone changes it. */
const LEVEL = 0.7;

/**
 * Plays a scene's sound: a soft tone and its own loop, fading in and out, and the small sounds that belong to a moment,
 * such as a drop landing. Only one scene is heard at a time. Browsers allow sound after a click.
 */
export function createSceneSound() {
  let audio: AudioContext | undefined;
  let stopCurrent = () => {};
  const files = new Map<string, Promise<AudioBuffer>>();

  const load = (context: AudioContext, name: string, loops = false) => {
    let file = files.get(name);
    if (!file) {
      file = fetch(`/sounds/${name}.m4a`)
        .then((r) => r.arrayBuffer())
        .then((bytes) => context.decodeAudioData(bytes))
        .then((buffer) => (loops ? join(buffer) : buffer));
      files.set(name, file);
    }
    return file;
  };

  const play = (context: AudioContext, buffer: AudioBuffer, out: AudioNode, when = 0, from = 0) => {
    const source = context.createBufferSource();
    source.buffer = buffer;
    source.connect(out);
    source.start(when, from);
    return source;
  };

  return {
    /** `seconds` says how far into its break the scene is. */
    start(scene: BreakIdea, seconds: () => number) {
      stopCurrent();
      const context = (audio ??= new AudioContext());
      void context.resume();
      const out = context.createGain();
      out.gain.setValueAtTime(0, context.currentTime);
      out.gain.linearRampToValueAtTime(LEVEL, context.currentTime + 2.5);
      out.connect(context.destination);
      let over = false;
      const loops: AudioBufferSourceNode[] = [];
      let timer: ReturnType<typeof setInterval> | undefined;

      for (const name of [scene.tone, scene.loop])
        if (name)
          void load(context, name, true).then((buffer) => {
            if (over) return;
            const source = play(context, buffer, out, 0, SPARE);
            source.loop = true;
            source.loopStart = SPARE;
            source.loopEnd = SPARE + Math.floor(buffer.duration);
            loops.push(source);
          });
      if (scene.cues) {
        for (const name of new Set(scene.cues(0, 60).map((c) => c.sound))) void load(context, name);
        let heard = seconds();
        timer = setInterval(() => {
          const now = seconds();
          // The break has started again.
          if (now < heard - 1) heard = now;
          for (const cue of scene.cues!(heard, now + 0.3)) {
            const when = context.currentTime + Math.max(0, cue.at - now);
            void load(context, cue.sound).then((buffer) => {
              if (over) return;
              const [gain, pan] = [context.createGain(), context.createStereoPanner()];
              gain.gain.value = cue.volume;
              pan.pan.value = Math.max(-1, Math.min(1, cue.pan));
              gain.connect(pan).connect(out);
              play(context, buffer, gain, when).playbackRate.value = cue.rate;
            });
          }
          heard = now + 0.3;
        }, 120);
      }

      stopCurrent = () => {
        over = true;
        clearInterval(timer);
        const now = context.currentTime;
        out.gain.cancelScheduledValues(now);
        out.gain.setValueAtTime(out.gain.value, now);
        out.gain.linearRampToValueAtTime(0, now + 1.2);
        setTimeout(() => {
          for (const source of loops) source.stop();
          out.disconnect();
        }, 1400);
        stopCurrent = () => {};
      };
    },
    stop: () => stopCurrent(),
  };
}
