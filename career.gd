extends Control

var root: VBoxContainer
var body: VBoxContainer
var rolled: Array = []
var roll_buttons: Array[Button] = []
var name_field: LineEdit
var create_button: Button
var roll_all: Button
var roll_total: Label
var rng = RandomNumberGenerator.new()
var tab = "Dashboard"

func _ready():
	if OS.has_feature("mobile"):
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_PORTRAIT)
	get_window().content_scale_size = Vector2i(720,1280)
	rng.randomize()
	theme = Theme.new()
	theme.default_font_size = 20
	if CareerState.exists():
		show_dashboard()
	else:
		rolled.resize(11)
		rolled.fill(-1)
		show_creation()

func clear_screen(title: String, subtitle: String):
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var background = ColorRect.new()
	background.color = Color("101b21")
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin = MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_"+side,18)
	root = VBoxContainer.new()
	root.add_theme_constant_override("separation",10)
	margin.add_child(root)
	var header = VBoxContainer.new()
	root.add_child(header)
	var heading = VBoxContainer.new()
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(heading)
	txt(heading,title,32,Color("d9f4e3"))
	txt(heading,subtitle,17,Color("9fb5b7"))
	if CareerState.exists():
		var nav = HBoxContainer.new()
		header.add_child(nav)
		for t in ["Dashboard","Schedule","Rankings","Profile","History"]:
			var n = btn(nav,t,func(): navigate(t))
			n.custom_minimum_size.x = 0
			n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			n.disabled = tab==t
	var line = HSeparator.new()
	root.add_child(line)
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation",10)
	scroll.add_child(body)

func txt(parent: Control, value: String, size: int = 20, color: Color = Color("e2e9e9")) -> Label:
	var n = Label.new()
	n.text = value
	n.add_theme_font_size_override("font_size",size)
	if parent is VBoxContainer:
		n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	n.add_theme_color_override("font_color",color)
	parent.add_child(n)
	return n

func btn(parent: Control, title: String, callback: Callable) -> Button:
	var n = Button.new()
	n.text = title
	n.custom_minimum_size = Vector2(115,44)
	n.add_theme_font_size_override("font_size",18)
	n.pressed.connect(callback)
	parent.add_child(n)
	return n

func panel(parent: Control) -> VBoxContainer:
	var p = PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style = StyleBoxFlat.new()
	style.bg_color = Color("192b32")
	style.set_corner_radius_all(8)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 9
	style.content_margin_bottom = 9
	p.add_theme_stylebox_override("panel",style)
	parent.add_child(p)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation",5)
	p.add_child(v)
	return v

func show_creation():
	clear_screen("CREATE YOUR PLAYER","Your professional career starts here.")
	var profile = VBoxContainer.new()
	body.add_child(profile)
	txt(profile,"Player name",20)
	name_field = LineEdit.new()
	name_field.placeholder_text = "Enter your name"
	name_field.max_length = 36
	name_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	profile.add_child(name_field)
	name_field.text_changed.connect(func(_s): refresh_rolls())
	txt(profile,"Age 17  •  Rookie professional",18,Color("a7c7b7"))
	var row = VBoxContainer.new()
	body.add_child(row)
	txt(row,"Roll 2d8 + 4 per skill (6–20). Each attribute may be rolled once.",19)
	roll_all = btn(row,"Roll remaining",func():
		for i in range(11):
			if rolled[i]<0: roll_skill(i)
	)
	var cols = VBoxContainer.new()
	cols.add_theme_constant_override("separation",14)
	body.add_child(cols)
	roll_buttons.clear()
	for side in range(2):
		var p = panel(cols)
		for i in range(side*6,mini(side*6+6,11)):
			var r = HBoxContainer.new()
			p.add_child(r)
			var n = txt(r,CareerState.SKILL_NAMES[i],18)
			n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var b = btn(r,"Roll",func(): roll_skill(i))
			roll_buttons.append(b)
	var footer = VBoxContainer.new()
	body.add_child(footer)
	roll_total = txt(footer,"",20)
	roll_total.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	create_button = btn(footer,"Begin career",func():
		if rolled.has(-1) or name_field.text.strip_edges().is_empty(): return
		CareerState.create_player(name_field.text.strip_edges(),rolled)
		show_dashboard()
	)
	refresh_rolls()

func roll_skill(index: int):
	if rolled[index]>=0: return
	rolled[index] = rng.randi_range(1,8)+rng.randi_range(1,8)+4
	refresh_rolls()

func refresh_rolls():
	if not is_instance_valid(create_button): return
	var total = 0
	var count = 0
	for i in range(11):
		var value = int(rolled[i])
		roll_buttons[i].text = "Roll" if value<0 else "%d / 20" % value
		roll_buttons[i].disabled = value>=0
		if value>=0:
			total += value
			count += 1
	roll_total.text = "%d / 11 rolled   •   Total %d / 220" % [count,total]
	roll_all.disabled = count==11
	create_button.disabled = count!=11 or name_field.text.strip_edges().is_empty()

func navigate(t: String):
	tab = t
	match t:
		"Dashboard": show_dashboard()
		"Schedule": show_schedule()
		"Rankings": show_rankings()
		"Profile": show_profile()
		"History": show_history()

func subtitle() -> String:
	return "Season %d   •   Fortnight %d / 26   •   %s" % [CareerState.season(),CareerState.local_turn(),CareerState.player(0).name]

