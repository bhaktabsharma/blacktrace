extends Control
## In-game desktop: Terminal, Files, Browser, Ops Map, Hacking Group Comms, NetMap, Processes, and Win11 VM.

signal close_requested

const OpsMapUI := preload("res://scripts/os/ops_map_ui.gd")
const Shell := preload("res://scripts/os/shell.gd")
const Sound := preload("res://scripts/sound.gd")
const UITheme := preload("res://scripts/ui_theme.gd")
const WinDesktop := preload("res://scripts/os/windows/win_desktop.gd")

var shell := Shell.new()
var output := RichTextLabel.new()
var prompt := Label.new()
var input := LineEdit.new()
var terminal_app := VBoxContainer.new()
var browser_app := VBoxContainer.new()
var address := LineEdit.new()
var page := RichTextLabel.new()
var files_app := HSplitContainer.new()
var files := ItemList.new()
var preview := TextEdit.new()
var monitor_app := TextEdit.new()
var ops_map_app := OpsMapUI.new()
var groups_app := VBoxContainer.new()
var groups_list := ItemList.new()
var groups_feed := RichTextLabel.new()
var groups_cmd := LineEdit.new()
var win_app := WinDesktop.new()
var here := "/home/trace"
var recall := 0
var click := AudioStreamPlayer.new()
var _cur_chan := "#harbor-ghost"

func _ready() -> void:
	theme = UITheme.build_theme()
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.07, 0.10)
	add_child(bg)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	add_child(margin)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 10)
	margin.add_child(layout)
	for c in [self, bg, margin]:
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 6)
	layout.add_child(bar)
	var brand := Label.new()
	brand.text = "BLACKTRACE OS"
	brand.modulate = Color(0.32, 0.88, 0.96)
	brand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(brand)
	for item in [
		["Terminal", func(): show_app(true)],
		["Files", func(): show_app(false)],
		["Browser", show_browser],
		["Ops Map", show_ops_map],
		["Groups", show_groups],
		["NetMap", func(): _show_monitor("netmap")],
		["Processes", func(): _show_monitor("ps")],
		["Win11 VM", show_windows],
		["Leave [Esc]", func(): close_requested.emit()],
	]:
		var button := Button.new()
		button.text = item[0]
		button.pressed.connect(item[1])
		bar.add_child(button)
	for app in [terminal_app, files_app, browser_app, ops_map_app, groups_app, monitor_app, win_app]:
		app.size_flags_vertical = Control.SIZE_EXPAND_FILL
		layout.add_child(app)
	monitor_app.editable = false
	output.size_flags_vertical = Control.SIZE_EXPAND_FILL
	output.scroll_following = true
	output.selection_enabled = true
	output.add_theme_color_override("default_color", Color(0.84, 0.94, 0.88))
	output.add_text("BLACKTRACE Linux. Type help, mail, opsmap, comms, or challenges\n")
	terminal_app.add_child(output)
	var row := HBoxContainer.new()
	terminal_app.add_child(row)
	row.add_child(prompt)
	prompt.text = shell.prompt()
	prompt.modulate = Color(0.35, 0.92, 0.72)
	input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	input.set("keep_editing_on_text_submit", true)
	input.text_submitted.connect(submit)
	input.gui_input.connect(_key)
	row.add_child(input)
	for c in [files, preview]:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		files_app.add_child(c)
	preview.editable = false
	files.item_activated.connect(_open)
	click.stream = Sound.make(0.025, 220.0, 0.9, 0.12)
	add_child(click)
	input.text_changed.connect(func(_text): click.play())
	var mono := SystemFont.new()
	mono.font_names = PackedStringArray(["Consolas", "Cascadia Mono", "DejaVu Sans Mono", "monospace"])
	output.add_theme_font_override("normal_font", mono)
	groups_feed.add_theme_font_override("normal_font", mono)
	for control in [prompt, input, preview, monitor_app, groups_cmd]:
		control.add_theme_font_override("font", mono)
	address.text = "shop01/"
	address.text_submitted.connect(browse)
	browser_app.add_child(address)
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.selection_enabled = true
	page.add_theme_font_override("normal_font", mono)
	address.add_theme_font_override("font", mono)
	browser_app.add_child(page)

	ops_map_app.bind_shell(shell)
	ops_map_app.run_command.connect(func(cmd_str: String):
		show_app(true)
		submit(cmd_str)
	)
	_build_groups_ui()
	show_app(true)

