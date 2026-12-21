# MoonPSF

用 MoonBit 读写 Linux 控制台点阵字体（PC Screen Font）。库直接处理解压后的 `Bytes`，不访问控制台；native CLI 使用 `moonbitlang/x/fs` 读写文件。支持 PSF1 和 PSF2 version 0。

## 在其他 MoonBit 项目中使用

当前是发布前版本，`Lodpixel/moonpsf` 为候选模块名。尚未发布到 Mooncakes，使用本地 `moon.work` 引用源码。以下命令从仓库根目录运行，创建临时工作区，不修改现有项目：

```sh
work=$(mktemp -d)
cp -R examples/consumer "$work/app"
mkdir "$work/library"
moon package --target-dir "$work/artifacts"
unzip -q "$work"/artifacts/publish/*.zip -d "$work/library"
printf 'members = ["app", "library"]\n' > "$work/moon.work"
(cd "$work/app" && moon run . --target native)
```

[独立示例](examples/consumer/main.mbt) 从内嵌 PSF2 数据读取字形，输出 `size=5x7`、`covered=1/2` 和字母 A 的点阵。也可直接运行 `python3 tests/consumer.py`，它会打包、解压、编译独立模块并核对完整输出。工作区优先解析本地模块，不需要 Mooncakes 登录。

接入自己的应用时，让工作区包含应用和库两个目录，在应用的 `moon.mod` 的 `import` 块中添加 `"Lodpixel/moonpsf@0.1.0"`，在使用它的 `moon.pkg` 的 `import` 块中添加 `"Lodpixel/moonpsf" @psf`。详见 [示例模块](examples/consumer/moon.mod) 和 [包配置](examples/consumer/moon.pkg)。

## 完整字体图集

![MoonPSF 自绘数字图集](examples/digits.svg)

`atlas FILE [COLUMNS]` 按编号排列所有字形，默认 16 列，可用于无映射表的字体。每格四周各留一个像素，悬停显示编号。以下命令可在快速体验的环境中重现上图：

```sh
python3 examples/digits.py > "$tmp/digits.psf"
"$psf" atlas "$tmp/digits.psf" 10 > "$tmp/digits.svg"
```

库接口 `@psf.atlas(data, columns=10)` 默认限制整个画布为 1,048,576 像素，含边距和末行空格；可通过 `max_pixels` 调整。

## 快速体验

在仓库根目录使用 MoonBit 工具链、C 编译器和 Python 3 运行。示例生成一个自绘字形，不依赖系统字体。

```sh
moon build
psf=_build/native/debug/build/cmd/moonpsf/moonpsf.exe
tmp=$(mktemp -d)
python3 examples/demo.py > "$tmp/demo.psf"
"$psf" info "$tmp/demo.psf"
"$psf" lookup "$tmp/demo.psf" A        # 0
"$psf" missing "$tmp/demo.psf" ABBA   # U+42
"$psf" svg "$tmp/demo.psf" 0 > "$tmp/A.svg"
"$psf" convert "$tmp/demo.psf" 2 "$tmp/copy.psf"
```

打开 `A.svg` 查看预览。对于 `.psf.gz`，先用 `gzip -dc font.psf.gz > "$tmp/font.psf"` 解压。`convert` 第三个参数是目标版本（1 或 2），输出文件必须尚不存在。`svg` 接受从 0 开始的十进制整数编号。执行成功返回 0，参数、格式及文件错误返回 2。错误信息写入 stderr，stdout 仅用于命令结果。

## 字符覆盖与字体比较

先运行快速体验中的构建命令并生成上面的 `digits.psf`。示例字体只包含数字 0–9。

```sh
"$psf" coverage "$tmp/digits.psf"
# mapped=10/10 scalars=10 sequences=0
# U+0030..U+0039
"$psf" --json coverage "$tmp/digits.psf" '1112°C'
# {"total":4,"covered":2,"percent":50,"missing":[176,67]}
"$psf" diff "$tmp/demo.psf" "$tmp/copy.psf"
```

