extends Control

var root: VBoxContainer
var body: VBoxContainer
var rolled: Array = []
const MAX_REROLLS=3
var rerolls_left:int=MAX_REROLLS
var reroll_counter:Label
var roll_buttons: Array[Button] = []
var name_field: LineEdit
var age_field: LineEdit
var create_button: Button
var roll_all: Button
var roll_total: Label
var rng = RandomNumberGenerator.new()
var tab = "Dashboard"
const Origins=preload("res://origins.gd")
var mini_meter:ProgressBar
var mini_action:Button
var mini_hint:Label
var mini_started:int=0
var mini_ready_button:Button
var mini_mode:String=""
var mini_target:float=0.0
var mini_wait:float=0.0
var memory_buttons:Array[Button]=[]


func _ready():
	if OS.has_feature("mobile"):
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_PORTRAIT)
	get_window().content_scale_size = Vector2i(720,1280)
	rng.randomize()
	theme = career_theme()
	if CareerState.menu_seen and CareerState.exists():
		show_dashboard()
	elif CareerState.menu_seen and not CareerState.origin_draft.is_empty():
		show_origins()
	else:
		show_saves()

func clear_screen(title: String, subtitle: String, fixed_dashboard:bool=false):
	mini_started=0
	mini_ready_button=null
	mini_mode=""
	memory_buttons.clear()
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var background = ColorRect.new()
	background.color = Color("0d191b")
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin = MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_"+side,22)
	root = VBoxContainer.new()
	root.add_theme_constant_override("separation",6 if fixed_dashboard else 16)
	margin.add_child(root)
	var header = VBoxContainer.new()
	header.add_theme_constant_override("separation",8 if fixed_dashboard else 12)
	root.add_child(header)
	var heading = VBoxContainer.new()
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(heading)
	if fixed_dashboard:
		heading.add_theme_constant_override("separation",2)
		dash_text(heading,title,36,Color("f1f5ec"))
		dash_text(heading,subtitle,25,Color("b8c9c4"))
	else:
		txt(heading,"SNOOKER  /  CAREER",20,Color("e5bd75"))
		txt(heading,title,39,Color("f1f5ec"))
		txt(heading,subtitle,22,Color("b8c9c4"))
	if CareerState.exists() and tab!="Saves" and tab!="Creation" and tab!="Origins":
		var nav=GridContainer.new()
		nav.columns=4
		nav.add_theme_constant_override("h_separation",8)
		nav.add_theme_constant_override("v_separation",8)
		header.add_child(nav)
		var pages=["Dashboard","Schedule","Rankings","Profile","Training","History","Management","Saves"]
		var names=["Home","Tour","Ranks","Player","Train","History","Office","Saves"]
		for i in range(pages.size()):
			var page=pages[i]
			var n=btn(nav,names[i],func(): navigate(page))
			n.custom_minimum_size=Vector2(0,76 if fixed_dashboard else 82)
			# Navigation is single-line: wrapping at an unresolved width inflates the minimum height.
			n.autowrap_mode=TextServer.AUTOWRAP_OFF
			n.clip_text=true
			n.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
			n.add_theme_font_size_override("font_size",27)
			n.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			n.disabled=tab==page
			if tab==page:
				n.add_theme_stylebox_override("disabled",skin(Color("245a47"),Color("7ed1a0"),12,8))
				n.add_theme_color_override("font_disabled_color",Color("ffffff"))
	var line = HSeparator.new()
	root.add_child(line)
	body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.size_flags_vertical=Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation",8 if fixed_dashboard else 18)
	if fixed_dashboard:
		root.add_child(body)
	else:
		var scroll = ScrollContainer.new()
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		root.add_child(scroll)
		scroll.add_child(body)

func txt(parent: Control, value: String, size: int = 20, color: Color = Color("e2e9e9")) -> Label:
	var n = Label.new()
	n.text = value
	n.add_theme_font_size_override("font_size",maxi(26,roundi(size*1.25)))
	if parent is VBoxContainer:
		n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	n.add_theme_color_override("font_color",color)
	parent.add_child(n)
	return n

func btn(parent: Control, title: String, callback: Callable) -> Button:
	var n = Button.new()
	n.text = title
	n.custom_minimum_size = Vector2(0,88)
	n.add_theme_font_size_override("font_size",30)
	n.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	n.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	n.pressed.connect(callback)
	parent.add_child(n)
	return n

