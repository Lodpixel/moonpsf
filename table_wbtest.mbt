///|
fn legacy() -> Bytes {
  b"\x36\x04\x04\x01" +
  Bytes::make(256, 0) +
  b"A\x00\xfe\xffA\x00\x0a\x03" +
  Bytes::make(512, 0xff)
}

///|
test "UCS-2 and UTF-8 aliases and sequences" {
  assert_true(mappings(tiny()) is None)
  let a = mappings(legacy()).unwrap()
  assert_eq(a[0].sequences, ["A\u030a"])
  let b = mappings(
    tiny(flags=1) + b"\xef\xbb\xbf\xf0\x9f\x98\x80\xfeAB\xfeCD\xff",
  ).unwrap()
  assert_eq(b[0].aliases, ['\ufeff', '😀'])
  assert_eq(b[0].sequences, ["AB", "CD"])
}

///|
test "malformed or incomplete tables" {
  for tail in [b"", b"\xfe\xff", b"\xc0\x80\xff", b"\xff\xff", b"A"] {
    assert_true(
      (Some(mappings(tiny(flags=1) + tail)) catch { _ => None }) is None,
    )
  }
}
