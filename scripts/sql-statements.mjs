// Supports DELIMITER, quoted strings, and inline SQL comments.
export function statements(source) {
  let delimiter = ";",
    buffer = "",
    quote = null,
    lineComment = false,
    block = false;
  const out = [];
  for (let i = 0; i < source.length; i++) {
    if (
      !quote &&
      !block &&
      !lineComment &&
      (i === 0 || source[i - 1] === "\n")
    ) {
      const m = source.slice(i).match(/^\s*DELIMITER\s+(\S+)[^\n]*\n/i);
      if (m) {
        delimiter = m[1];
        i += m[0].length - 1;
        continue;
      }
    }
    const c = source[i],
      n = source[i + 1];
    if (lineComment) {
      if (c === "\n") {
        lineComment = false;
        buffer += "\n";
      }
      continue;
    }
    if (block) {
      if (c === "*" && n === "/") {
        block = false;
        i++;
        buffer += " ";
      }
      continue;
    }
    if (quote) {
      buffer += c;
      if (c === "\\" && n) {
        buffer += n;
        i++;
      } else if (c === quote) {
        if (n === quote) {
          buffer += n;
          i++;
        } else quote = null;
      }
      continue;
    }
    if (c === "-" && n === "-" && /\s/.test(source[i + 2] ?? "")) {
      lineComment = true;
      i++;
      continue;
    }
    if (c === "#") {
      lineComment = true;
      continue;
    }
    if (c === "/" && n === "*") {
      block = true;
      i++;
      continue;
    }
    if (source.startsWith(delimiter, i)) {
      if (buffer.trim()) out.push(buffer.trim());
      buffer = "";
      i += delimiter.length - 1;
      continue;
    }
    if (["\x27", "\x22", "`"].includes(c)) quote = c;
    buffer += c;
  }
  if (buffer.trim()) throw new Error("SQL thiếu delimiter kết thúc.");
  return out;
}
