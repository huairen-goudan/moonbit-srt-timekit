///|
/// 演示：解析一段 SRT、整体延后 500 毫秒、校验并重新渲染。
fn main {
  let sample = "1\n00:00:01,000 --> 00:00:03,500\n快点跟上啊\n\n" +
    "2\n00:00:04,000 --> 00:00:06,000\n回家吃饭了\n\n"
  let cues = @lib.parse_srt(sample)
  let shifted = @lib.shift_cues(cues, 500)
  println(
    "共 " +
    shifted.length().to_string() +
    " 条字幕，总时长 " +
    @lib.total_duration_ms(shifted).to_string() +
    " 毫秒",
  )
  println(
    "校验问题数：" + @lib.validate_cues(shifted).length().to_string(),
  )
  println("延后 500 毫秒后：")
  println(@lib.render_srt(shifted))
}
