///|
test "parse_timestamp 基本与非法输入" {
  assert_eq(parse_timestamp("00:00:01,500"), 1500)
  assert_eq(parse_timestamp("01:02:03,004"), 3723004)
  assert_eq(parse_timestamp(" 00:00:00,000 "), 0)
  assert_eq(parse_timestamp("00:60:00,000"), -1)
  assert_eq(parse_timestamp("00:00:60,000"), -1)
  assert_eq(parse_timestamp("0:00:01,500"), -1)
  assert_eq(parse_timestamp("ab:cd:ef,ghi"), -1)
  assert_eq(parse_timestamp(""), -1)
}

///|
test "format_timestamp 与往返一致" {
  assert_eq(format_timestamp(0), "00:00:00,000")
  assert_eq(format_timestamp(1500), "00:00:01,500")
  assert_eq(format_timestamp(3723004), "01:02:03,004")
  assert_eq(format_timestamp(-500), "00:00:00,000")
  assert_eq(parse_timestamp(format_timestamp(86399999)), 86399999)
}

///|
test "parse_srt 解析多条与多行文本" {
  let content = "1\n00:00:01,000 --> 00:00:03,500\n快点跟上啊\n\n" +
    "2\n00:00:04,000 --> 00:00:06,000\n第一行\n第二行\n\n" +
    "3\n00:01:00,250 --> 00:01:02,000\n回家吃饭了\n"
  let cues = parse_srt(content)
  assert_eq(cues.length(), 3)
  assert_eq(cues[0].start_ms, 1000)
  assert_eq(cues[0].end_ms, 3500)
  assert_eq(cues[0].text, "快点跟上啊")
  assert_eq(cues[1].text, "第一行\n第二行")
  assert_eq(cues[2].start_ms, 60250)
}

///|
test "parse_srt 跳过坏块且容忍无序号" {
  let content = "这不是字幕\n\n00:00:02,000 --> 00:00:03,000\n只有这一条\n\n" +
    "9\nxx:xx:xx,xxx --> yy:yy:yy,yyy\n坏时间轴\n"
  let cues = parse_srt(content)
  assert_eq(cues.length(), 1)
  assert_eq(cues[0].text, "只有这一条")
  assert_eq(parse_srt("").length(), 0)
}

///|
test "shift_cues 平移与钳制" {
  let cues = parse_srt("1\n00:00:01,000 --> 00:00:02,000\n甲\n")
  let later = shift_cues(cues, 500)
  assert_eq(later[0].start_ms, 1500)
  assert_eq(later[0].end_ms, 2500)
  let earlier = shift_cues(cues, -5000)
  assert_eq(earlier[0].start_ms, 0)
  assert_eq(earlier[0].end_ms, 0)
}

///|
test "validate_cues 检出重叠倒置空文本" {
  let ok = parse_srt(
    "1\n00:00:01,000 --> 00:00:02,000\n甲\n\n2\n00:00:02,000 --> 00:00:03,000\n乙\n",
  )
  assert_eq(validate_cues(ok).length(), 0)
  let bad : Array[Cue] = [
    { start_ms: 1000, end_ms: 3000, text: "甲", },
    { start_ms: 2000, end_ms: 2500, text: "乙", },
    { start_ms: 1500, end_ms: 1400, text: "", },
  ]
  let issues = validate_cues(bad)
  assert_eq(issues.length(), 4)
}

///|
test "render_srt 往返一致" {
  let content = "1\n00:00:01,000 --> 00:00:03,500\n快点跟上啊\n\n" +
    "2\n00:00:04,000 --> 00:00:06,000\n回家吃饭了\n\n"
  assert_eq(render_srt(parse_srt(content)), content)
}

///|
test "total_duration_ms 与 find_cue_at" {
  let cues = parse_srt(
    "1\n00:00:01,000 --> 00:00:03,000\n甲\n\n2\n00:00:05,000 --> 00:00:07,500\n乙\n",
  )
  assert_eq(total_duration_ms(cues), 7500)
  assert_eq(total_duration_ms([]), 0)
  assert_eq(find_cue_at(cues, 1000), 0)
  assert_eq(find_cue_at(cues, 2999), 0)
  assert_eq(find_cue_at(cues, 3000), -1)
  assert_eq(find_cue_at(cues, 6000), 1)
  assert_eq(find_cue_at(cues, 99999), -1)
}
