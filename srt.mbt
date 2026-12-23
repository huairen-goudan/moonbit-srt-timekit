///|
/// 一条字幕：开始/结束时间（毫秒）与文本（多行文本以 \n 连接）。
#derive(Eq, Debug)
pub(all) struct Cue {
  start_ms : Int32
  end_ms : Int32
  text : String
}

///|
fn digit_value(c : Char) -> Int32 {
  let v = c.to_int() - '0'.to_int()
  if v < 0 || v > 9 {
    -1
  } else {
    v
  }
}

///|
fn two_digits(chars : Array[Char], at : Int32) -> Int32 {
  let a = digit_value(chars[at])
  let b = digit_value(chars[at + 1])
  if a < 0 || b < 0 {
    -1
  } else {
    a * 10 + b
  }
}

///|
/// 解析 SRT 时间戳 "HH:MM:SS,mmm"，成功返回毫秒数，失败返回 -1。
/// 小时可为任意两位数；分钟、秒必须小于 60。
pub fn parse_timestamp(s : String) -> Int32 {
  let chars = s.trim().to_owned().to_array()
  if chars.length() != 12 {
    return -1
  }
  if chars[2] != ':' || chars[5] != ':' || chars[8] != ',' {
    return -1
  }
  let hours = two_digits(chars, 0)
  let minutes = two_digits(chars, 3)
  let seconds = two_digits(chars, 6)
  let m1 = digit_value(chars[9])
  let m2 = digit_value(chars[10])
  let m3 = digit_value(chars[11])
  if hours < 0 ||
    minutes < 0 ||
    minutes >= 60 ||
    seconds < 0 ||
    seconds >= 60 ||
    m1 < 0 ||
    m2 < 0 ||
    m3 < 0 {
    return -1
  }
  ((hours * 60 + minutes) * 60 + seconds) * 1000 + m1 * 100 + m2 * 10 + m3
}

///|
fn pad(value : Int32, width : Int32) -> String {
  let mut text = value.to_string()
  while text.length() < width {
    text = "0" + text
  }
  text
}

///|
/// 把毫秒数格式化为 SRT 时间戳 "HH:MM:SS,mmm"。负数按 0 处理。
pub fn format_timestamp(ms : Int32) -> String {
  let total = if ms < 0 { 0 } else { ms }
  let millis = total % 1000
  let seconds = total / 1000 % 60
  let minutes = total / 60000 % 60
  let hours = total / 3600000
  pad(hours, 2) +
  ":" +
  pad(minutes, 2) +
  ":" +
  pad(seconds, 2) +
  "," +
  pad(millis, 3)
}

///|
fn split_lines(content : String) -> Array[String] {
  let out : Array[String] = []
  for part in content.split("\n") {
    out.push(part.to_owned().trim().to_owned())
  }
  out
}

///|
fn parse_timing_line(line : String) -> (Int32, Int32) {
  let parts : Array[String] = []
  for part in line.split("-->") {
    parts.push(part.to_owned())
  }
  if parts.length() != 2 {
    (-1, -1)
  } else {
    (parse_timestamp(parts[0]), parse_timestamp(parts[1]))
  }
}

///|
/// 解析完整 SRT 文本。序号行可有可无；无法识别的时间轴块会被跳过，
/// 文本行原样保留（首尾空白会被去掉），多行文本以 \n 连接。
pub fn parse_srt(content : String) -> Array[Cue] {
  let cues : Array[Cue] = []
  let lines = split_lines(content)
  let mut i = 0
  while i < lines.length() {
    let timing = parse_timing_line(lines[i])
    if timing.0 >= 0 && timing.1 >= 0 {
      let text_lines : Array[String] = []
      i += 1
      while i < lines.length() && lines[i] != "" {
        text_lines.push(lines[i])
        i += 1
      }
      let mut text = ""
      for j, line in text_lines {
        if j > 0 {
          text = text + "\n"
        }
        text = text + line
      }
      cues.push({ start_ms: timing.0, end_ms: timing.1, text, })
    } else {
      i += 1
    }
  }
  cues
}

///|
/// 整体平移字幕时间轴（毫秒，可为负）。平移后早于 0 的时间钳制为 0，
/// 且保证结束时间不早于开始时间。
pub fn shift_cues(cues : Array[Cue], offset_ms : Int32) -> Array[Cue] {
  let out : Array[Cue] = []
  for cue in cues {
    let start = cue.start_ms + offset_ms
    let end = cue.end_ms + offset_ms
    let safe_start = if start < 0 { 0 } else { start }
    let safe_end = if end < safe_start { safe_start } else { end }
    out.push({ start_ms: safe_start, end_ms: safe_end, text: cue.text, })
  }
  out
}

///|
/// 校验字幕列表，返回问题说明数组（空数组表示无问题）：
/// 结束不晚于开始、与上一条重叠、顺序倒置、空文本。
pub fn validate_cues(cues : Array[Cue]) -> Array[String] {
  let issues : Array[String] = []
  for index, cue in cues {
    let label = "第" + (index + 1).to_string() + "条"
    if cue.end_ms <= cue.start_ms {
      issues.push(label + "结束时间不晚于开始时间")
    }
    if cue.text == "" {
      issues.push(label + "文本为空")
    }
    if index > 0 {
      let prev = cues[index - 1]
      if cue.start_ms < prev.start_ms {
        issues.push(label + "开始时间早于上一条，顺序倒置")
      } else if cue.start_ms < prev.end_ms {
        issues.push(label + "与上一条时间重叠")
      }
    }
  }
  issues
}

///|
/// 把字幕列表渲染回标准 SRT 文本（序号从 1 开始，块间空行）。
pub fn render_srt(cues : Array[Cue]) -> String {
  let mut out = ""
  for index, cue in cues {
    out = out +
      (index + 1).to_string() +
      "\n" +
      format_timestamp(cue.start_ms) +
      " --> " +
      format_timestamp(cue.end_ms) +
      "\n" +
      cue.text +
      "\n\n"
  }
  out
}

///|
/// 字幕总时长（最后一条结束时间，毫秒）；空列表返回 0。
pub fn total_duration_ms(cues : Array[Cue]) -> Int32 {
  let mut last = 0
  for cue in cues {
    if cue.end_ms > last {
      last = cue.end_ms
    }
  }
  last
}

///|
/// 查找某时刻（毫秒）正在显示的字幕下标，找不到返回 -1。
pub fn find_cue_at(cues : Array[Cue], at_ms : Int32) -> Int32 {
  for index, cue in cues {
    if at_ms >= cue.start_ms && at_ms < cue.end_ms {
      return index
    }
  }
  -1
}
