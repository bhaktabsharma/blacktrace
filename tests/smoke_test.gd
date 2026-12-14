extends SceneTree

var failures := 0

func _init() -> void:
	_run()

func _check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		failures += 1

func _run() -> void:
	await process_frame
	for file in DirAccess.get_files_at("user://"):
		if file.ends_with(".json"):
			DirAccess.remove_absolute("user://" + file)
	var slots = load("res://scripts/slots.gd")
	for i in [1, 2, 3]:
		slots.wipe("user://slot%d" % i)
	var menu: Node = load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	_check(menu.find_children("*", "Button", true, false).size() == 12, "menu has 12 buttons")
	menu.free()
	var world: Node = load("res://scenes/apartment.tscn").instantiate()
	root.add_child(world)
	var player: Node = world.get_node("Player")
	var computer: Node = world.get_node("Computer")
	for i in 30:
		await physics_frame
	_check(player.is_on_floor(), "player stands on floor")
	player.position = Vector3(0, 0, -1.2)
	player.camera.look_at(Vector3(0, 1.1, -2.75))
	for i in 5:
		await physics_frame
	_check(player._target() == computer, "computer can be targeted")
	computer.interact(player)
	_check(player.busy and computer.overlay.visible, "computer opens")
	var sh = computer.desktop.shell
	_check(sh.run("pwd") == "/home/trace\n", "pwd")
	_check("Permission denied" in sh.run("cat /etc/shadow"), "shadow is protected")
	_check("root:!" in sh.run("sudo cat /etc/shadow"), "sudo reads shadow")
	sh.run("grep Failed /var/log/auth.log | grep trace > 'my hits.txt'")
	_check(sh.run("cat 'my hits.txt'").count("\n") == 1, "pipes, quotes, redirect")
	_check("Permission denied" in sh.run("./hello.sh"), "script needs +x")
	_check(sh.run("chmod +x hello.sh; ./hello.sh") == "Hello from trace\n", "chmod and script")
	_check(sh.run("mkdir -p a/b; echo hi >> a/b/f; cp -r a c; mv c d; cat d/b/f; rm -r a d; ls a") .begins_with("hi\n"), "mkdir cp mv rm")
	_check("Permission denied" in sh.run("touch /etc/x"), "etc is not writable")
	_check("chown: Operation" in sh.run("chown root notes.txt"), "chown needs root")
	_check("notes.txt" in sh.run("find . -name '*.txt'"), "find")
	_check("unterminated" in sh.run("echo 'x"), "bad quote reported")
	_check(sh.complete("cat no") == "cat notes.txt ", "tab completion")
	_check(sh.VFS.new().lookup("/home/trace/my hits.txt", "trace").has("content"), "filesystem persists")
	_check("web01" in sh.run("scan 10.10.0.0/24"), "subnet scan")
	_check("unreachable" in sh.run("ping db01"), "database is segmented")
	_check("80/tcp" in sh.run("scan web01"), "port scan")
	_check("Disallow" in sh.run("curl http://web01/robots.txt"), "curl")
	_check("Spring2026" in sh.run("curl web01/backup/app.conf.bak"), "exposed backup")
	sh.run("ssh deploy@web01")
	_check("denied" in sh.run("wrong"), "bad password rejected")
	sh.run("ssh deploy@web01")
	sh.run("Spring2026!")
	_check(sh.host == "web01" and "exposed_backup" in sh.run("cat flag.txt"), "foothold")
	_check("Permission denied" in sh.run("cat /root/flag.txt"), "root flag protected")
	_check("not allowed" in sh.run("sudo cat /root/flag.txt"), "sudo restricted")
	sh.run("echo 'cat /root/flag.txt' >> /opt/backup.sh")
	_check("writable_sudo" in sh.run("sudo sh /opt/backup.sh"), "privilege escalation")
	sh.run("ssh dbadmin@db01")
	sh.run("n0rth-bridge")
	_check("pivot" in sh.run("cat flag.txt"), "pivot to db01")
	sh.run("exit; exit")
	_check(sh.host == "blacktrace" and sh.user == "trace", "exit returns home")
	_check("Correct" in sh.run("submit 'FLAG{pivot_through_web01}'"), "flag submit")
	_check("[x]" in sh.run("challenges") and "web01" in sh.run("netmap"), "progress and map")
	_check("Maya" in sh.run("mail 1"), "client briefing")
	_check("not available" in sh.run("report 2 x"), "contracts in order")
	_check("match" in sh.run("report 1 /wrong"), "wrong report rejected")
	sh.run("report 1 /backup/app.conf.bak")
	_check(sh.jobs.done == 1 and sh.jobs.money == 350, "contract 1 pays")
	_check("prove" in sh.run("report 2 /opt/backup.sh"), "proof required")
	sh.run("submit 'FLAG{writable_sudo_script}'")
	sh.run("report 2 /opt/backup.sh")
	sh.run("ssh deploy@web01")
	sh.run("Spring2026!")
	_check("198.51.100.23" in sh.run("grep backup /var/log/access.log"), "log evidence")
	_check("own machine" in sh.run("mail"), "mail is local only")
	sh.run("exit")
	sh.run("report 3 198.51.100.23")
	sh.run("reply 1")
	_check(sh.jobs.money == 900 and sh.jobs.rep == 35, "rewards and choice")
	_check(sh.Missions.new().money == 900, "missions saved")
	_check("Contract 4" in sh.jobs.hud(), "HUD objective")
	computer.desktop.submit("clear")
	computer.desktop.show_app(false)
	_check(computer.desktop.files.item_count > 2, "file manager lists files")
	computer.close()
	_check(not player.busy and not computer.overlay.visible, "computer closes")
	var travel: Node = world.get_node("Travel")
	player.position = Vector3(0, 0, 1.4)
	player.rotation.y = 0.0
	await _aim(player, Vector3(0, 1.1, 2.95), "Go outside")
	player._target().interact(player)
	await _settle(player, "northbridge street")
	player.position = Vector3(97, 0, -11.5)
	await _aim(player, Vector3(97, 0.9, -13), "Buy ticket to Westhaven ($20)")
	player._target().interact(player)
	_check(sh.jobs.money == 880 and travel.ticket == "westhaven", "ticket costs $20")
	travel.board()
	await _settle(player, "train")
	travel.step_off()
	_check(travel.zone == "train", "cannot leave moving train")
	travel.rest()
	travel.step_off()
	await _settle(player, "westhaven")
	_check(travel.zone == "westhaven", "arrived")
	world.free()
	world = load("res://scenes/apartment.tscn").instantiate()
	root.add_child(world)
	await physics_frame
	_check(world.get_node("Travel").zone == "westhaven", "world save restores location")
	var t2: Node = world.get_node("Travel")
	var p2: Node = world.get_node("Player")
	var sh2 = world.get_node("Computer").desktop.shell
	sh2.jobs.money = 1000
	t2.buy_item("pass")
	for city in ["ironvale", "blackmoor"]:
		t2.buy(city)
		t2.board()
		t2.rest()
		t2.step_off()
		await _settle(p2, city)
	t2.buy_item("lamp")
	t2.buy_item("rig")
	_check(sh2.jobs.money == 420 and t2.desk_lamp.visible, "shop and free rail pass")
	_check(p2.profile.data.hardware_tier == 1 and world._hw_tier1.visible, "workstation hardware upgrade")
	p2.toggle_camera_mode()
	_check(p2.third_person and p2.visual.visible and p2.camera_3p.current, "3rd-person camera toggle")
	p2.toggle_camera_mode()
	_check(not p2.third_person and not p2.visual.visible and p2.camera.current, "1st-person camera restore")
	p2.crouching = true
	for i in 10:
		await physics_frame
	_check(p2.capsule.height < 1.3, "player crouch lowers capsule")
	p2.crouching = false
	p2.sit_at(Vector3(2.25, 0.05, 1.2), PI / 2)
	_check(p2.sitting, "player can sit")
	p2.sit_at(Vector3.ZERO, 0.0)
	_check(not p2.sitting, "player can stand up")
	for line in ["ssh deploy@web01", "Spring2026!", "ssh dbadmin@db01", "n0rth-bridge"]:
		sh2.run(line)
	_check("svc_report" in sh2.run("grep customers /var/log/db.log"), "contract 4 evidence")
	sh2.run("exit; exit")
	sh2.run("report 4 svc_report")
	sh2.run("ssh audit@mail01")
	sh2.run("Audit-2026")
	_check("-rw-rw-rw-" in sh2.run("ls -l /etc/mail"), "contract 5 evidence")
	sh2.run("exit")
	sh2.run("report 5 /etc/mail/relay.conf")
	_check(sh2.jobs.done == 5, "all five contracts")
	_check("Day" in sh2.run("news"), "news")
	_check("deleted" in sh2.run("recover cases/usb.img"), "deleted files listed")
	var hash: String = sh2.run("sha256sum cases/usb.img")
	sh2.run("recover cases/usb.img plan.txt")
	_check("drop.example.net" in sh2.run("cat recovered_plan.txt"), "file recovered")
	_check("Permission denied" in sh2.run("rm cases/usb.img") and sh2.run("sha256sum cases/usb.img") == hash, "evidence intact")
	sh2.run("report 6 drop.example.net")
	var c2: String = sh2.run("strings cases/invoice.pdf.sh | grep C2=").strip_edges().trim_prefix("C2=")
	_check(sh2.run("echo " + c2 + " | base64 -d") == "update.bad.example\n", "decode indicator")
	_check("invalid" in sh2.run("echo abc | base64 -d"), "bad base64 rejected")
	_check("Verdict" in sh2.run("sandbox cases/invoice.pdf.sh"), "sandbox report")
	sh2.run("report 7 update.bad.example")
	_check("still active" in sh2.run("report 8 contained"), "containment enforced")
	_check("cryptod" in sh2.run("ps"), "rogue process visible")
	sh2.run("kill 666; rm /tmp/.cache/run.sh")
	sh2.run("report 8 contained")
	_check(sh2.jobs.done == 8, "all eight contracts")
	var money: int = sh2.jobs.money
	slots.save_slot(1)
	sh2.jobs.money = 1
	sh2.jobs._save()
	_check(slots.load_slot(1) and sh2.Missions.new().money == money, "save slot restores game")
	_check(not slots.load_slot(3), "empty slot refused")
	var hud: Label = world.get_node("Travel").hud
	await process_frame
	_check(hud.get_global_rect().end.y <= hud.get_viewport_rect().size.y, "bottom HUD on screen")
	_check(world.get_node("Travel").beep.stream.data.size() > 0, "sound generated")
	var t_nb: Node = world.get_node("Travel")
	_check(t_nb.city_actors["northbridge"].cars.size() == 2 and t_nb.city_actors["northbridge"].peds.size() == 3, "northbridge traffic and pedestrians")
	_check(t_nb.weather.label() in ["Clear", "Overcast", "Rain"], "weather system active")
	var pre_coffee: int = sh2.jobs.money
	t_nb.buy_coffee()
	_check(sh2.jobs.money == pre_coffee - 8, "northbridge cafe purchase")
	var car: Node = t_nb.cars_list[0]
	car.interact(p2)
	_check(car.driver == p2 and p2.busy, "player enters drivable car")
	car.exit_car()
	_check(car.driver == null and not p2.busy, "player exits drivable car")
	var pre_taxi: int = sh2.jobs.money
	t_nb.taxi_to("ironvale")
	_check(t_nb.zone == "ironvale" and sh2.jobs.money == pre_taxi - 25, "taxi fast travel")
	_check("bash" in sh2.run("apt list"), "linux apt list")
	_check("Setting up nmap" in sh2.run("sudo apt install nmap"), "linux apt install")
	_check("sshd.service" in sh2.run("systemctl status"), "linux systemctl status")
	var wsh = world.get_node("Computer").desktop.win_app.shell
	_check("win-trace\\trace" in wsh.run("whoami"), "windows vm whoami")
	_check("Desktop" in wsh.run("dir"), "windows vm dir")
	_check("Access is denied" in wsh.run("type C:\\inetpub\\wwwroot\\web.config"), "windows ntfs acl enforced")
	_check("Workstation" in wsh.run("reg query HKLM\\SOFTWARE\\Blacktrace"), "windows registry query")
	_check("4624" in wsh.run("wevtutil qe Security"), "windows event viewer")
	_check("WinRM" in wsh.run("powershell Get-Service"), "windows powershell cmdlet")
	_check("10.10.0.60" in sh2.run("nslookup win01.lab"), "dns nslookup win01")
	_check("WIN-LAB-2026" in sh2.run("curl win01/status.txt"), "windows iis host reachable")
	_check("BLACKTRACE SEARCH" in sh2.run("curl search.lab"), "fictional internet search.lab")
	sh2.skills.gain("linux", 60)
	_check(sh2.skills.level("linux") == 2 and "Linux" in sh2.run("skills"), "skill progression")
	p2.phone.toggle(true)
	_check(p2.phone.visible, "smartphone opens")
	p2.phone.toggle(false)
	_check(not p2.phone.visible, "smartphone closes")
	_check(t_nb.zones["westhaven"].process_mode == Node.PROCESS_MODE_DISABLED, "inactive city process culled")
	_check(p2.camera.far >= 90.0, "camera draw distance configured")
	_check("shop01" in sh2.run("scan 10.10.0.0/24"), "shop discovered")
	_check("syntax error" in sh2.run("curl \"shop01/login?user=a'&pass=b\""), "sql error hint")
	_check("401" in sh2.run("curl 'shop01/login?user=admin&pass=x'"), "normal login fails")
	_check("sql_injection" in sh2.run("curl \"shop01/login?user=admin'--&pass=x\""), "sqli")
	_check("broken_access" in sh2.run("curl shop01/invoice?id=1000"), "idor")
	_check("reflected_xss" in sh2.run("curl 'shop01/search?q=<script>alert(1)</script>'"), "xss")
	_check("path_traversal" in sh2.run("curl shop01/download?file=../secret/flag.txt"), "traversal")
	_check("Correct" in sh2.run("submit 'FLAG{sql_injection}'"), "web flag")
	var desk: Node = world.get_node("Computer").desktop
	desk.address.text = "shop01/search?q=%3Cimg%20src=x%20onerror=alert(1)%3E"
	desk.show_browser()
	_check("reflected_xss" in desk.page.get_parsed_text(), "browser page and URL decoding")
	print("FAILURES: %d" % failures)
	quit(failures)

func _aim(player: Node, at: Vector3, want: String) -> void:
	player.camera.look_at(at)
	for i in 5:
		await physics_frame
	var target: Object = player._target()
	_check(target != null and target.prompt == want, "can target: " + want)

func _settle(player: Node, where: String) -> void:
	for i in 30:
		await physics_frame
	_check(player.is_on_floor(), "stands in " + where)
