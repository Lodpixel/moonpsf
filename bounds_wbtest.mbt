///|
fn field(offset : Int32, value : Int32) -> Bytes {
  let data = tiny().to_array()
  for i in 0..<4 {
    data[offset + i] = (value >> (8 * i)).to_byte()
  }
  Bytes::from_array(data)
}

///|
test "PSF2 rejects inconsistent fields without multiplying large counts" {
  for
    (pos, value) in [
      (4, 1),
      (8, 31),
      (8, 35),
      (8, -1),
      (16, 0),
      (16, 2147483647),
      (16, -1),
      (20, 0),
      (20, 1),
      (24, 0),
      (24, 2147483647),
      (28, 0),
      (28, 2147483647),
    ] {
    assert_true((Some(inspect(field(pos, value))) catch { _ => None }) is None)
  }
}

///|
test "extended header skips padding and canonicalizes on write" {
  let extended = field(8, 35)[:32].to_owned() + b"abc\x81\xff"
  assert_eq(glyph(extended, 0).to_owned(), b"\x81\xff")
  assert_eq(convert(extended, Psf2), tiny())
}

///|
test "PSF1 mode, height, UCS-2 boundaries and sequence flag" {
  for
    data in [
      b"\x36\x04\x06\x01" + Bytes::make(256, 0),
      b"\x36\x04\x00\x00",
      legacy()[:261].to_owned(),
      b"\x36\x04\x02" + legacy()[3:].to_owned(),
      legacy()[:260].to_owned() + b"\x00\xd8" + Bytes::make(512, 0xff),
    ] {
    assert_true((Some(mappings(data)) catch { _ => None }) is None)
  }
}

///|
test "PSF2 rejects malformed UTF-8 with segment location" {
  for
    invalid in [
      b"\xed\xa0\x80", b"\xc0\x80", b"\xf4\x90\x80\x80", b"\xe2\x82", b"\x80",
    ] {
    let message = try {
      ignore(mappings(tiny(flags=1) + b"A\xfe" + invalid + b"\xff"))
      "accepted"
    } catch {
      Invalid(reason) => reason
    }
    assert_eq(
      message, "Malformed UTF-8 mapping in glyph 0 (segment at byte 36)",
    )
  }
}

///|
test "strict decoding rejects trailing data while bitmap reads stay independent" {
  let data = tiny() + b"\xff"
  assert_eq(raster(data, 0), raster(tiny(), 0))
  assert_true((Some(convert(data, Psf2)) catch { _ => None }) is None)
}
