///|
/// Inclusive Unicode scalar interval.
#derive(Debug, Eq, @json.ToJson)
pub struct CodeRange {
  first : Int32
  last : Int32
}

///|
/// Counts distinct scalar keys and multi-scalar keys separately.
#derive(Debug, Eq, @json.ToJson)
pub struct Coverage {
  glyphs : Int32
  mapped_glyphs : Int32
  scalars : Int32
  sequences : Int32
  ranges : Array[CodeRange]
}

///|
/// Summarize distinct keys and sorted inclusive scalar ranges. Single-scalar
/// sequences count as scalars; duplicate keys count once across all glyphs.
pub fn Index::coverage(self : Index) -> Coverage {
  let mut mapped = 0
  for m in self.entries {
    if !m.aliases.is_empty() || !m.sequences.is_empty() {
      mapped += 1
    }
  }
  let codes : Array[Int32] = []
  for key, _ in self.hits {
    if key.char_length_eq(1) {
      for c in key {
        codes.push(c.to_int())
      }
    }
  }
  codes.sort()
  let ranges : Array[CodeRange] = []
  let mut start = 0
  for i, code in codes {
    if i + 1 == codes.length() || codes[i + 1] != code + 1 {
      ranges.push({ first: codes[start], last: code, })
      start = i + 1
    }
  }
  {
    glyphs: self.entries.length(),
    mapped_glyphs: mapped,
    scalars: codes.length(),
    sequences: self.hits.length() - codes.length(),
    ranges,
  }
}

///|
/// Coverage of distinct input scalars. Empty input has no percentage.
#derive(Debug, @json.ToJson)
pub struct TextCoverage {
  total : Int32
  covered : Int32
  percent : Double?
  missing : Array[Int32]
}

///|
/// Measure coverage of distinct input scalars, ignoring multi-scalar mappings.
/// Missing code points are in first-seen order. Percent is 0–100 or None
/// for an empty string.
pub fn Index::text_coverage(self : Index, text : String) -> TextCoverage {
  let seen : Map[Char, Bool] = Map([])
  let missing = []
  for c in text {
    if !seen.contains(c) {
      seen[c] = true
      if !self.hits.contains(c.to_string()) {
        missing.push(c.to_int())
      }
    }
  }
  let total = seen.length()
  let covered = total - missing.length()
  let percent = if total == 0 {
    None
  } else {
    Some(100.0 * covered.to_double() / total.to_double())
  }
  { total, covered, percent, missing, }
}

///|
/// Compare by slot. Bitmap differences include padding bits. Mapping order
/// and the distinction between an absent table and empty entries are preserved.
#derive(Debug, Eq, @json.ToJson)
pub struct Difference {
  before_count : Int32
  after_count : Int32
  dimensions_changed : Bool
  format_changed : Bool
  table_presence_changed : Bool
  bitmap_changed : Array[Int32]
  mapping_changed : Array[Int32]
}

///|
/// Changed slot lists cover the common prefix only. Extra slots follow it.
pub fn compare_fonts(
  before : Bytes,
  after : Bytes,
) -> Difference raise FontError {
  let a = inspect(before)
  let b = inspect(after)
  let left = mappings(before)
  let right = mappings(after)
  let bitmap_changed = []
  let mapping_changed = []
  let dimensions_changed = a.width != b.width || a.height != b.height
  for i in 0..<(if a.count < b.count { a.count } else { b.count }) {
    if dimensions_changed || bitmap(before, a, i) != bitmap(after, b, i) {
      bitmap_changed.push(i)
    }
    match (left, right) {
      (Some(l), Some(r)) => if l[i] != r[i] { mapping_changed.push(i) }
      (None, None) => ()
      _ => mapping_changed.push(i)
    }
  }
  {
    before_count: a.count,
    after_count: b.count,
    dimensions_changed,
    format_changed: a.format != b.format,
    table_presence_changed: a.has_table != b.has_table,
    bitmap_changed,
    mapping_changed,
  }
}
