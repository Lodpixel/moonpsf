///|
fn emit_char(
  out : @buffer.Buffer,
  format : Format,
  c : Char,
) -> Unit raise FontError {
  if format == Psf1 {
    guard c.to_int() < 0xfffe else {
      raise Invalid("Mapping cannot be encoded in PSF1")
    }
    out.write_uint16_le(c.to_int().to_uint16())
  } else {
    out.write_char_utf8(c)
  }
}

///|
/// Rebuild a canonical file from a bitmap source and replacement Unicode table.
/// Pass None to strip the table, or one Mapping per glyph. The source table
/// is ignored. Sequences must be nonempty; PSF1 rejects non-BMP scalars and
/// U+FFFE/U+FFFF. No resampling or glyph removal is performed.
pub fn encode(
  source : Bytes,
  format : Format,
  table : Array[Mapping]?,
) -> Bytes raise FontError {
  let h = inspect(source)
  let out = Buffer()
  if table is Some(entries) && entries.length() != h.count {
    raise Invalid("Expected one mapping per glyph")
  }
  match format {
    Psf1 => {
      guard h.width == 8 &&
        h.height <= 255 &&
        (h.count == 256 || h.count == 512) else {
        raise Invalid("Bitmap cannot be represented in PSF1")
      }
      let mode = match table {
        None => 0
        Some(t) => if t.any(m => !m.sequences.is_empty()) { 4 } else { 2 }
      }
      out.write_bytesview(b"\x36\x04")
      out.write_byte((mode + h.count / 256 - 1).to_byte())
      out.write_byte(h.height.to_byte())
    }
    Psf2 => {
      out.write_bytesview(b"\x72\xb5\x4a\x86")
      for
        n in [
          0,
          32,
          if table is None {
            0
          } else {
            1
          },
          h.count,
          h.size,
          h.height,
          h.width,
        ] {
        out.write_int_le(n)
      }
    }
  }
  out.write_bytesview(source[h.offset:h.offset + h.count * h.size])
  if table is Some(entries) {
    for entry in entries {
      for c in entry.aliases {
        emit_char(out, format, c)
      }
      for s in entry.sequences {
        guard !s.is_empty() else { raise Invalid("Empty sequence") }
        out.write_byte(0xfe)
        if format == Psf1 {
          out.write_byte(0xff)
        }
        for c in s {
          emit_char(out, format, c)
        }
      }
      out.write_byte(0xff)
      if format == Psf1 {
        out.write_byte(0xff)
      }
    }
  }
  out.to_bytes()
}

///|
/// Validate the entire font and re-encode it, preserving bitmap bytes and
/// Unicode keys but discarding header extensions. PSF1 requires 256 or 512
/// glyphs of width 8 and height 1 through 255, with representable mappings.
pub fn convert(data : Bytes, format : Format) -> Bytes raise FontError {
  encode(data, format, mappings(data))
}
