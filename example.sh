#!/bin/zsh

input1() {
	dd \
		if=/dev/zero \
		bs=1048576 \
		count=127 \
		status=none |
		cat \
			- \
			<(
				dd \
					if=/dev/zero \
					bs=1 \
					count=1048560 \
					status=none
			) \
			<(
				(
					printf '4000 0000 0000 0000'
					printf '0200 0000 0000 0000'
				) |
					xxd -r -ps
			)
}

input2() {
	dd \
		if=/dev/zero \
		bs=1048576 \
		count=16384 \
		status=none
}

input3() {
	deno eval '
    const writeAll = (buf) => {
      let wroteCnt = 0;

      while(true){
        if(buf.length <= wroteCnt) return;
        const dat = buf.subarray(wroteCnt);
        const n = Deno.stdout.writeSync(dat);
        wroteCnt += n;
      }
    };

    const buf = new Uint8Array(65536);
    const view = new DataView(buf.buffer);
    let u=1n;
    for(let p=0n; p<2048n; p++){
      for(let i=0; i<8192; i++){
        view.setBigUint64(i << 3, u, true);
        u += 1n;
      }
      writeAll(buf);
    }
  '
}

bytes64ki2ulong2sum4human() {
	cat /dev/stdin |
		deno eval '
      const buf = new Uint8Array(65536);
      const n = Deno.stdin.readSync(buf);
      if(n !== 65536) throw new Error(`partial read`);

      const view = new DataView(buf.buffer);

      let tot = 0n;

      for(let i=0; i<8192; i++){
        const u = view.getBigUint64(i<<3, true);
        tot += u;
      }

      console.info(`total: ${tot}`);
      const expected = 16777216n * 16777217n / 2n;
      console.info(`expected: ${expected}`);
      console.info(`diff: ${tot - expected}`);
    '
}

ulong2sum8k() {
	cat /dev/stdin |
		deno --allow-read example.mjs
}

input1 | ulong2sum8k | od -t d8
#input2 | ulong2sum8k | dd of=/dev/null bs=1048576 status=progress
#input3 | ulong2sum8k | bytes64ki2ulong2sum4human
