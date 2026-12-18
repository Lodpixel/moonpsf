///|
// Independent byte fixtures: PSF1 mode 5 with 512 one-row glyphs; the first
// glyph maps to A, U+00FE and the sequence A + combining ring above.
test "public conversion writes exact PSF2 header and UTF-8 mapping bytes" {
  let bits = b"\x80" + Bytes::make(511, 0)
  let v1 = b"\x36\x04\x05\x01" +
    bits +
    b"A\x00\xfe\x00\xfe\xffA\x00\x0a\x03" +
    Bytes::make(1024, 0xff)
  let v2 = b"\x72\xb5\x4a\x86\x00\x00\x00\x00\x20\x00\x00\x00\x01\x00\x00\x00" +
    b"\x00\x02\x00\x00\x01\x00\x00\x00\x01\x00\x00\x00\x08\x00\x00\x00" +
    bits +
    b"A\xc3\xbe\xfeA\xcc\x8a" +
    Bytes::make(512, 0xff)
  assert_eq(@moonpsf.convert(v1, Psf2), v2)
  assert_eq(@moonpsf.convert(v2, Psf1), v1)
  assert_eq(@moonpsf.index(v2).lookup("A\u030a"), [0])
  assert_eq(@moonpsf.raster(v1, 0), ["#......."])
}

///|
test "replacement tables reject wrong counts, empty sequences and PSF1 delimiters" {
  let src = b"\x36\x04\x00\x01" + Bytes::make(256, 0)
  let t : Array[@moonpsf.Mapping] = Array::makei(256, _ => {
    aliases: [],
    sequences: [],
  })
  assert_true(
    (Some(@moonpsf.encode(src, Psf2, Some([]))) catch { _ => None }) is None,
  )
  for c in ['\ufffe', '\uffff', '😀'] {
    t[0] = { aliases: [c], sequences: [], }
    assert_true(
      (Some(@moonpsf.encode(src, Psf1, Some(t))) catch { _ => None }) is None,
    )
    assert_eq(@moonpsf.mappings(@moonpsf.encode(src, Psf2, Some(t))), Some(t))
  }
  t[0] = { aliases: [], sequences: [""], }
  for format in [@moonpsf.Psf1, @moonpsf.Psf2] {
    assert_true(
      (Some(@moonpsf.encode(src, format, Some(t))) catch { _ => None }) is None,
    )
  }
}
