///|
type Hits = Map[String, Array[Int32]]

///|
/// Exact Unicode keys mapped to zero-based glyph slots. Create with `index`.
struct Index {
  entries : Array[Mapping]
  hits : Hits
}

///|
fn register(hits : Hits, key : String, index : Int32) -> Unit {
  match hits.get(key) {
    None => hits[key] = [index]
    Some(ids) => if ids[ids.length() - 1] != index { ids.push(index) }
  }
}

///|
/// Build an exact-match index. A font without a table has no known encoding.
pub fn index(data : Bytes) -> Index raise FontError {
  guard mappings(data) is Some(entries) else {
    raise Invalid("No Unicode table")
  }
  let hits : Hits = Map([])
  for i, entry in entries {
    for c in entry.aliases {
      register(hits, c.to_string(), i)
    }
    for s in entry.sequences {
      register(hits, s, i)
    }
  }
  { entries, hits, }
}

///|
/// Find an exact scalar or sequence without normalization. Returns a fresh
/// array of distinct slot numbers in file order, empty if the key is absent.
pub fn Index::lookup(self : Index, text : String) -> Array[Int32] {
  match self.hits.get(text) {
    Some(ids) => ids.copy()
    None => []
  }
}

///|
/// Copy one slot's aliases and sequences, or return None for an invalid ID.
/// Editing this copy does not change the index or the underlying font.
pub fn Index::mapping(self : Index, id : Int32) -> Mapping? {
  guard id >= 0 && id < self.entries.length() else { return None }
  let m = self.entries[id]
  Some({ aliases: m.aliases.copy(), sequences: m.sequences.copy(), })
}
