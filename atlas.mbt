///|
/// Lay out glyphs in index order, with a one-pixel margin in each cell.
/// The budget includes margins and unused cells in the last row.
pub fn atlas(
  data : Bytes,
  columns~ : Int32 = 16,
  max_pixels~ : Int32 = 1048576,
) -> String raise FontError {
  let h = inspect(data)
  guard columns > 0 && max_pixels > 0 else {
    raise Invalid("Expected positive atlas columns and pixel budget")
  }
  let cols = if columns > h.count { h.count } else { columns }
  let rows = (h.count - 1) / cols + 1
  let w = (h.width.to_int64() + 2) * cols.to_int64()
  let height = (h.height.to_int64() + 2) * rows.to_int64()
  guard w <= max_pixels.to_int64() / height else {
    raise Invalid("Atlas \{w}x\{height} exceeds budget of \{max_pixels} pixels")
  }
  let out = StringBuilder()
  out.write_string(
    "<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"0 0 \{w} \{height}\" shape-rendering=\"crispEdges\"><rect width=\"100%\" height=\"100%\" fill=\"#f2f6fa\"/><g fill=\"#163856\">",
  )
  for id in 0..<h.count {
    let x = id % cols * (h.width + 2) + 1
    let y = id / cols * (h.height + 2) + 1
    out.write_string(
      "<g id=\"glyph-\{id}\" transform=\"translate(\{x} \{y})\"><title>Glyph \{id}</title>",
    )
    write_runs(out, h, bitmap(data, h, id))
    out.write_string("</g>")
  }
  out.write_string("</g></svg>")
  out.to_string()
}
