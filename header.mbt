///|
/// Supported console font containers: PSF1 and PSF2 version zero.
#derive(Debug, Eq)
pub(all) enum Format {
  Psf1
  Psf2
}

///|
/// Invalid data, unsupported conversion, invalid slot or exceeded preview budget.
/// The string is a diagnostic for humans, not a stable error code.
#derive(Debug)
pub(all) suberror FontError {
  Invalid(String)
}

///|
/// Bitmap offset and per-glyph size are measured in bytes. `sequences` means
/// the header permits sequences, not that any occur in the table.
#derive(Debug)
pub struct Header {
  format : Format
  offset : Int32
  count : Int32
  width : Int32
  height : Int32
  size : Int32
  has_table : Bool
  sequences : Bool
}

///|
// Called only after checking the minimum PSF2 header length.
fn le(data : Bytes, i : Int32) -> Int32 raise FontError {
  guard data[i + 3] < 128 else {
    raise Invalid("PSF2 field at byte \{i} exceeds signed 32-bit range")
  }
  data[i].to_int() |
  (data[i + 1].to_int() << 8) |
  (data[i + 2].to_int() << 16) |
  (data[i + 3].to_int() << 24)
}

///|
/// Validate header and bitmap bounds without decoding the Unicode table.
pub fn inspect(data : Bytes) -> Header raise FontError {
  let h : Header = if data.has_prefix(b"\x36\x04") {
    guard data.length() >= 4 else { raise Invalid("Short PSF1 header") }
    let mode = data[2].to_int()
    let height = data[3].to_int()
    guard mode <= 5 && height > 0 else {
      raise Invalid("Invalid PSF1 mode or height")
    }
    {
      format: Psf1,
      offset: 4,
      count: if mode % 2 == 0 {
        256
      } else {
        512
      },
      width: 8,
      height,
      size: height,
      has_table: mode >= 2,
      sequences: mode >= 4,
    }
  } else {
    guard data.has_prefix(b"\x72\xb5\x4a\x86") else {
      raise Invalid("Expected PSF1 or PSF2 magic")
    }
    guard data.length() >= 32 else {
      raise Invalid("Short PSF2 header (expected 32 bytes)")
    }
    let offset = le(data, 8)
    let flags = le(data, 12)
    let version = le(data, 4)
    guard version == 0 else {
      raise Invalid("Unsupported PSF2 version \{version}")
    }
    guard offset >= 32 && offset <= data.length() else {
      raise Invalid("Invalid PSF2 bitmap offset \{offset}")
    }
    guard flags <= 1 else { raise Invalid("Unsupported PSF2 flags \{flags}") }
    let count = le(data, 16)
    let size = le(data, 20)
    let height = le(data, 24)
    let width = le(data, 28)
    guard count > 0 &&
      height > 0 &&
      width > 0 &&
      size % height == 0 &&
      size / height == (width - 1) / 8 + 1 else {
      raise Invalid("Invalid PSF2 bitmap dimensions")
    }
    {
      format: Psf2,
      offset,
      count,
      width,
      height,
      size,
      has_table: flags == 1,
      sequences: flags == 1,
    }
  }
  // Both offsets are in bounds and size is positive. Check by division
  // before any caller multiplies count by size in signed 32-bit arithmetic.
  let available = (data.length() - h.offset) / h.size
  guard h.count <= available else {
    raise Invalid(
      "Truncated bitmap: expected \{h.count} glyphs, found \{available}",
    )
  }
  h
}
