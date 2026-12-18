///|
fn bitmap(data : Bytes, h : Header, index : Int32) -> BytesView raise FontError {
  guard index >= 0 && index < h.count else {
    raise Invalid(
      "Glyph index \{index} out of range (font has \{h.count} glyphs)",
    )
  }
  let start = h.offset + index * h.size
  data[start:start + h.size]
}

///|
/// Read one bitmap without decoding the Unicode table. Rows are byte-aligned.
pub fn glyph(data : Bytes, index : Int32) -> BytesView raise FontError {
  bitmap(data, inspect(data), index)
}

///|
// Bound the expansion from bytes to strings or SVG rectangles. Keep the raw
// bitmap API available even when a glyph is too large for a preview.
fn preview(
  data : Bytes,
  index : Int32,
  max_pixels : Int32,
) -> (Header, BytesView) raise FontError {
  let h = inspect(data)
  let bits = bitmap(data, h, index)
  guard max_pixels > 0 && h.width <= max_pixels / h.height else {
    raise Invalid(
      "Glyph \{h.width}x\{h.height} exceeds preview budget of \{max_pixels} pixels",
    )
  }
  (h, bits)
}

///|
fn pixel(bits : BytesView, row : Int32, x : Int32) -> Bool {
  (bits[row + x / 8].to_int() & (128 >> (x % 8))) != 0
}

///|
/// Return rows of '#' and '.', excluding right-hand padding bits.
pub fn raster(
  data : Bytes,
  index : Int32,
  max_pixels~ : Int32 = 262144,
) -> Array[String] raise FontError {
  let (h, bits) = preview(data, index, max_pixels)
  let stride = h.size / h.height
  Array::makei(h.height, y => {
    let row = StringBuilder()
    for x in 0..<h.width {
      row.write_char(if pixel(bits, y * stride, x) { '#' } else { '.' })
    }
    row.to_string()
  })
}
