///|
/// Editable Unicode keys for one glyph. Aliases are individual scalars;
/// each sequence is a separate string. Both arrays may be empty.
#derive(Debug, Eq)
pub(all) struct Mapping {
  aliases : Array[Char]
  sequences : Array[String]
}

///|
fn read_segment(data : BytesView, format : Format) -> String raise FontError {
  match format {
    Psf2 =>
      @utf8.decode(data, ignore_bom=false) catch {
        _ => raise Invalid("Malformed UTF-8 mapping")
      }
    Psf1 => {
      let s = StringBuilder()
      for i = 0; i < data.length(); i = i + 2 {
        let n = data[i].to_int() + (data[i + 1].to_int() << 8)
        guard n.to_char() is Some(c) && !(n >= 0xd800 && n <= 0xdfff) else {
          raise Invalid("Invalid UCS-2 mapping")
        }
        s.write_char(c)
      }
      s.to_string()
    }
  }
}

///|
/// Decode every mapping in glyph order, rejecting malformed or trailing data.
/// None denotes an absent table, distinct from an explicit empty glyph mapping.
pub fn mappings(data : Bytes) -> Array[Mapping]? raise FontError {
  let h = inspect(data)
  let mut start = h.offset + h.count * h.size
  if !h.has_table {
    guard start == data.length() else {
      raise Invalid("Unexpected data after bitmaps")
    }
    return None
  }
  let step = if h.format == Psf1 { 2 } else { 1 }
  guard (data.length() - start) % step == 0 else {
    raise Invalid("Partial UCS-2 unit")
  }
  let result : Array[Mapping] = []
  let mut entry : Mapping = { aliases: [], sequences: [], }
  let mut in_seq = false
  for i = start; i < data.length(); i = i + step {
    let marker = data[i]
    if marker < 0xfe || (step == 2 && data[i + 1] != 0xff) {
      continue
    }
    let text = read_segment(data[start:i], h.format) catch {
      Invalid(reason) =>
        raise Invalid(
          "\{reason} in glyph \{result.length()} (segment at byte \{start})",
        )
    }
    if in_seq {
      guard !text.is_empty() else {
        raise Invalid("Empty sequence at byte \{start}")
      }
      entry.sequences.push(text)
    } else {
      for c in text {
        entry.aliases.push(c)
      }
    }
    start = i + step
    in_seq = marker == 0xfe
    if in_seq {
      guard h.sequences else { raise Invalid("Unexpected sequence marker") }
    } else {
      result.push(entry)
      entry = { aliases: [], sequences: [], }
      guard result.length() < h.count || start == data.length() else {
        raise Invalid("Extra mapping data")
      }
    }
  }
  guard result.length() == h.count else {
    raise Invalid(
      "Incomplete Unicode table: expected \{h.count} entries, found \{result.length()}",
    )
  }
  Some(result)
}