func panel(parent: Control) -> VBoxContainer:
	var p = PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style=skin(Color("172d2c"),Color("34504b"),18,18)
	p.add_theme_stylebox_override("panel",style)
	parent.add_child(p)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation",12)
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
	name_field.custom_minimum_size.y=88
	name_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	profile.add_child(name_field)
	name_field.text_changed.connect(func(_s): refresh_rolls())
	txt(profile,"Starting age (16 or older)",20)
	age_field=LineEdit.new()
	age_field.text="17"
	age_field.custom_minimum_size.y=88
	age_field.placeholder_text="Starting age"
	profile.add_child(age_field)
	age_field.text_changed.connect(func(_value): refresh_rolls())
	txt(profile,"Amateur • Q School",18,Color("a7c7b7"))
	var row = VBoxContainer.new()
	body.add_child(row)
	txt(row,"Roll 2d40 + 20 per skill (22–100). You have three shared rerolls to use on any attributes. Each reroll replaces the old result, even if it is lower.",21)
	reroll_counter=txt(row,"REROLLS LEFT: %d / %d" % [rerolls_left,MAX_REROLLS],24,Color("e5bd75"))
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
			n.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
			var b = btn(r,"Roll",func(): roll_skill(i))
			b.custom_minimum_size.x=220
			b.size_flags_horizontal=Control.SIZE_FILL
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
	if index<0 or index>=rolled.size(): return
	if int(rolled[index])>=0:
		if rerolls_left<=0: return
		rerolls_left-=1
	rolled[index] = rng.randi_range(1,40)+rng.randi_range(1,40)+20
	refresh_rolls()

func refresh_rolls():
	if not is_instance_valid(create_button): return
	var total = 0
	var count = 0
	for i in range(11):
		var value = int(rolled[i])
		roll_buttons[i].text = "Roll" if value<0 else ("%d / 100\nReroll" % value if rerolls_left>0 else "%d / 100" % value)
		roll_buttons[i].disabled = value>=0 and rerolls_left<=0
		if value>=0:
			total += value
			count += 1
	reroll_counter.text="REROLLS LEFT: %d / %d" % [rerolls_left,MAX_REROLLS]
	roll_total.text = "%d / 11 rolled   •   Total %d / 1100   •   %d rerolls left" % [count,total,rerolls_left]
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
		"Management": show_management()
		"Saves": show_saves()

func subtitle() -> String:
	return "Season %d   •   Fortnight %d / 26   •   %s" % [CareerState.season(),CareerState.local_turn(),CareerState.player(0).name]

