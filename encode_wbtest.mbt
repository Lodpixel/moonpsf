///|
test "canonical round trip, table removal and replacement" {
  let b = convert(legacy(), Psf2)
  assert_eq(convert(b, Psf1), legacy())
  let bare = encode(b, Psf2, None)
  assert_true(mappings(bare) is None)
  let t = mappings(b).unwrap()
  t[0].aliases.push('😀')
  assert_eq(mappings(encode(bare, Psf2, Some(t))), Some(t))
  assert_true((Some(encode(bare, Psf1, Some(t))) catch { _ => None }) is None)
  assert_true((Some(convert(tiny(), Psf1)) catch { _ => None }) is None)
}
