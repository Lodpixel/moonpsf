# 第三方依赖与素材来源

MoonPSF 自有源码采用 [MIT](LICENSE)。仓库以源代码形式提供，构建时由工具链和包管理器提供下列依赖。

| 依赖 | 用途 | 许可依据 |
| --- | --- | --- |
| [moonbitlang/core](https://github.com/moonbitlang/core) | 内置类型、缓冲区、UTF-8、命令行参数及字符串解析 | Apache-2.0，见工具链 `lib/core/moon.mod`、[LICENSE](https://github.com/moonbitlang/core/blob/main/LICENSE) 和 [NOTICE](https://github.com/moonbitlang/core/blob/main/NOTICE) |
| [moonbitlang/x](https://github.com/moonbitlang/x) 0.5.10 | 仅 CLI 使用 `fs` 读写文件 | Apache-2.0，见该版本 `moon.mod` 与 `fs/fs.mbt` 文件头（Copyright 2025 International Digital Economy Academy） |

分发编译产物前，应按实际使用的版本复核所含组件，随包附上 [Apache-2.0 许可文本](https://www.apache.org/licenses/LICENSE-2.0.txt)、适用的版权声明及上游 NOTICE。项目的 MIT 许可仅覆盖本项目自有部分。

## 参考资料和测试数据

- 编解码依据 [kbd PSF 格式说明](https://github.com/legionus/kbd/blob/master/docs/doc/font-formats/font-formats-1.html) 独立实现。`tests/corpus.py` 调用系统的 `psfgettable` 对照映射，运行库及 CLI 不链接 kbd。
- `examples/demo.py` 生成自绘样例，单元测试使用手工构造的字节。外部字体由测试者在本机提供，不随仓库分发。若另行发布字体或预览图，需核对对应字体的许可。
- Python 脚本仅使用标准库。GitHub Actions 的检出步骤及工具链安装脚本仅用于构建，不打包进 MoonPSF。
