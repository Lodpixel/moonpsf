///|
fn run(args : Array[String]) -> Unit raise {
  match args {
    [_, "info", path] => {
      let data = @fs.read_file_to_bytes(path)
      let h = @psf.inspect(data)
      let mapped = @psf.mappings(data) is Some(_)
      let name = if h.format == Psf1 { "PSF1" } else { "PSF2" }
      println(
        "\{name} \{h.count} glyphs \{h.width}x\{h.height} unicode=\{mapped}",
      )
    }
    [_, "missing", path, text] => {
      let idx = @psf.index(@fs.read_file_to_bytes(path))
      for c in idx.missing(text) {
        println("U+" + c.to_int().to_string(radix=16))
      }
    }
    [_, "lookup", path, text] =>
      for id in @psf.index(@fs.read_file_to_bytes(path)).lookup(text) {
        println(id)
      }
    [_, "svg", path, id] => {
      guard @json.parse(id) is Number(n, ..) &&
        n >= 0 &&
        n <= 2147483647.0 &&
        n.to_int().to_double() == n else {
        fail("Invalid glyph number")
      }
      println(@psf.svg(@fs.read_file_to_bytes(path), n.to_int()))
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
        "moonpsf info FILE | lookup/missing FILE TEXT | svg FILE ID | convert FILE 1/2 NEWFILE",
      )
  }
}

///|
fn main {
  run(@env.args()) catch {
    e => {
      println(e)
      @env.exit(2)
    }
  }
}
