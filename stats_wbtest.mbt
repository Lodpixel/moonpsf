///|
test "coverage deduplicates scalars and distinguishes sequence-only keys" {
  let t = mappings(legacy()).unwrap()
  t[1] = { aliases: ['B', 'A', '😀'], sequences: ["A\u030a", "C"], }
  let idx = index(encode(legacy(), Psf2, Some(t)))
  let stats = idx.coverage()
  assert_eq(stats.mapped_glyphs, 2)
  assert_eq(stats.scalars, 4)
  assert_eq(stats.sequences, 1)
  assert_eq(stats.ranges, [
    { first: 65, last: 67, },
    { first: 128512, last: 128512, },
  ])
  let sample = idx.text_coverage("A😀A\u030aZ")
  assert_eq(sample.missing, [778, 90])
  assert_eq(sample.percent, Some(50.0))
  assert_true(idx.text_coverage("").percent is None)
  assert_eq(index(tiny(flags=1) + b"\xff").coverage().ranges, [])
}

///|
test "slot comparison separates format, mapping, bitmap and length changes" {
  let same = compare_fonts(legacy(), convert(legacy(), Psf2))
  assert_true(same.format_changed)
  assert_eq(same.mapping_changed, [])
  assert_eq(same.bitmap_changed, [])
  let changed = legacy().to_array()
  changed[5] = 1
  changed[260] = 66
  let diff = compare_fonts(legacy(), Bytes::from_array(changed))
  assert_eq(diff.bitmap_changed, [1])
  assert_eq(diff.mapping_changed, [0])
  let extra = compare_fonts(tiny(flags=1) + b"\xff", field(16, 2) + b"\x00\x00")
  assert_true(extra.table_presence_changed)
  assert_eq(extra.after_count, 2)
  assert_eq(extra.mapping_changed, [0])
  assert_eq(extra.bitmap_changed, [])
  assert_true(compare_fonts(tiny(), legacy()).dimensions_changed)
}
