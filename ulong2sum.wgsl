@group(0) @binding(0) var<storage, read>       input: array<vec2<u32>>;
@group(0) @binding(1) var<storage, read_write> output: array<vec2<u32>>;

var<workgroup> subtot: array<vec2<u32>, 32>;

fn add_u64(a: vec2<u32>, b: vec2<u32>) -> vec2<u32> {
  let lo: u32 = a.x + b.x;
  let overflow: bool = lo < a.x;
  let hi: u32 = a.y + b.y + select(0u, 1u, overflow);
  return vec2<u32>(lo, hi);
}

@compute @workgroup_size(32)
fn main(
  @builtin(global_invocation_id) gid: vec3<u32>,
  @builtin(workgroup_id) wid: vec3<u32>,
  @builtin(local_invocation_id) lid: vec3<u32>,
){
  let stride: u32 = 1 << 18; // 8192 * 32

  let gx: u32 = gid.x; // 0..262143
  var idx: u32 = gx;

  var sum = vec2<u32>(0u, 0u);

  for (var i=0u; i<64u; i++){
    sum = add_u64(sum, input[idx]);
    idx += stride;
  }

  subtot[lid.x] = sum;
  workgroupBarrier();

  for (var i=0u; i<5u; i++){
    let j: u32 = 4u - i; // 4,3,2,1,0
    let offset: u32 = 1u << j; // 16,8,4,2,1
    if(lid.x < offset){
      subtot[lid.x] = add_u64(subtot[lid.x], subtot[lid.x+offset]);
    }
    workgroupBarrier();
  }

  if (0u == lid.x){
    output[wid.x] = subtot[0u];
  }
}