# Home is a fixed, non-scrolling overview. Detailed actions live on their own tabs.
func show_dashboard():
	tab="Dashboard"
	var player=CareerState.player(0)
	clear_screen("CAREER DASHBOARD","S%d  •  Fortnight %d/26  •  %s" % [CareerState.season(),CareerState.local_turn(),player.name],true)
	var card=dash_panel(body)
	dash_text(card,"NEXT ACTION",23,Color("e5bd75"))
	if CareerState.active_event():
		var event:Dictionary=CareerState.data.event
		var opponent=CareerState.player(CareerState.opponent_id())
		dash_text(card,event.info.name+" • "+CareerState.ROUND_NAMES[int(event.round)],30)
		dash_text(card,"%s  •  Best of %d" % [opponent.name,CareerState.best_of()],26,Color("b8c9c4"))
		if CareerState.can_play():
			var actions=HBoxContainer.new()
			actions.add_theme_constant_override("separation",6)
			card.add_child(actions)
			dash_button(actions,"Resume" if not CareerState.data.get("match_snapshot",{}).is_empty() else "Play match",func():
				CareerState.match_requested=true
				get_tree().change_scene_to_file("res://Main.tscn")
			)
			if CareerState.data.get("match_snapshot",{}).is_empty():
				dash_button(actions,"Simulate",func(): CareerState.fast_match(); show_dashboard())
			dash_button(actions,"Bracket",show_bracket)
		else:
			var actions=HBoxContainer.new()
			card.add_child(actions)
			dash_button(actions,"Advance",advance)
			dash_button(actions,"Bracket",show_bracket)
	elif not CareerState.data.get("spectator_event",{}).is_empty():
		var bracket:Dictionary=CareerState.data.spectator_event
		dash_text(card,"TOURNAMENT CONTINUES",29)
		dash_text(card,str(bracket.info.name)+" • "+CareerState.ROUND_NAMES[int(bracket.round)],26)
		var actions=HBoxContainer.new()
		card.add_child(actions)
		dash_button(actions,"Watch / bracket",show_bracket)
		dash_button(actions,"Finish & advance",advance)
	elif CareerState.is_retired(0):
		dash_text(card,"Retired",30)
		dash_text(card,"Continue ageing or attempt a comeback.",25,Color("b8c9c4"))
		var actions=HBoxContainer.new()
		card.add_child(actions)
		dash_button(actions,"Begin comeback",func(): CareerState.set_retired(0,false); show_dashboard())
		dash_button(actions,"Advance",advance)
	elif not CareerState.is_pro(0):
		dash_text(card,"Q SCHOOL",30)
		dash_text(card,"Attempts %d/2 • Four wins to qualify" % CareerState.q_attempts_used(),26,Color("b8c9c4"))
		if CareerState.can_enter_q_school():
			var actions=HBoxContainer.new()
			card.add_child(actions)
			dash_button(actions,"Enter Q School",func(): CareerState.enter_q_school(); show_dashboard())
			dash_button(actions,"Advance",advance)
		else:
			dash_text(card,"Next opportunity: start of next season.",25)
			dash_button(card,"Advance fortnight",advance)
	elif CareerState.can_enter():
		var event=CareerState.event_at(int(CareerState.data.turn))
		dash_text(card,event.name,30)
		dash_text(card,"%d players • %s" % [event.field,CareerState.event_kind(event)],26,Color("b8c9c4"))
		var actions=HBoxContainer.new()
		card.add_child(actions)
		dash_button(actions,"Enter event",func(): CareerState.enter_event(); show_dashboard())
		dash_button(actions,"Skip event",advance)
	else:
		var event=CareerState.event_at(int(CareerState.data.turn))
		dash_text(card,"No match scheduled" if event.is_empty() else str(event.name),30)
		if not event.is_empty(): dash_text(card,str(CareerState.data.events_done.get(CareerState.event_key(event),"Not qualified" if int(CareerState.data.turn)==int(event.absolute_start) else "In progress")),26)
		dash_button(card,"Advance fortnight",advance)

	var stats=dash_panel(body)
	var grid=GridContainer.new()
	grid.columns=3
	grid.add_theme_constant_override("h_separation",10)
	grid.add_theme_constant_override("v_separation",6)
	stats.add_child(grid)
	var rank="Retired" if CareerState.is_retired(0) else ("Amateur" if not CareerState.is_pro(0) else "#"+str(CareerState.world_rank(0)))
	for item in [["RANK",rank],["AGE",str(CareerState.age_of(0))],["W–L","%d–%d" % [CareerState.data.wins,CareerState.data.losses]],["RANKING £",compact_number(CareerState.total_points(0))],["PRIZE £",compact_number(int(CareerState.data.earnings))],["BANK £",compact_number(int(CareerState.data.finance.cash))]]:
		var cell=VBoxContainer.new()
		cell.add_theme_constant_override("separation",0)
		cell.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		grid.add_child(cell)
		dash_text(cell,item[0],21,Color("b8c9c4"))
		dash_text(cell,item[1],31,Color("f5e1b4"))

	var training=dash_panel(body)
	training.get_parent().name="TrainingSummary"
	var report:Dictionary=CareerState.latest_training_report()
	var gains=0
	for row in report.get("weeks",[]): gains+=int(row.gain)
	dash_text(training,"HOW TRAINING WENT" if report.is_empty() else "HOW TRAINING WENT  •  +%d" % gains,23,Color("e5bd75"))
	if report.is_empty():
		dash_text(training,"No completed training yet.",27,Color("b8c9c4"))
	else:
		for row in report.weeks:
			var message=str(row.text)
			if row.has("skill"):
				var names=["Long Potting","Break Building","Cue Ball Control","Positional Recovery","Cue Action","Cue Ball Effects","Rest Play","Defense & Escape","Shot Selection","Tempo Control","Endgame"]
				message=names[int(row.skill)]+": "+("%d → %d" % [row.before,row.after] if int(row.gain)>0 else ("100 • maximum" if int(row.before)>=100 else "%d • unchanged" % int(row.before)))
			dash_text(training,"W%d  •  %s" % [row.week,message],25,Color("a7e4ba") if int(row.gain)>0 else Color("e2e9e9"))

	var month=dash_panel(body)
	dash_text(month,"UPCOMING MONTH",23,Color("e5bd75"))
	for offset in range(2):
		var turn=int(CareerState.data.turn)+offset
		var event=CareerState.event_at(turn)
		var message="No event" if event.is_empty() else str(event.name)
		if offset==0 and CareerState.can_enter_q_school(): message="Q School"
		dash_text(month,"%02d  •  %s" % [(turn-1)%26+1,message],25,Color("e2e9e9"))
	if not CareerState.data.history.is_empty():
		var h=CareerState.data.history.back()
		dash_text(month,"Last: %d–%d vs %s" % [h.us,h.them,h.opponent],24,Color("a7e4ba") if int(h.us)>int(h.them) else Color("e2e9e9"))

func compact_number(value:int)->String:
	var absolute=absi(value)
	var prefix="-" if value<0 else ""
	if absolute>=1000000000: return prefix+"%.1fB" % (float(absolute)/1000000000.0)
	if absolute>=1000000: return prefix+"%.1fM" % (float(absolute)/1000000.0)
	if absolute>=100000: return prefix+"%.1fK" % (float(absolute)/1000.0)
	return str(value)

