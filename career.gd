extends Control

var root: VBoxContainer
var body: VBoxContainer
var rolled: Array = []
var roll_buttons: Array[Button] = []
var name_field: LineEdit
var age_field: LineEdit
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
	if CareerState.menu_seen and CareerState.exists():
		show_dashboard()
	else:
		show_saves()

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
	if CareerState.exists() and tab!="Saves" and tab!="Creation":
		var nav = HBoxContainer.new()
		header.add_child(nav)
		for t in ["Dashboard","Schedule","Rankings","Profile"]:
			var n = btn(nav,t,func(): navigate(t))
			n.custom_minimum_size.x = 0
			n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			n.disabled = tab==t
		var nav2=HBoxContainer.new()
		header.add_child(nav2)
		for t in ["Training","History","Saves"]:
			var n=btn(nav2,t,func(): navigate(t))
			n.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			n.disabled=tab==t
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
	tab="Creation"
	clear_screen("CREATE YOUR PLAYER","Begin as an amateur and earn your professional tour card.")
	var profile = VBoxContainer.new()
	body.add_child(profile)
	txt(profile,"Player name",20)
	name_field = LineEdit.new()
	name_field.placeholder_text = "Enter your name"
	name_field.max_length = 36
	name_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	profile.add_child(name_field)
	name_field.text_changed.connect(func(_s): refresh_rolls())
	txt(profile,"Starting age (16 or older)",20)
	age_field=LineEdit.new()
	age_field.text="17"
	age_field.placeholder_text="Starting age"
	profile.add_child(age_field)
	age_field.text_changed.connect(func(_value): refresh_rolls())
	txt(profile,"Amateur • Q School",18,Color("a7c7b7"))
	var row = VBoxContainer.new()
	body.add_child(row)
	txt(row,"Roll 2d40 + 20 per skill (22–100). One roll per attribute.",19)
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
		if rolled.has(-1) or name_field.text.strip_edges().is_empty() or not valid_start_age(): return
		CareerState.create_player(name_field.text.strip_edges(),rolled,true,int(age_field.text.strip_edges()))
		show_dashboard()
	)
	refresh_rolls()

func roll_skill(index: int):
	if rolled[index]>=0: return
	rolled[index] = rng.randi_range(1,40)+rng.randi_range(1,40)+20
	refresh_rolls()

func refresh_rolls():
	if not is_instance_valid(create_button): return
	var total = 0
	var count = 0
	for i in range(11):
		var value = int(rolled[i])
		roll_buttons[i].text = "Roll" if value<0 else "%d / 100" % value
		roll_buttons[i].disabled = value>=0
		if value>=0:
			total += value
			count += 1
	roll_total.text = "%d / 11 rolled   •   Total %d / 1100" % [count,total]
	roll_all.disabled = count==11
	create_button.disabled = count!=11 or name_field.text.strip_edges().is_empty() or not valid_start_age()

