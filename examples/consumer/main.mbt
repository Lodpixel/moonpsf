///|
// A one-glyph PSF2 file: a 5x7 A, followed by its Unicode alias.
fn demo() -> Bytes {
  b"\x72\xb5\x4a\x86\x00\x00\x00\x00\x20\x00\x00\x00\x01\x00\x00\x00" +
  b"\x01\x00\x00\x00\x07\x00\x00\x00\x07\x00\x00\x00\x05\x00\x00\x00" +
  b"\x70\x88\x88\xf8\x88\x88\x88A\xff"
}

///|
fn report(data : Bytes) -> Unit raise @psf.FontError {
  let h = @psf.inspect(data)
  println("size=\{h.width}x\{h.height}")
  let idx = @psf.index(data)
  let result = idx.text_coverage("ABA")
  println("covered=\{result.covered}/\{result.total}")
  if idx.lookup("A") is [id, ..] {
    for row in @psf.raster(data, id) {
      println(row)
    }
  }
}

///|
fn main {
  report(demo()) catch {
    @psf.Invalid(reason) => eprintln(reason)
  }
}