func dash_text(parent:Control,value:String,font_size:int,color:Color=Color("f1f5ec"))->Label:
	var label_node=Label.new()
	label_node.text=value
	label_node.add_theme_font_size_override("font_size",font_size)
	label_node.add_theme_color_override("font_color",color)
	label_node.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	label_node.clip_text=true
	label_node.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	parent.add_child(label_node)
	return label_node

func dash_panel(parent:Control)->VBoxContainer:
	var p=PanelContainer.new()
	p.add_theme_stylebox_override("panel",skin(Color("172d2c"),Color("34504b"),16,8))
	p.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	parent.add_child(p)
	var v=VBoxContainer.new()
	v.add_theme_constant_override("separation",4)
	p.add_child(v)
	return v

func dash_button(parent:Control,title:String,action:Callable)->Button:
	var b=btn(parent,title,action)
	b.custom_minimum_size=Vector2(0,76)
	b.autowrap_mode=TextServer.AUTOWRAP_OFF
	b.clip_text=true
	b.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	b.add_theme_font_size_override("font_size",27)
	return b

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
		txt(r,CareerState.event_kind(item).to_upper()+"  •  "+CareerState.location_for(item)+"  •  %d players" % item.field+("  •  "+result if not result.is_empty() else ""),18,Color("a7c7b7"))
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
		var card=panel(body)
		var n=btn(card,"#%d  %s" % [i+1,CareerState.player(item.id).name],func(): show_tour_profile(int(item.id)))
		n.alignment=HORIZONTAL_ALIGNMENT_LEFT
		n.custom_minimum_size.y=82
		txt(card,"Age %d   •   £%d ranking earnings" % [CareerState.age_of(int(item.id)),item.points],21,Color("b8c9c4"))

func show_profile():
	tab="Profile"
	clear_screen("PLAYER PROFILE",subtitle())
	var p = CareerState.player(0)
	txt(body,"Age %d • %s" % [CareerState.age_of(0),"Retired" if CareerState.is_retired(0) else ("Professional" if CareerState.is_pro(0) else "Amateur")],22)
	if CareerState.data.has("origins"):
		var trait_panel=panel(body)
		txt(trait_panel,"ORIGINS TRAITS",21,Color("a7c7b7"))
		for k in Origins.TRAITS: txt(trait_panel,"%s: %d / 100" % [k.capitalize(),int(CareerState.data.origins.traits[k])],18)
	var life=panel(body)
	txt(life,"CAREER LONGEVITY",24,Color("e5bd75"))
	txt(life,"%.1f years between first and last competition • %d comeback(s)" % [CareerState.career_span(0),int(p.comebacks)],20)
	if CareerState.is_pro(0) and not CareerState.is_retired(0): txt(life,"Tour card through season %d" % int(p.card_until),20)
	if CareerState.career_span(0)>64.0: txt(life,"64-YEAR LONGEVITY BENCHMARK SURPASSED",21,Color("a7e4ba"))
	if not CareerState.active_event():
		if CareerState.is_retired(0): btn(life,"Begin comeback (Q School)",func(): CareerState.set_retired(0,false); show_dashboard())
		else: btn(life,"Consider retirement",confirm_retirement)
	var attributes=panel(body)
	txt(attributes,"ATTRIBUTES",26,Color("e5bd75"))
	txt(attributes,"Every skill can reach 100. Higher ratings develop more slowly.",21,Color("b8c9c4"))
	for i in range(11):
		attribute_row(attributes,i,int(p.skills[i]))


