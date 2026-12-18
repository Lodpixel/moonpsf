///|
test "preview budget is inclusive and independent of raw bitmap access" {
  let out = Buffer()
  for n in [0x864ab572U, 0, 32, 0, 1, 32832, 513, 512] {
    out.write_uint_le(n)
  }
  let data = out.to_bytes() + Bytes::make(32832, 0)
  assert_eq(glyph(data, 0).length(), 32832)
  assert_true((Some(svg(data, 0)) catch { _ => None }) is None)
  assert_true((Some(raster(data, 0)) catch { _ => None }) is None)
  assert_eq(raster(data, 0, max_pixels=512 * 513).length(), 513)
  assert_eq(svg(tiny(), 0, max_pixels=9), svg(tiny(), 0))
  assert_true((Some(svg(tiny(), 0, max_pixels=8)) catch { _ => None }) is None)
}