func _build_groups_ui() -> void:
	var split := HSplitContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	groups_app.add_child(split)
	groups_list.custom_minimum_size.x = 220
	groups_list.item_selected.connect(func(idx: int):
		_cur_chan = groups_list.get_item_text(idx).split(" ")[0]
		_refresh_groups()
	)
	split.add_child(groups_list)
	groups_feed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	groups_feed.selection_enabled = true
	split.add_child(groups_feed)

	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 6)
	groups_app.add_child(bar)
	groups_cmd.placeholder_text = "Enter key to decrypt selected channel, or 'nick: message' to spoof..."
	groups_cmd.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	groups_cmd.text_submitted.connect(_submit_groups_action)
	bar.add_child(groups_cmd)
	var go_btn := Button.new()
	go_btn.text = "Decrypt / Spoof"
	go_btn.pressed.connect(func(): _submit_groups_action(groups_cmd.text))
	bar.add_child(go_btn)

func _submit_groups_action(txt: String) -> void:
	var clean := txt.strip_edges()
	if clean == "":
		return
	var res := ""
	if ":" in clean and shell.groups.is_unlocked(_cur_chan):
		var p := clean.split(":", true, 1)
		res = shell.groups.spoof_message(_cur_chan, p[0].strip_edges(), p[1].strip_edges(), shell.skills)
	else:
		res = shell.groups.decrypt_channel(_cur_chan, clean, shell.skills)
	groups_cmd.clear()
	_refresh_groups()
	groups_feed.append_text("\n" + res)

func _refresh_groups() -> void:
	groups_list.clear()
	var keys := shell.groups.channels.keys()
	for k in keys:
		var tag := "" if shell.groups.is_unlocked(k) else " [LOCKED]"
		groups_list.add_item(k + tag)
	groups_feed.text = shell.groups.read_channel(_cur_chan)

func _hide_all() -> void:
	for app in [terminal_app, files_app, browser_app, ops_map_app, groups_app, monitor_app, win_app]:
		app.visible = false

func show_ops_map() -> void:
	_hide_all()
	ops_map_app.visible = true
	ops_map_app.refresh()

func show_groups() -> void:
	_hide_all()
	groups_app.visible = true
	_refresh_groups()

func _show_monitor(cmd: String) -> void:
	_hide_all()
	monitor_app.visible = true
	if cmd == "netmap":
		var m := shell.net.run(shell, "netmap", [])
		monitor_app.text = "=== NETWORK TOPOLOGY ===\n" + (m if m else "No hosts discovered yet. Run: scan 10.10.0.0/24\n")
	else:
		monitor_app.text = "=== PROCESSES ===\n" + shell.run("ps") + "\n=== SERVICES ===\n" + shell.run("systemctl status")

func show_windows() -> void:
	_hide_all()
	win_app.visible = true

func show_browser() -> void:
	_hide_all()
	browser_app.visible = true
	browse(address.text)

func browse(url: String) -> void:
	shell.errors = ""
	var body := shell.net.run(shell, "curl", [url])
	page.clear()
	page.add_text(body + shell.errors)

func show_app(terminal: bool) -> void:
	_hide_all()
	terminal_app.visible = terminal
	files_app.visible = not terminal
	if terminal:
		input.grab_focus.call_deferred()
	else:
		here = shell.cwd
		preview.text = "Double-click a file or folder."
		_refresh()

func submit(line: String) -> void:
	output.add_text(shell.prompt() + ("" if shell.pending else line) + "\n")
	var result := shell.run(line)
	if "\f" in result:
		output.clear()
		result = result.get_slice("\f", result.get_slice_count("\f") - 1)
	output.add_text(result)
	input.clear()
	input.secret = not shell.pending.is_empty()
	prompt.text = shell.prompt()
	recall = shell.history.size()
	input.grab_focus.call_deferred()

func _key(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed):
		return
	match event.keycode:
		KEY_TAB:
			input.text = shell.complete(input.text)
		KEY_UP, KEY_DOWN:
			recall = clampi(recall + (-1 if event.keycode == KEY_UP else 1), 0, shell.history.size())
			input.text = shell.history[recall] if recall < shell.history.size() else ""
		_:
			return
	input.caret_column = input.text.length()
	input.accept_event()

func _refresh() -> void:
	files.clear()
	files.add_item("..")
	var n := shell.fs.lookup(here, shell.user)
	if n.is_empty() or not shell.fs.can(n, shell.user, 4):
		return
	var names: Array = n.children.keys()
	names.sort()
	for name in names:
		files.add_item(name + ("/" if n.children[name].has("children") else ""))

func _open(index: int) -> void:
	var path := shell.fs.abs_path(files.get_item_text(index).trim_suffix("/"), here)
	var n := shell.fs.lookup(path, shell.user)
	if n.is_empty() or not shell.fs.can(n, shell.user, 4):
		preview.text = "Permission denied"
	elif n.has("children"):
		here = path
		_refresh()
	else:
		preview.text = n.content