func navigate(t: String):
	tab = t
	match t:
		"Dashboard": show_dashboard()
		"Schedule": show_schedule()
		"Rankings": show_rankings()
		"Profile": show_profile()
		"History": show_history()
		"Training": show_training()
		"Saves": show_saves()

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
	for item in [["WORLD RANK","Retired" if CareerState.is_retired(0) else ("Amateur" if not CareerState.is_pro(0) else "#"+str(rank))],["ROLLING POINTS",str(CareerState.total_points(0))],["MATCH RECORD","%d–%d" % [CareerState.data.wins,CareerState.data.losses]],["AGE",str(CareerState.age_of(0))],["PRIZE EARNINGS","£"+str(CareerState.data.get("earnings",0))]]:
		var p = panel(stats)
		txt(p,item[0],15,Color("a7c7b7"))
		txt(p,item[1],29)
	var life=panel(body)
	txt(life,"CAREER LONGEVITY",17,Color("a7c7b7"))
	txt(life,"%.1f years between first and last competition • %d comeback(s)" % [CareerState.career_span(0),int(CareerState.player(0).comebacks)],19)
	if CareerState.career_span(0)>64.0: txt(life,"64-YEAR LONGEVITY BENCHMARK SURPASSED",21,Color("a7e4ba"))
	if not CareerState.active_event():
		if CareerState.is_retired(0):
			btn(life,"Begin comeback (Q School)",func(): CareerState.set_retired(0,false); show_dashboard())
		else:
			btn(life,"Consider retirement",confirm_retirement)
	var training=panel(body)
	txt(training,"WEEKLY TRAINING",17,Color("a7c7b7"))
	for week in range(2):
		var focus=int(CareerState.data.training_focus[week])
		txt(training,"Week %d: %s" % [week+1,"No focus" if focus<0 else CareerState.SKILL_NAMES[focus]],19)
	btn(training,"Set training focus",func(): navigate("Training"))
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
			btn(card,"Resume match" if not CareerState.data.get("match_snapshot",{}).is_empty() else "Play match",func():
				CareerState.match_requested = true
				get_tree().change_scene_to_file("res://Main.tscn")
			)
		else:
			btn(card,"Advance to next fortnight",advance)
	elif not CareerState.is_pro(0) and not CareerState.is_retired(0):
		txt(card,"Q SCHOOL",26)
		txt(card,"Two 16-player events per season. Win four best-of-seven matches in one event to earn your professional tour card.",18)
		txt(card,"Attempts used: %d / 2" % CareerState.q_attempts_used(),20)
		var q_result=str(CareerState.data.q_school.last_result)
		if not q_result.is_empty(): txt(card,q_result,18)
		if CareerState.can_enter_q_school():
			btn(card,"Enter Q School",func(): CareerState.enter_q_school(); show_dashboard())
		else:
			txt(card,"Next opportunity: opening fortnight of next season.",18)
		btn(card,"Advance fortnight",advance)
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
	if not CareerState.is_pro(0) and not CareerState.is_retired(0):
		var q=panel(body)
		txt(q,"01 | Q School — two events",22)
		txt(q,"Qualification for the professional tour",18)
		if CareerState.can_enter_q_school(): btn(q,"Enter Q School",func(): CareerState.enter_q_school(); show_dashboard())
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
	var player_rank = -1
	for i in range(list.size()):
		if list[i].id==0: player_rank = i
	var our = panel(body)
	txt(our,("RETIRED — not ranked" if CareerState.is_retired(0) else "AMATEUR — qualify via Q School") if player_rank<0 else "YOUR RANK: #%d   |   %d points" % [player_rank+1,list[player_rank].points],24,Color("a7e4ba"))
	for i in range(list.size()):
		var item = list[i]
		var row = HBoxContainer.new()
		body.add_child(row)
		var num = txt(row,"%3d" % (i+1),19)
		num.custom_minimum_size.x = 65
		var n = txt(row,CareerState.player(item.id).name,20,Color("a7e4ba") if item.id==0 else Color("e2e9e9"))
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		txt(row,"%d yrs • %d" % [CareerState.age_of(int(item.id)),item.points],20)

func show_profile():
	clear_screen("PLAYER PROFILE",subtitle())
	var p = CareerState.player(0)
	txt(body,"Age %d • %s" % [CareerState.age_of(0),"Retired" if CareerState.is_retired(0) else ("Professional" if CareerState.is_pro(0) else "Amateur")],22)
	for i in range(11):
		var r = HBoxContainer.new()
		body.add_child(r)
		var n = txt(r,CareerState.SKILL_NAMES[i],20)
		n.custom_minimum_size.x = 320
		var bar = ProgressBar.new()
		bar.max_value = 100
		bar.value = p.skills[i]
		bar.show_percentage = false
		bar.custom_minimum_size.y = 22
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(bar)
		txt(r,"%d / 100" % p.skills[i],20)

