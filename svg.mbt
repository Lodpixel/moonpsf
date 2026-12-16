///|
/// Render one glyph using horizontal runs, in native pixel coordinates.
pub fn svg(data : Bytes, id : Int32) -> String raise FontError {
  let h = inspect(data)
  let rows = raster(data, id)
  let out = StringBuilder()
  out.write_string(
    "<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"0 0 \{h.width} \{h.height}\" shape-rendering=\"crispEdges\">",
  )
  for y, row in rows {
    let mut start = -1
    for x in 0..<=h.width {
      if x < h.width && row[x] == '#' {
        if start < 0 {
          start = x
        }
      } else if start >= 0 {
        out.write_string(
          "<rect x=\"\{start}\" y=\"\{y}\" width=\"\{x-start}\" height=\"1\"/>",
        )
        start = -1
      }
    }
  }
  out.write_string("</svg>")
  out.to_string()
}
