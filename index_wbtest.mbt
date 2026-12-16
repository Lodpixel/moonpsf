///|
test "duplicate mappings, exact sequences and isolated results" {
  let t = mappings(legacy()).unwrap()
  t[1].aliases.append(['A', 'A'])
  let idx = index(encode(legacy(), Psf1, Some(t)))
  idx.lookup("A").clear()
  assert_eq(idx.lookup("A"), [0, 1])
  assert_eq(idx.lookup("A\u030a"), [0])
  assert_eq(idx.lookup("Å"), [])
  assert_eq(idx.mapping(0), Some(t[0]))
  assert_true(idx.mapping(256) is None)
}
