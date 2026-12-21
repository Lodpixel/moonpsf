///|
fn decimal(text : String) -> Int32 raise {
  guard !text.is_empty() && text.all(c => c.is_ascii_digit()) else {
    fail("Expected a non-negative decimal integer")
  }
  @string.parse_int(text, radix=10) catch {
    _ => fail("Number exceeds 2147483647")
  }
}

///|
fn code(n : Int32) -> String {
  "U+" + n.to_string(radix=16).to_upper().pad_start(4, '0')
}

///|
fn run(args : Array[String]) -> Unit raise {
  let json = args.length() > 1 && args[1] == "--json"
  if json {
    ignore(args.remove(1))
    guard args.length() > 1 &&
      ["info", "coverage", "diff", "lookup", "missing"].contains(args[1]) else {
      fail("--json supports info, coverage, diff, lookup and missing")
    }
  }
  match args {
    [_, "info", path] => {
      let data = @fs.read_file_to_bytes(path)
      let h = @psf.inspect(data)
      let mapped = @psf.mappings(data) is Some(_)
      let name = if h.format == Psf1 { "PSF1" } else { "PSF2" }
      if json {
        let result : Json = {
          "format": @json.to_json(name),
          "glyphs": @json.to_json(h.count),
          "width": @json.to_json(h.width),
          "height": @json.to_json(h.height),
          "unicode": @json.to_json(mapped),
        }
        println(result.stringify())
        return
      }
      println(
        "\{name} \{h.count} glyphs \{h.width}x\{h.height} unicode=\{mapped}",
      )
    }
    [_, "missing", path, text] => {
      let idx = @psf.index(@fs.read_file_to_bytes(path))
      if json {
        println(
          @json.to_json(idx.missing(text).map(c => c.to_int())).stringify(),
        )
        return
      }
      for c in idx.missing(text) {
        println("U+" + c.to_int().to_string(radix=16))
      }
    }
    [_, "lookup", path, text] => {
      let ids = @psf.index(@fs.read_file_to_bytes(path)).lookup(text)
      if json {
        println(@json.to_json(ids).stringify())
      } else {
        for id in ids {
          println(id)
        }
      }
    }
    [_, "coverage", path] => {
      let s = @psf.index(@fs.read_file_to_bytes(path)).coverage()
      if json {
        println(@json.to_json(s).stringify())
        return
      }
      println(
        "mapped=\{s.mapped_glyphs}/\{s.glyphs} scalars=\{s.scalars} sequences=\{s.sequences}",
      )
      for r in s.ranges {
        println(
          if r.first == r.last {
            code(r.first)
          } else {
            code(r.first) + ".." + code(r.last)
          },
        )
      }
    }
    [_, "coverage", path, text] => {
      let s = @psf.index(@fs.read_file_to_bytes(path)).text_coverage(text)
      if json {
        println(@json.to_json(s).stringify())
        return
      }
      let rate = match s.percent {
        Some(n) => "\{n}%"
        None => "n/a"
      }
      println("covered=\{s.covered}/\{s.total} (\{rate})")
      for c in s.missing {
        println(code(c))
      }
    }
    [_, "diff", a, b] => {
      let d = @psf.compare_fonts(
        @fs.read_file_to_bytes(a),
        @fs.read_file_to_bytes(b),
      )
      if json {
        println(@json.to_json(d).stringify())
        return
      }
      println(
        "glyphs=\{d.before_count}->\{d.after_count} format_changed=\{d.format_changed} dimensions_changed=\{d.dimensions_changed} table_presence_changed=\{d.table_presence_changed}",
      )
      println("bitmap_changed=" + @json.to_json(d.bitmap_changed).stringify())
      println("mapping_changed=" + @json.to_json(d.mapping_changed).stringify())
    }
    [_, "atlas", path] => println(@psf.atlas(@fs.read_file_to_bytes(path)))
    [_, "atlas", path, cols] =>
      println(@psf.atlas(@fs.read_file_to_bytes(path), columns=decimal(cols)))
    [_, "svg", path, id] => {
      let n = decimal(id)
      println(@psf.svg(@fs.read_file_to_bytes(path), n))
    }
    [_, "convert", path, target, dest] => {
      let format : @psf.Format = match target {
        "1" => Psf1
        "2" => Psf2
        _ => fail("Expected 1 or 2")
      }
      let bytes = @psf.convert(@fs.read_file_to_bytes(path), format)
      @fs.write_file(dest, bytes, create_mode=CreateNew)
    }
    _ =>
      fail(
        "moonpsf [--json] info FILE | coverage FILE [TEXT] | diff BEFORE AFTER | lookup/missing FILE TEXT | svg FILE ID | atlas FILE [COLUMNS] | convert FILE 1/2 NEWFILE",
      )
  }
}

///|
fn main {
  try run(@env.args()) catch {
    @psf.Invalid(reason) => eprintln("moonpsf: \{reason}")
    e => eprintln(e)
  } noraise {
    _ => return
  }
  @env.exit(2)
}