func show_dashboard():
	tab = "Dashboard"
	clear_screen("CAREER DASHBOARD",subtitle())
	var stats = GridContainer.new()
	stats.columns = 2
	body.add_child(stats)
	var rank = 1
	for item in CareerState.rankings():
		if item.id==0: break
		rank += 1
	for item in [["WORLD RANK","#"+str(rank)],["ROLLING POINTS",str(CareerState.total_points(0))],["MATCH RECORD","%d–%d" % [CareerState.data.wins,CareerState.data.losses]],["AGE",str(17+CareerState.season()-1)],["PRIZE EARNINGS","£"+str(CareerState.data.get("earnings",0))]]:
		var p = panel(stats)
		txt(p,item[0],15,Color("a7c7b7"))
		txt(p,item[1],29)
	var p = panel(body)
	txt(p,"UPCOMING MONTH",20,Color("a7c7b7"))
	for offset in range(2):
		var t = int(CareerState.data.turn)+offset
		var e = CareerState.event_at(t)
		var message = "No ranking event" if e.is_empty() else e.name+"  •  "+CareerState.event_kind(e)
		txt(p,"Fortnight %d  |  %s" % [(t-1)%26+1,message],20)
	var card = panel(body)
	if CareerState.active_event():
		var e: Dictionary = CareerState.data.event
		var opponent = CareerState.player(CareerState.opponent_id())
		txt(card,e.info.name+"  •  "+CareerState.ROUND_NAMES[int(e.round)],26)
		txt(card,"%s vs %s  |  Best of %d" % [CareerState.player(0).name,opponent.name,CareerState.best_of()],22)
		if CareerState.can_play():
			btn(card,"Play match",func():
				CareerState.match_requested = true
				get_tree().change_scene_to_file("res://Main.tscn")
			)
		else:
			btn(card,"Advance to next fortnight",advance)
	elif CareerState.can_enter():
		var e = CareerState.event_at(int(CareerState.data.turn))
		txt(card,e.name,26)
		txt(card,"%d-player field  •  %s" % [e.field,CareerState.event_kind(e)],20)
		txt(card,CareerState.eligibility(e),18)
		var actions = VBoxContainer.new()
		card.add_child(actions)
		btn(actions,"Enter tournament",func(): CareerState.enter_event(); show_dashboard())
		btn(actions,"Skip tournament",advance)
	else:
		var e = CareerState.event_at(int(CareerState.data.turn))
		txt(card,"No match scheduled" if e.is_empty() else e.name+" — "+str(CareerState.data.events_done.get(CareerState.event_key(e),"Not qualified" if int(CareerState.data.turn)==int(e.absolute_start) else "In progress")),24)
		btn(card,"Advance fortnight",advance)
	if not CareerState.data.history.is_empty():
		var h = CareerState.data.history.back()
		var latest = panel(body)
		txt(latest,"LAST RESULT",16,Color("a7c7b7"))
		txt(latest,"%s  %d–%d  %s  •  %s" % [CareerState.player(0).name,h.us,h.them,h.opponent,h.round],20)

func advance():
	CareerState.advance()
	show_dashboard()

func show_schedule():
	clear_screen("TOURNAMENT SCHEDULE",subtitle())
	for item in CareerState.CALENDAR:
		var p = panel(body)
		var absolute = (CareerState.season()-1)*26+int(item.start)
		var result = str(CareerState.data.events_done.get(str(absolute),""))
		var r = VBoxContainer.new()
		p.add_child(r)
		var n = txt(r,"%02d–%02d  |  %s" % [item.start,item.start+item.duration-1,item.name],22)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		txt(r,CareerState.event_kind(item).to_upper()+"  •  %d players" % item.field+("  •  "+result if not result.is_empty() else ""),18,Color("a7c7b7"))
		txt(r,CareerState.eligibility(item),16,Color("9fb5b7"))
		if absolute==int(CareerState.data.turn) and CareerState.can_enter():
			btn(r,"Enter",func(): CareerState.enter_event(); show_dashboard())

func show_rankings():
	clear_screen("WORLD RANKINGS",subtitle()+"   •   Rolling 52 fortnights")
	var list = CareerState.rankings()
	var player_rank = 0
	for i in range(list.size()):
		if list[i].id==0: player_rank = i
	var our = panel(body)
	txt(our,"YOUR RANK: #%d   |   %d points" % [player_rank+1,list[player_rank].points],24,Color("a7e4ba"))
	for i in range(list.size()):
		var item = list[i]
		var row = HBoxContainer.new()
		body.add_child(row)
		var num = txt(row,"%3d" % (i+1),19)
		num.custom_minimum_size.x = 65
		var n = txt(row,CareerState.player(item.id).name,20,Color("a7e4ba") if item.id==0 else Color("e2e9e9"))
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		txt(row,str(item.points),20)

func show_profile():
	clear_screen("PLAYER PROFILE",subtitle())
	var p = CareerState.player(0)
	for i in range(11):
		var r = HBoxContainer.new()
		body.add_child(r)
		var n = txt(r,CareerState.SKILL_NAMES[i],20)
		n.custom_minimum_size.x = 320
		var bar = ProgressBar.new()
		bar.max_value = 20
		bar.value = p.skills[i]
		bar.show_percentage = false
		bar.custom_minimum_size.y = 22
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(bar)
		txt(r,"%d / 20" % p.skills[i],20)

func show_history():
	clear_screen("CAREER HISTORY",subtitle())
	if CareerState.data.history.is_empty(): txt(body,"No matches played yet.",22)
	for i in range(CareerState.data.history.size()-1,-1,-1):
		var h = CareerState.data.history[i]
		var p = panel(body)
		txt(p,"%s — %s" % [h.event,h.round],18,Color("a7c7b7"))
		txt(p,"%s %d–%d %s  |  Highest break %d" % [CareerState.player(0).name,h.us,h.them,h.opponent,h["break"]],22)