func show_history():
	clear_screen("CAREER HISTORY",subtitle())
	var records=panel(body)
	txt(records,"LONGEVITY RECORDS (IN-GAME)",22,Color("a7c7b7"))
	var leaders=CareerState.longevity_records()
	for i in range(mini(10,leaders.size())):
		var rec=leaders[i]
		txt(records,"%d. %s — %.1f years • last played at %d" % [i+1,CareerState.player(int(rec.id)).name,rec.span,rec.oldest],18)
	var oldest:Dictionary={}
	var title:Dictionary={}
	for rec in leaders:
		if oldest.is_empty() or int(rec.oldest)>int(oldest.oldest): oldest=rec
		if int(rec.oldest_title)>0 and (title.is_empty() or int(rec.oldest_title)>int(title.oldest_title)): title=rec
	if not oldest.is_empty(): txt(records,"Oldest competitor: %s (%d)" % [CareerState.player(int(oldest.id)).name,oldest.oldest],19)
	if not title.is_empty(): txt(records,"Oldest champion: %s (%d)" % [CareerState.player(int(title.id)).name,title.oldest_title],19)
	var log=panel(body)
	txt(log,"TOUR GENERATIONS",22,Color("a7c7b7"))
	var news:Array=CareerState.data.longevity_log
	for i in range(news.size()-1,maxi(-1,news.size()-21),-1): txt(log,"Season %d: %s" % [int((int(news[i].turn)-1)/26)+1,news[i].text],18)
	var q_history:Array=CareerState.data.q_school.history
	if not q_history.is_empty():
		var q_panel=panel(body)
		txt(q_panel,"Q SCHOOL HISTORY",22,Color("a7c7b7"))
		for i in range(q_history.size()-1,-1,-1):
			var h=q_history[i]
			txt(q_panel,"Season %d • %s • %s" % [int((int(h.turn)-1)/26)+1,h.event,h.round],18)
			txt(q_panel,"%d–%d vs %s" % [h.us,h.them,h.opponent],19)
	if CareerState.data.history.is_empty(): txt(body,"No professional matches played yet.",22)
	for i in range(CareerState.data.history.size()-1,-1,-1):
		var h = CareerState.data.history[i]
		var p = panel(body)
		txt(p,"%s — %s" % [h.event,h.round],18,Color("a7c7b7"))
		txt(p,"%s %d–%d %s  |  Highest break %d" % [CareerState.player(0).name,h.us,h.them,h.opponent,h["break"]],22)

func show_saves():
	tab="Saves"
	clear_screen("SNOOKER CAREER","Choose a local career save.")
	for i in range(1,4):
		var p=panel(body)
		var saved=CareerState.slot_data(i)
		txt(p,"SAVE SLOT %d" % i,24,Color("a7c7b7"))
		if saved.is_empty():
			txt(p,"Empty slot",19)
			btn(p,"New career",func():
				CareerState.select_slot(i)
				CareerState.menu_seen=true
				rolled.resize(11)
				rolled.fill(-1)
				show_creation()
			)
		else:
			txt(p,str(saved.players[0].name),26)
			txt(p,"Season %d • Fortnight %d • %d wins" % [int((int(saved.turn)-1)/26)+1,(int(saved.turn)-1)%26+1,int(saved.wins)],18)
			btn(p,"Continue career",func():
				CareerState.select_slot(i)
				CareerState.menu_seen=true
				show_dashboard()
			)

func show_training():
	clear_screen("WEEKLY TRAINING",subtitle())
	txt(body,"Choose one skill for each week. Training resolves when the fortnight advances; improvement is not guaranteed.",20)
	for week in range(2):
		var p=panel(body)
		txt(p,"WEEK %d" % (week+1),23,Color("a7c7b7"))
		var select=OptionButton.new()
		select.add_item("No training focus")
		for i in range(11):
			select.add_item("%s (%d/100)" % [CareerState.SKILL_NAMES[i],CareerState.player(0).skills[i]])
		select.select(int(CareerState.data.training_focus[week])+1)
		select.custom_minimum_size.y=54
		p.add_child(select)
		select.item_selected.connect(func(i): CareerState.set_training(week,i-1))
	var history=panel(body)
	txt(history,"RECENT TRAINING RESULTS",21,Color("a7c7b7"))
	var log: Array=CareerState.data.training_log
	if log.is_empty(): txt(history,"No training completed yet.",19)
	for i in range(log.size()-1,maxi(-1,log.size()-15),-1):
		var entry=log[i]
		txt(history,"Fortnight %d, week %d — %s" % [entry.turn,entry.week,entry.text],18)

func confirm_retirement():
	var dialog=ConfirmationDialog.new()
	dialog.title="Retire from the tour?"
	dialog.dialog_text="You can attempt a comeback through Q School later. Time and ageing continue while retired."
	dialog.ok_button_text="Retire"
	add_child(dialog)
	dialog.confirmed.connect(func(): CareerState.set_retired(0,true); show_dashboard())
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered()

func valid_start_age()->bool:
	if not is_instance_valid(age_field): return false
	var value=age_field.text.strip_edges()
	return value.is_valid_int() and int(value)>=16