func show_history():
	clear_screen("CAREER HISTORY",subtitle())
	var summary=panel(body)
	var st:Dictionary=CareerState.player(0).stats
	txt(summary,"CAREER STATISTICS",22,Color("a7c7b7"))
	for key in ["wins","losses","frames_won","frames_lost","centuries","maximums","highest","titles","ranking_titles","triple_crown","deciders_won","deciders_lost","best_rank"]:
		txt(summary,"%s: %d" % [key.replace("_"," ").capitalize(),int(st[key])],19)
	for pair in [["Potting","pots","attempts"],["Long potting","long_pots","long_attempts"],["Legal safety","safeties","safety_attempts"]]:
		var count=int(st[pair[2]])
		txt(summary,"%s: %s" % [pair[0],"—" if count==0 else "%.1f%%" % (100.0*float(st[pair[1]])/count)],19)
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
	var headlines=panel(body)
	txt(headlines,"TOUR NEWS",22,Color("a7c7b7"))
	var news_items:Array=CareerState.data.news
	for i in range(news_items.size()-1,maxi(-1,news_items.size()-21),-1): txt(headlines,str(news_items[i].text),18)
	var log=panel(body)
	txt(log,"TOUR GENERATIONS",22,Color("a7c7b7"))
	var news:Array=CareerState.data.longevity_log
	for i in range(news.size()-1,maxi(-1,news.size()-21),-1): txt(log,"Season %d: %s" % [int((int(news[i].turn)-1)/26)+1,news[i].text],18)
	if CareerState.data.has("origins"):
		var origin_panel=panel(body)
		txt(origin_panel,"ORIGINS — YOUR LIFE STORY",22,Color("a7c7b7"))
		for h in CareerState.data.origins.history:
			txt(origin_panel,"Age %d • %s" % [int(h.age),h.title],19)
			txt(origin_panel,"%s — %s" % [h.choice,h.result],17)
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
			var draft=CareerState.origin_slot(i)
			if not draft.is_empty():
				txt(p,"%s • Origins, age %d" % [draft.name,Origins.age_now(draft)],22)
				btn(p,"Continue Origins",func(): CareerState.select_slot(i); CareerState.menu_seen=true; show_origins())
			else:
				txt(p,"Empty slot",19)
				btn(p,"New career — Origins",func(): CareerState.select_slot(i); CareerState.menu_seen=true; show_origin_setup())
				btn(p,"Quick start — dice",func():
					CareerState.select_slot(i)
					CareerState.menu_seen=true
					rolled.resize(11)
					rolled.fill(-1)
					rerolls_left=MAX_REROLLS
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
	txt(body,"Choose one skill for each week. Improvement gets harder at higher ratings. Aptitude, coaching, age and practice facilities affect the rate.",22)
	for week in range(2):
		var p=panel(body)
		txt(p,"WEEK %d" % (week+1),23,Color("a7c7b7"))
		var select=OptionButton.new()
		select.add_item("No training focus")
		for i in range(11):
			select.add_item("%s (%d/100)" % [CareerState.SKILL_NAMES[i],CareerState.player(0).skills[i]])
		select.select(int(CareerState.data.training_focus[week])+1)
		select.custom_minimum_size.y=88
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

func show_origin_setup():
	tab="Origins"
	clear_screen("ORIGINS","Your life before the professional tour")
	var p=panel(body)
	txt(p,"Every career begins with a different story. Your decisions, natural aptitude and mini-game performance shape your 11 snooker attributes.",22)
	txt(p,"Player name",20)
	var n=LineEdit.new()
	n.placeholder_text="Enter your name"
	n.max_length=36
	n.custom_minimum_size.y=88
	p.add_child(n)
	txt(p,"Age when you first attempt Q School (16+)",20)
	var a=LineEdit.new()
	a.text="17"
	a.custom_minimum_size.y=88
	p.add_child(a)
	txt(p,"Begin at age five. Later entry ages include additional adult-life events.",18,Color("a7c7b7"))
	var start=btn(p,"Begin Origins",func():
		var value=a.text.strip_edges()
		if value.is_valid_int() and int(value)>=16 and CareerState.begin_origin(n.text.strip_edges(),int(value)): show_origins()
	)
	start.disabled=true
	var refresh=func():
		var value=a.text.strip_edges()
		start.disabled=n.text.strip_edges().is_empty() or not value.is_valid_int() or int(value)<16
	n.text_changed.connect(func(_v): refresh.call())
	a.text_changed.connect(func(_v): refresh.call())
	btn(body,"Back to saves",show_saves)

func show_origins(start_challenge:bool=false):
	tab="Origins"
	var d:Dictionary=CareerState.origin_draft
	if CareerState.exists() or d.is_empty(): show_saves(); return
	clear_screen("ORIGINS","%s • Age %d • Q School at %d" % [d.name,Origins.age_now(d),int(d.entry_age)])
	var progress=ProgressBar.new()
	progress.max_value=d.ages.size()
	progress.value=int(d.step)
	progress.custom_minimum_size.y=22
	body.add_child(progress)
	if not d.history.is_empty():
		var h=d.history.back()
		var result=panel(body)
		txt(result,"PREVIOUS EVENT • "+str(h.title),18,Color("a7c7b7"))
		txt(result,str(h.result),20)
	if not d.mini.is_empty():
		show_origin_mini(d,start_challenge)
	elif Origins.ready_to_finish(d):
		var finish=panel(body)
		txt(finish,"YOUR STORY SO FAR",26,Color("a7e4ba"))
		txt(finish,"At age %d, you are ready to attempt Q School."%int(d.entry_age),22)
		for i in range(11): txt(finish,"%s: %d / 100" % [CareerState.SKILL_NAMES[i],int(d.skills[i])],19)
		btn(finish,"Begin amateur career",func():
			if CareerState.finish_origin(): show_dashboard()
		)
	else:
		var event=Origins.event_for(d)
		var p=panel(body)
		txt(p,str(event[1]),28,Color("d9f4e3"))
		txt(p,str(event[2]),22)
		for i in range(3):
			var choice=btn(p,str(event[3+i][0]),func(): CareerState.origin_choose(i); show_origins())
			choice.custom_minimum_size.y=108
			choice.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		var traits=panel(body)
		txt(traits,"YOUR BACKGROUND",17,Color("a7c7b7"))
		txt(traits,["Limited resources","Ordinary circumstances","Supportive resources"][int(d.background)],20)
		for k in Origins.TRAITS: txt(traits,"%s: %d" % [k.capitalize(),int(d.traits[k])],18)
	btn(body,"Save and return to saves",show_saves)

func show_origin_mini(d:Dictionary,start_challenge:bool=false):
	var kind:String=d.mini.kind
	# Previously entered memory digits are resumed without exposing the pattern again.
	var resuming_memory=kind=="memory" and not d.mini.guesses.is_empty()
	if not start_challenge and not resuming_memory:
		show_mini_ready(kind)
		return
	var p=panel(body)
	mini_started=Time.get_ticks_msec()
	if kind=="timing":
		txt(p,"CUE TIMING",27,Color("d9f4e3"))
		txt(p,"Tap Strike when the moving meter reaches the target percentage.",20)
		mini_target=float(d.mini.target)
		txt(p,"Target: %d%%" % roundi(mini_target*100),24,Color("a7e4ba"))
		mini_meter=ProgressBar.new()
		mini_meter.max_value=100
		mini_meter.custom_minimum_size.y=46
		p.add_child(mini_meter)
		mini_action=btn(p,"Strike",func():
			var v=float(mini_meter.value)/100.0
			CareerState.origin_mini(roundi(clampf(1.0-absf(v-mini_target)*3.0,0.0,1.0)*100.0))
			show_origins()
		)
		mini_action.custom_minimum_size.y=100
		mini_mode="timing"
	elif kind=="reaction":
		txt(p,"REACTION TEST",27,Color("d9f4e3"))
		txt(p,"Wait for GO, then tap as quickly as you can. An early tap counts as a false start.",20)
		mini_wait=float(d.mini.wait)
		mini_hint=txt(p,"WAIT",30,Color("e9be78"))
		mini_action=btn(p,"Tap",func():
			var elapsed=float(Time.get_ticks_msec()-mini_started)/1000.0-mini_wait
			var score=0 if elapsed<0.0 else roundi(clampf(1.15-elapsed*1.35,0.0,1.0)*100.0)
			CareerState.origin_mini(score)
			show_origins()
		)
		mini_action.custom_minimum_size.y=100
		mini_mode="reaction"
	else:
		txt(p,"PATTERN MEMORY",27,Color("d9f4e3"))
		txt(p,"Memorise the four numbers, then enter them in order.",20)
		var guesses:Array=d.mini.guesses
		var digits:Array=[]
		for v in d.mini.sequence: digits.append(str(int(v)))
		mini_hint=txt(p,"   ".join(digits) if guesses.is_empty() else "Entered %d / 4" % guesses.size(),30)
		var grid=GridContainer.new()
		grid.columns=2
		p.add_child(grid)
		for i in range(1,5):
			var b=btn(grid,str(i),func():
				CareerState.origin_memory(i)
				show_origins()
			)
			b.custom_minimum_size=Vector2(120,100)
			b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			b.disabled=guesses.is_empty()
			memory_buttons.append(b)
		if guesses.is_empty(): mini_mode="memory"
	btn(p,"Skip challenge",func(): CareerState.origin_mini(0); show_origins())

func _process(_delta):
	if mini_mode.is_empty(): return
	var elapsed=float(Time.get_ticks_msec()-mini_started)/1000.0
	match mini_mode:
		"timing":
			if is_instance_valid(mini_meter): mini_meter.value=(1.0-absf(fmod(elapsed*1.2,2.0)-1.0))*100.0
		"reaction":
			if elapsed>=mini_wait and is_instance_valid(mini_hint):
				mini_hint.text="GO!"
				mini_hint.add_theme_color_override("font_color",Color("a7e4ba"))
		"memory":
			if elapsed>=2.4:
				if is_instance_valid(mini_hint): mini_hint.text="Enter the sequence"
				for b in memory_buttons:
					if is_instance_valid(b): b.disabled=false
				mini_mode=""

func select_management(parent:Control,title:String,options:Array,key:String):
	txt(parent,title,20,Color("a7c7b7"))
	var selector=OptionButton.new()
	for name in options: selector.add_item(str(name))
	selector.select(int(CareerState.data.finance[key]))
	selector.custom_minimum_size.y=88
	parent.add_child(selector)
	selector.item_selected.connect(func(i): CareerState.set_management(key,i); show_management())

func show_management():
	tab="Management"
	clear_screen("CAREER MANAGEMENT",subtitle())
	var f:Dictionary=CareerState.data.finance
	var p=panel(body)
	txt(p,"Bank balance: £%d" % int(f.cash),28,Color("a7e4ba"))
	txt(p,"Sponsorship per fortnight: £%d" % int(f.sponsor),19)
	txt(p,"Debt is allowed; management costs and travel are deducted automatically.",17)
	var plans=panel(body)
	txt(plans,"MATCH GAME PLAN",22,Color("a7c7b7"))
	var plan=OptionButton.new()
	for n in CareerState.PLANS: plan.add_item(n)
	plan.select(int(CareerState.player(0).plan))
	plan.custom_minimum_size.y=88
	plans.add_child(plan)
	plan.item_selected.connect(func(i): CareerState.set_plan(i))
	txt(plans,"Styles change shot execution and the balance of attacking and safety skills.",18)
	select_management(p,"Coach — £180/fortnight if hired",CareerState.COACHES,"coach")
	select_management(p,"Practice facility",["Local club — free","Practice room — £100","Elite academy — £280"],"facility")
	select_management(p,"Practice partner",["None","Regular partner — £55/fortnight"],"partner")
	select_management(p,"Agent — commission on prizes",["Self-managed — 0%","Independent — 8%","Elite — 15%"],"agent")
	select_management(p,"Equipment upgrade — £350 per level",["Standard cue","Professional cue","Premium equipment"],"equipment")
	var entries=panel(body)
	txt(entries,"RECENT TRANSACTIONS",22,Color("a7c7b7"))
	for i in range(f.entries.size()-1,maxi(-1,f.entries.size()-31),-1):
		var tx=f.entries[i]
		txt(entries,"%s — %s£%d" % [tx.reason,"+" if int(tx.amount)>=0 else "-",absi(int(tx.amount))],18)

func show_tour_profile(id:int):
	tab="Rankings"
	var p:Dictionary=CareerState.player(id)
	clear_screen(str(p.name),"Age %d • %s" % [CareerState.age_of(id),"Retired" if CareerState.is_retired(id) else "Tour player"])
	btn(body,"Back to rankings",show_rankings)
	var panel_stats=panel(body)
	for key in ["wins","losses","frames_won","frames_lost","titles","ranking_titles","triple_crown","best_rank","earnings","highest","centuries"]:
		txt(panel_stats,"%s: %d" % [key.replace("_"," ").capitalize(),int(p.stats[key])],19)
	txt(panel_stats,"Game plan: "+CareerState.PLANS[int(p.plan)],19)
	var h2h=CareerState.player(0).rivals.get(str(id),{})
	if id!=0 and not h2h.is_empty(): txt(panel_stats,"Your head-to-head: %d–%d" % [h2h.wins,h2h.losses],20)
	var skills=panel(body)
	for i in range(11): attribute_row(skills,i,int(p.skills[i]))
	var results=panel(body)
	txt(results,"RECENT MATCHES",22,Color("a7c7b7"))
	var archive:Array=CareerState.data.match_archive
	var shown=0
	for i in range(archive.size()-1,-1,-1):
		var row=archive[i]
		if int(row.a)!=id and int(row.b)!=id: continue
		txt(results,"%s — %s %d–%d %s" % [row.event,CareerState.player(int(row.a)).name,row.fa,row.fb,CareerState.player(int(row.b)).name],18)
		shown+=1
		if shown>=15: break

func show_bracket():
	tab="Schedule"
	var bracket=CareerState.tournament_view()
	if bracket.is_empty(): show_dashboard(); return
	clear_screen(str(bracket.info.name),CareerState.ROUND_NAMES[int(bracket.round)]+" • "+CareerState.location_for(bracket.info))
	btn(body,"Back to dashboard",show_dashboard)
	if not CareerState.active_event():
		btn(body,"Simulate this round",func(): CareerState.advance_spectator_round(); show_bracket())
	var draw:Array=bracket.draw
	for i in range(0,draw.size(),2):
		var a=int(draw[i])
		var b=int(draw[i+1])
		var p=panel(body)
		var name_a="Bye" if a<0 else str(CareerState.player(a).name)
		var name_b="Bye" if b<0 else str(CareerState.player(b).name)
		txt(p,"%s vs %s" % [name_a,name_b],21)
		var key=CareerState.watched_key(a,b,int(bracket.round))
		var result:Dictionary=bracket.get("watched",{}).get(key,{})
		if not result.is_empty(): txt(p,"Completed: %d–%d" % [result.fa,result.fb],19,Color("a7e4ba"))
		elif CareerState.can_watch_pair(a,b):
			btn(p,"Watch in 3D",func():
				if CareerState.request_watch(a,b): get_tree().change_scene_to_file("res://Main.tscn")
			)
		elif a==0 or b==0: txt(p,"Your match",18,Color("a7e4ba"))

func skin(fill:Color,edge:Color,radius:int,padding:int)->StyleBoxFlat:
	var style=StyleBoxFlat.new()
	style.bg_color=fill
	style.border_color=edge
	style.set_border_width_all(2)
	style.set_corner_radius_all(radius)
	style.content_margin_left=padding
	style.content_margin_right=padding
	style.content_margin_top=padding
	style.content_margin_bottom=padding
	return style

func career_theme()->Theme:
	var th=Theme.new()
	th.default_font_size=29
	for kind in ["Button","OptionButton"]:
		th.set_stylebox("normal",kind,skin(Color("1d493a"),Color("376654"),14,12))
		th.set_stylebox("hover",kind,skin(Color("285c49"),Color("8dd0a5"),14,12))
		th.set_stylebox("pressed",kind,skin(Color("306b52"),Color("a4dfb8"),14,12))
		th.set_stylebox("disabled",kind,skin(Color("243733"),Color("40534c"),14,12))
		th.set_stylebox("focus",kind,skin(Color("00000000"),Color("e5bd75"),14,2))
		th.set_color("font_color",kind,Color("f2f7ed"))
		th.set_color("font_disabled_color",kind,Color("84978f"))
	th.set_stylebox("normal","LineEdit",skin(Color("102422"),Color("477366"),12,14))
	th.set_stylebox("focus","LineEdit",skin(Color("102422"),Color("e5bd75"),12,14))
	th.set_color("font_color","LineEdit",Color("ffffff"))
	th.set_color("font_placeholder_color","LineEdit",Color("a6bbb1"))
	th.set_stylebox("panel","PopupMenu",skin(Color("193b31"),Color("6b9280"),12,8))
	th.set_stylebox("hover","PopupMenu",skin(Color("32634e"),Color("8bd8a7"),8,8))
	th.set_constant("v_separation","PopupMenu",20)
	th.set_stylebox("background","ProgressBar",skin(Color("0b201d"),Color("34554c"),8,0))
	th.set_stylebox("fill","ProgressBar",skin(Color("70ba93"),Color("70ba93"),8,0))
	th.set_constant("separation","HBoxContainer",12)
	th.set_constant("separation","VBoxContainer",10)
	return th

func attribute_row(parent:Control,index:int,value:int):
	var heading=HBoxContainer.new()
	parent.add_child(heading)
	var name=txt(heading,CareerState.SKILL_NAMES[index],22)
	name.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	name.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var value_label=txt(heading,"%d / 100" % value,25,Color("f5e1b4"))
	value_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	var bar=ProgressBar.new()
	bar.max_value=100
	bar.value=value
	bar.show_percentage=false
	bar.custom_minimum_size.y=26
	parent.add_child(bar)

func show_mini_ready(kind:String):
	var titles={"timing":"Cue timing","reaction":"Reaction test","memory":"Pattern memory"}
	var instructions={"timing":"A meter will move back and forth. Tap Strike as close to the target percentage as possible.","reaction":"Wait for GO, then tap quickly. Tapping early counts as a false start.","memory":"Four numbers will appear briefly. Memorise them, then enter them in the same order."}
	var heading=str(titles.get(kind,"Mini-game"))
	var directions=str(instructions.get(kind,"Start when you are ready."))
	var placeholder=panel(body)
	txt(placeholder,"UPCOMING MINI-GAME",20,Color("e5bd75"))
	txt(placeholder,heading,28)
	txt(placeholder,"The challenge is paused until you are ready.",20)
	var overlay=Control.new()
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter=Control.MOUSE_FILTER_STOP
	var dim=ColorRect.new()
	dim.color=Color("000000b8")
	overlay.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter=Control.MOUSE_FILTER_STOP
	var center=CenterContainer.new()
	overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter=Control.MOUSE_FILTER_STOP
	var dialog=PanelContainer.new()
	dialog.custom_minimum_size.x=610
	dialog.add_theme_stylebox_override("panel",skin(Color("172d2c"),Color("e5bd75"),22,24))
	center.add_child(dialog)
	var contents=VBoxContainer.new()
	contents.add_theme_constant_override("separation",18)
	dialog.add_child(contents)
	txt(contents,"READY FOR A MINI-GAME?",26,Color("e5bd75"))
	txt(contents,heading,32)
	txt(contents,directions,22)
	txt(contents,"Nothing starts until you tap the button below.",20,Color("b8c9c4"))
	mini_ready_button=btn(contents,"I'm ready — start",func(): show_origins(true))
	mini_ready_button.custom_minimum_size.y=100
	btn(contents,"Not now — save and exit",show_saves)
