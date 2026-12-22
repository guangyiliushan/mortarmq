/// SHA-256 for the witness prefix_hash. Standard FIPS 180-4; 32-byte digest.

///|
fn rotr_u32(x : UInt, n : Int) -> UInt {
  (x >> n) | (x << (32 - n))
}

///|
pub fn sha256(data : BytesView) -> Bytes {
  let k : Array[UInt] = [
    0x428a2f98U, 0x71374491U, 0xb5c0fbcfU, 0xe9b5dba5U, 0x3956c25bU, 0x59f111f1U, 0x923f82a4U, 0xab1c5ed5U,
    0xd807aa98U, 0x12835b01U, 0x243185beU, 0x550c7dc3U, 0x72be5d74U, 0x80deb1feU, 0x9bdc06a7U, 0xc19bf174U,
    0xe49b69c1U, 0xefbe4786U, 0x0fc19dc6U, 0x240ca1ccU, 0x2de92c6fU, 0x4a7484aaU, 0x5cb0a9dcU, 0x76f988daU,
    0x983e5152U, 0xa831c66dU, 0xb00327c8U, 0xbf597fc7U, 0xc6e00bf3U, 0xd5a79147U, 0x06ca6351U, 0x14292967U,
    0x27b70a85U, 0x2e1b2138U, 0x4d2c6dfcU, 0x53380d13U, 0x650a7354U, 0x766a0abbU, 0x81c2c92eU, 0x92722c85U,
    0xa2bfe8a1U, 0xa81a664bU, 0xc24b8b70U, 0xc76c51a3U, 0xd192e819U, 0xd6990624U, 0xf40e3585U, 0x106aa070U,
    0x19a4c116U, 0x1e376c08U, 0x2748774cU, 0x34b0bcb5U, 0x391c0cb3U, 0x4ed8aa4aU, 0x5b9cca4fU, 0x682e6ff3U,
    0x748f82eeU, 0x78a5636fU, 0x84c87814U, 0x8cc70208U, 0x90befffaU, 0xa4506cebU, 0xbef9a3f7U, 0xc67178f2U,
  ]
  let h : Array[UInt] = [
    0x6a09e667U, 0xbb67ae85U, 0x3c6ef372U, 0xa54ff53aU,
    0x510e527fU, 0x9b05688cU, 0x1f83d9abU, 0x5be0cd19U,
  ]
  let msg : Array[Byte] = []
  let mut i = 0
  while i < data.length() {
    msg.push(data[i])
    i = i + 1
  }
  msg.push(b'\x80')
  while msg.length() % 64 != 56 {
    msg.push(b'\x00')
  }
  let bits = data.length().to_uint64() * 8UL
  let mut j = 0
  while j < 8 {
    msg.push(((bits >> (56 - 8 * j)).to_uint() & 0xFFU).to_byte())
    j = j + 1
  }
  let w = Array::make(64, 0U)
  let mut block = 0
  while block < msg.length() {
    let mut t = 0
    while t < 16 {
      let o = block + t * 4
      w[t] = (msg[o].to_uint() << 24) | (msg[o + 1].to_uint() << 16) | (msg[o + 2].to_uint() << 8) | msg[o + 3].to_uint()
      t = t + 1
    }
    while t < 64 {
      let s0 = rotr_u32(w[t - 15], 7) ^ rotr_u32(w[t - 15], 18) ^ (w[t - 15] >> 3)
      let s1 = rotr_u32(w[t - 2], 17) ^ rotr_u32(w[t - 2], 19) ^ (w[t - 2] >> 10)
      w[t] = w[t - 16] + s0 + w[t - 7] + s1
      t = t + 1
    }
    let mut a = h[0]
    let mut b = h[1]
    let mut c = h[2]
    let mut d = h[3]
    let mut e = h[4]
    let mut f = h[5]
    let mut g = h[6]
    let mut hh = h[7]
    let mut r = 0
    while r < 64 {
      let big_s1 = rotr_u32(e, 6) ^ rotr_u32(e, 11) ^ rotr_u32(e, 25)
      let ch = (e & f) ^ ((e ^ 0xFFFFFFFFU) & g)
      let temp1 = hh + big_s1 + ch + k[r] + w[r]
      let big_s0 = rotr_u32(a, 2) ^ rotr_u32(a, 13) ^ rotr_u32(a, 22)
      let maj = (a & b) ^ (a & c) ^ (b & c)
      let temp2 = big_s0 + maj
      hh = g
      g = f
      f = e
      e = d + temp1
      d = c
      c = b
      b = a
      a = temp1 + temp2
      r = r + 1
    }
    h[0] = h[0] + a
    h[1] = h[1] + b
    h[2] = h[2] + c
    h[3] = h[3] + d
    h[4] = h[4] + e
    h[5] = h[5] + f
    h[6] = h[6] + g
    h[7] = h[7] + hh
    block = block + 64
  }
  let out : Array[Byte] = []
  let mut q = 0
  while q < 8 {
    out.push((h[q] >> 24).to_byte())
    out.push((h[q] >> 16).to_byte())
    out.push((h[q] >> 8).to_byte())
    out.push(h[q].to_byte())
    q = q + 1
  }
  Bytes::from_array(out)
}