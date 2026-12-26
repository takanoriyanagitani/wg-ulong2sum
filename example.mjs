/** @import {Bytes} from "./ulong2sum.mjs" */
/** @import {GpuConfig} from "./ulong2sum.mjs" */
/** @import {GpuContext} from "./ulong2sum.mjs" */
/** @import {IO} from "./ulong2sum.mjs" */

import { gpuDone, gpuInit, stdin2bufs2sum2stdout } from "./ulong2sum.mjs";

/** @type {Uint8Array} */
const shaderBytes = Deno.readFileSync("./ulong2sum.wgsl");

const dec = new TextDecoder();

/** @type {string} */
const shader = dec.decode(shaderBytes);

/** @type {GpuConfig} */
const cfg = Object.freeze({
  shaderCode: shader,
  isize: 1 << 27,
  osize: 65536,
});

const mainIO = () =>
  Promise.resolve().then((_) => {
    /** @type {Promise<GpuContext>} */
    const pctx = gpuInit(cfg)();
    return pctx;
  }).then((ctx) => {
    return Promise.resolve().then(async (_) => {
      /** @type {GPUDevice} */
      const dev = ctx.device;

      dev.addEventListener("uncapturederror", (ev) => {
        console.error("uncapturederror");
        console.error(ev.error.message);
      });

      dev.lost.then(console.warn);

      /** @type {IO<void>} */
      const idone = stdin2bufs2sum2stdout(ctx);

      /** @type {Promise<void>} */
      const pdone = idone();

      await pdone;
    })
      .finally(() => {
        return gpuDone(ctx)();
      });
  });

mainIO()
  .catch(console.error);