- `coverage FILE` / `Index::coverage()`：报告有映射的字形比例、不同单码点和多码点键的数量，合并连续码点为闭区间。无映射表时返回错误。
- `coverage FILE TEXT` / `Index::text_coverage(text)`：按不同码点计算覆盖率，不进行组合或归一化。示例中 `1` 只计算一次，`°` 和 `C` 缺失，因此覆盖率为 2/4。空文本显示 `n/a`，JSON 省略 `percent`。
- `diff BEFORE AFTER` / `compare_fonts(before, after)`：按相同编号比较共有字形。位图比较包含行尾填充位，尺寸变化时所有共有字形均视为改变。映射比较保留别名及序列的顺序，表从无到有或从有到无会标记所有共有编号。新增或删除的尾部编号由 `before_count` 和 `after_count` 确定。格式变化单独标记，不比较扩展头。发现差异仍返回 0。
- 将 `--json` 放在 `info`、`lookup`、`missing`、`coverage`、`diff` 之前即可获得单个 JSON 结果。`lookup` 输出字形编号数组，`missing` 输出码点数组。JSON 中的码点为十进制整数。

## 库接口

完整签名见 [pkg.generated.mbti](pkg.generated.mbti)。以下示例使用上面的 `@psf` 别名。输入是解压后的 `Bytes`，字形编号从 0 开始，错误可通过 `catch { @psf.Invalid(reason) => ... }` 处理。

```moonbit
fn preview(data : Bytes, text : String) -> String? raise @psf.FontError {
  let ids = @psf.index(data).lookup(text)
  if ids.is_empty() { None } else { Some(@psf.svg(data, ids[0])) }
}
```

- **检查和预览**：`inspect` 校验头部与位图范围；`glyph` 返回原始字节视图，`raster` 按 MSB 优先展开并忽略行尾填充。字形编号从 0 开始。CLI `info` 还会检查完整映射表。
- **字符覆盖**：`index` 需要显式 Unicode 表。`lookup` 精确匹配单字符或完整序列，返回所有匹配编号；`mapping` 反查别名和组合序列。`missing` 按独立 Unicode 标量去重，保留首次出现顺序，不做归一化或文本塑形。
- **重建字体**：`mappings` 返回可编辑的映射表。`encode(data, Psf2, Some(entries))` 保留位图并替换映射，每个字形一项；`None` 移除表。`convert` 解析原表再写出，规范化头部，不保留扩展头字节。PSF1 要求宽 8、高 1–255、256 或 512 个字形，字符须能用 UCS-2 表示且避开 `FFFE`、`FFFF`。不兼容时返回错误。

### 输入与资源限制

- `raster`、`svg` 和 CLI 预览默认每个字形最多 262,144 像素，避免小位图展开为过大的文本或 SVG。库调用可用 `@psf.svg(data, 0, max_pixels=524288)` 调整上限。`glyph` 仍可读取原始位图。CLI 会把整个文件读入内存，此限制仅针对预览。
- `Header.sequences` 表示允许组合序列，不表示表中实际存在序列。PSF1 按严格模式解析：仅模式 4、5 接受序列标记，模式 2、3 中的序列标记会报错，即使部分 kbd 工具能读取它们。
- `mappings` 和 `convert` 校验完整映射表及尾随数据；`encode` 使用传入的替换表，仅校验源文件头与位图。没有映射表时，`index` 返回错误，不假定编号等于字符编码。

## 验证

[GitHub Actions](.github/workflows/ci.yml) 在 main 推送和 PR 时检查格式、类型、公开接口、native CLI 和三个后端的库测试。Wasm GC 测试仅针对核心库，CLI 依赖 native 文件系统接口。真实字体对照需在有 kbd 和字体的环境中另行运行。

```sh
moon fmt --check
moon check
moon test
moon test -p Lodpixel/moonpsf --target js
moon test -p Lodpixel/moonpsf --target wasm-gc
moon build
python3 tests/cli.py
python3 tests/consumer.py
# 可选：需要 Linux kbd 的 psfgettable 和本地压缩字体
python3 tests/corpus.py /usr/share/kbd/consolefonts
```

`tests/corpus.py` 在临时目录将字体重写为 PSF2，原 PSF1 再转回 PSF1。逐次比较尺寸、字形数量、位图字节及 `psfgettable` 的输出，同时检查图集字形数、适用时的覆盖区间统计和转换前后的 `diff`。测试不安装字体，仓库不分发系统字体。

格式参考：[Linux kbd — The PSF file format](https://github.com/legionus/kbd/blob/master/docs/doc/font-formats/font-formats-1.html)。[MIT](LICENSE) · [第三方依赖与素材来源](THIRD_PARTY.md)。
