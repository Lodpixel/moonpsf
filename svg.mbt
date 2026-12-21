///|
/// Render horizontal runs directly from the bitmap, in native pixel coordinates.
pub fn svg(
  data : Bytes,
  id : Int32,
  max_pixels~ : Int32 = 262144,
) -> String raise FontError {
  let (h, bits) = preview(data, id, max_pixels)
  let out = StringBuilder()
  out.write_string(
    "<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"0 0 \{h.width} \{h.height}\" shape-rendering=\"crispEdges\">",
  )
  write_runs(out, h, bits)
  out.write_string("</svg>")
  out.to_string()
}

///|
fn write_runs(out : StringBuilder, h : Header, bits : BytesView) -> Unit {
  let stride = h.size / h.height
  for y in 0..<h.height {
    let mut x = 0
    while x < h.width {
      if !pixel(bits, y * stride, x) {
        x += 1
        continue
      }
      let start = x
      x += 1
      while x < h.width && pixel(bits, y * stride, x) {
        x += 1
      }
      out.write_string(
        "<rect x=\"\{start}\" y=\"\{y}\" width=\"\{x-start}\" height=\"1\"/>",
      )
    }
  }
}
