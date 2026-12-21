///|
test "atlas bounds include empty cells and padding, with no table required" {
  let three = field(16, 3) + b"\x00\x00\x80\x00"
  let image = atlas(three, columns=2, max_pixels=132)
  assert_true(image.contains("viewBox=\"0 0 22 6\""))
  assert_true(image.contains("glyph-2\" transform=\"translate(1 4)"))
  assert_true(
    (Some(atlas(three, columns=2, max_pixels=131)) catch { _ => None }) is None,
  )
  assert_true((Some(atlas(three, columns=0)) catch { _ => None }) is None)
  assert_eq(atlas(tiny(), columns=2147483647), atlas(tiny(), columns=1))
}
