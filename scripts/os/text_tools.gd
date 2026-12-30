extends RefCounted
## sort, uniq and cut for the virtual shell, used to correlate log lines.

static func run(cmd: String, text: String, flags := "", delim := "\t", field := 0) -> String:
	if text == "":
		return ""
	var lines := Array(text.trim_suffix("\n").split("\n"))
	var out: Array = []
	match cmd:
		"sort":
			if "n" in flags:
				lines.sort_custom(func(x: String, y: String):
					return x.strip_edges().get_slice(" ", 0).to_int() < y.strip_edges().get_slice(" ", 0).to_int())
			else:
				lines.sort()
			if "r" in flags:
				lines.reverse()
			out = lines
		"uniq":
			var i := 0
			while i < lines.size():
				var n := 1
				while i + n < lines.size() and lines[i + n] == lines[i]:
					n += 1
				out.append("%7d %s" % [n, lines[i]] if "c" in flags else lines[i])
				i += n
		"cut":
			if delim.length() != 1 or field < 1:
				return "cut: usage: cut -d' ' -f1 [file]\n"
			for line: String in lines:
				var parts := line.split(delim)
				if parts.size() == 1:
					out.append(line)
				else:
					out.append(parts[field - 1] if field <= parts.size() else "")
	return "\n".join(PackedStringArray(out)) + "\n"
