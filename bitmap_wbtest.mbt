///|
test "MSB-first pixels and row padding" {
  assert_eq(raster(tiny(), 0), ["#......##"])
  let data = b"\x36\x04\x00\x02" + Bytes::make(510, 0) + b"\x01\x80"
  assert_eq(raster(data, 255), [".......#", "#......."])
  for i in [-1, 256] {
    assert_true((Some(glyph(data, i)) catch { _ => None }) is None)
  }
}
