///|
fn tiny(flags~ : Byte = 0) -> Bytes {
  b"\x72\xb5\x4a\x86" +
  Bytes::make(4, 0) +
  b"\x20\x00\x00\x00" +
  Bytes::from_array([
    flags, 0, 0, 0, 1, 0, 0, 0, 2, 0, 0, 0, 1, 0, 0, 0, 9, 0, 0, 0, 0x81, 0xff,
  ])
}

///|
test "both header layouts" {
  let h = inspect(b"\x36\x04\x01\x01" + Bytes::make(512, 0))
  assert_eq(h.count, 512)
  assert_eq(inspect(tiny()).width, 9)
}

///|
test "reject short headers, flags and truncated bitmap" {
  for
    b in [
      b"",
      b"\x36\x04",
      b"\x36\x04\x00\x01",
      tiny(flags=2),
      tiny()[:33].to_owned(),
    ] {
    assert_true((Some(inspect(b)) catch { _ => None }) is None)
  }
}
