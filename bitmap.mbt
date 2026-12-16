///|
/// Read one bitmap without decoding the mapping table. Rows are byte-aligned.
pub fn glyph(data : Bytes, index : Int32) -> BytesView raise FontError {
  let h = inspect(data)
  guard index >= 0 && index < h.count else {
    raise Invalid("Glyph index out of range")
  }
  let start = h.offset + index * h.size
  data[start:start + h.size]
}

///|
/// Return rows of '#' and '.', excluding right-hand padding bits.
pub fn raster(data : Bytes, index : Int32) -> Array[String] raise FontError {
  let h = inspect(data)
  let bits = glyph(data, index)
  let stride = h.size / h.height
  Array::makei(h.height, y => {
    let row = StringBuilder()
    for x in 0..<h.width {
      let mask = 128 >> (x % 8)
      row.write_char(
        if (bits[y * stride + x / 8].to_int() & mask) != 0 {
          '#'
        } else {
          '.'
        },
      )
    }
    row.to_string()
  })
}
