///|
#derive(Debug, Eq)
pub(all) enum Format {
  Psf1
  Psf2
}

///|
#derive(Debug)
pub(all) suberror FontError {
  Invalid(String)
}

///|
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
    raise Invalid("Field exceeds signed 32-bit range")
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
    guard data.has_prefix(b"\x72\xb5\x4a\x86") && data.length() >= 32 else {
      raise Invalid("Unknown magic or short PSF2 header")
    }
    let offset = le(data, 8)
    let flags = le(data, 12)
    guard le(data, 4) == 0 && offset >= 32 && flags <= 1 else {
      raise Invalid("Unsupported PSF2 header")
    }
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
  guard h.offset <= data.length() &&
    h.count <= (data.length() - h.offset) / h.size else {
    raise Invalid("Truncated bitmap")
  }
  h
}
