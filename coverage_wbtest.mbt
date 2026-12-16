///|
test "coverage distinguishes standalone characters from sequence parts" {
  let idx = index(legacy())
  assert_eq(idx.missing("A😀B😀A\u030a"), ['😀', 'B', '\u030a'])
  assert_eq(idx.missing("AAA"), [])
  assert_true((Some(index(tiny())) catch { _ => None }) is None)
}
