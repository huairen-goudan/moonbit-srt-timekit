# moonbit-srt-timekit

用 MoonBit 写的 SRT 字幕时间轴工具库：解析、平移、校验、渲染，一套搞定。

## 为什么做这个

剪短视频时字幕和画面对不上是常事：整条字幕早了或晚了几百毫秒、
几条字幕时间重叠、顺序写反。这个库把最常用的几件事做成可复用的
MoonBit 函数，零第三方依赖，可运行、可测试。

## 功能

- `parse_timestamp` / `format_timestamp`：`"HH:MM:SS,mmm"` 与毫秒数互转，非法输入返回 -1 / 钳制为 0。
- `parse_srt`：解析完整 SRT 文本为 `Array[Cue]`。序号行可有可无，
  坏时间轴块自动跳过，多行文本以 `\n` 连接。
- `shift_cues`：整体平移时间轴（毫秒，可为负），早于 0 的时间钳制为 0。
- `validate_cues`：检出结束不晚于开始、与上一条重叠、顺序倒置、空文本，
  返回中文问题说明数组，空数组表示无问题。
- `render_srt`：把字幕列表渲染回标准 SRT 文本，与解析往返一致。
- `total_duration_ms` / `find_cue_at`：总时长与按时刻查当前字幕。

## 用法

```moonbit
let cues = @lib.parse_srt("1\n00:00:01,000 --> 00:00:03,500\n快点跟上啊\n")
let shifted = @lib.shift_cues(cues, 500)   // 整体延后 500 毫秒
let issues = @lib.validate_cues(shifted)   // [] 表示没问题
println(@lib.render_srt(shifted))
```

## 运行示例

需要先安装 MoonBit 工具链（https://www.moonbitlang.com/download），然后：

```bash
moon run cmd/main
```

预期输出（节选）：

```text
共 2 条字幕，总时长 6500 毫秒
校验问题数：0
延后 500 毫秒后：
1
00:00:01,500 --> 00:00:04,000
快点跟上啊
```

## 运行测试

```bash
moon test
```

测试覆盖：时间戳解析/格式化与往返、多条与多行字幕解析、坏块跳过、
平移钳制、重叠/倒置/空文本校验、渲染往返、总时长与时刻查找。

## 许可证

MIT，见 [LICENSE](LICENSE)。

## 说明

本项目为 MoonBit 线上开源黑客松参赛项目，AI 辅助编写代码与文档，
选题、边界与质量由参赛者确认。
