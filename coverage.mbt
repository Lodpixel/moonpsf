///|
/// Check individual Unicode scalars in first occurrence order, without shaping.
pub fn Index::missing(self : Index, text : String) -> Array[Char] {
  let seen : Map[Char, Bool] = Map([])
  let result = []
  for c in text {
    if !seen.contains(c) && !self.hits.contains(c.to_string()) {
      seen[c] = true
      result.push(c)
    }
  }
  result
}
