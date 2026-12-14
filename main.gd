extends Node3D

const Sim = preload("res://table_sim.gd")
const ENGINE_REVISION = "15"
const Referee=preload("res://referee.gd")
const Arena=preload("res://arena.gd")
const SpinPicker=preload("res://spin_picker.gd")
const Instant=preload("res://instant_result.gd")
const NAMES = ["Break Builder","Grinder","Long-Pot Ambusher","Technician","Escape Artist","Young Chaos Prodigy"]
const SKILLS = [
	[14,18,17,14,16,15,12,10,13,14,15],
	[12,13,14,16,14,12,14,18,17,16,15],
	[18,14,13,12,15,16,11,11,12,13,13],
	[13,16,16,14,18,14,13,12,14,14,16],
	[11,12,13,15,13,12,16,19,15,15,13],
	[16,16,14,11,13,17,10,10,11,12,12]]
const BALL_NAMES = ["white","red","yellow","green","brown","blue","pink","black"]
const COLORS = [Color.WHITE,Color("be161f"),Color("eacb16"),Color("218148"),Color("754324"),Color("2452be"),Color("e88aaa"),Color("121319")]
var sim = Sim.new()
var meshes: Array[MeshInstance3D] = []
var camera: Camera3D
var arena:Node3D
var camera_index=0
var score_label: Label
var format_label: Label
var status_label: Label
var snooker_label: Label
var log_label: RichTextLabel
var mode_button: Button
var skill_label: Label
var player_select: OptionButton
var opponent_select: OptionButton
var length_select: OptionButton
var speed_select: OptionButton
var shot_button: Button
var safety_button: Button
var camera_button: Button
var instant_button:Button
var manual_button:Button
var manual_panel:PanelContainer
var manual_power:HSlider
var manual_spin_picker:Control
var manual_spin_panel:PanelContainer
var manual_spin_text:Label
var manual_target:OptionButton
var manual_strike_button:Button
var manual_hint:Label
var manual_guide:MeshInstance3D
var manual_enabled=false
var manual_direction=Vector2.RIGHT
var instant_pending=false
var instant_finished=false
var active = 0
var scores = [0,0]
var frames = [0,0]
var selected = [1,2]
var target_frames = 3
var phase = 1 # 1 red; 0 nominated color; 2..7 final colors
var nominated = 1
var current_break = 0
var high_break = [0,0]
var match_metrics:Dictionary={}
var planned_pot=false
var planned_long=false
var plan_picker:OptionButton
var shot_count = 0
var automatic = false
var shot_in_progress = false
var match_over = false
var between_frames = false
var delay = 0.0
var accumulator = 0.0
var speed = 4.0
var overhead = false
var force_safety = false
var chasing_snookers = false
var pre_stroke:Dictionary={}
var free_ball_available=false
var free_nomination=-1
var miss_sequence=0
var miss_warning=false
var cue_in_hand=false
var messages: Array[String] = []
var seed_value = 0
var career_match = false
var watch_match=false
var watch_info:Dictionary={}
var frame_seconds=0.0
var timed_frame=false
var career_skills: Array = []
var previous_snapshot: Dictionary = {}
var career_names = ["You","Opponent"]
var return_button: Button

func _ready():
	if OS.has_feature("mobile"):
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_LANDSCAPE)
	get_window().content_scale_size = Vector2i(1280,720)
	seed_value = int(Time.get_unix_time_from_system())
	sim.rng.seed = seed_value
	career_match = CareerState.match_requested and CareerState.can_play()
	watch_match=not career_match and not CareerState.watch_request.is_empty()
	if watch_match:
		watch_info=CareerState.watch_request.duplicate(true)
		career_skills=[CareerState.effective_skills(int(watch_info.a)),CareerState.effective_skills(int(watch_info.b))]
		career_names=[CareerState.player(int(watch_info.a)).name,CareerState.player(int(watch_info.b)).name]
	if career_match:
		var opponent = CareerState.player(CareerState.opponent_id())
		career_skills = [CareerState.effective_skills(0),CareerState.effective_skills(CareerState.opponent_id())]
		previous_snapshot = CareerState.data.get("match_snapshot",{}).duplicate(true)
		career_names = [CareerState.player(0).name,opponent.name]
	timed_frame=(career_match and str(CareerState.data.event.info.name)=="Shoot Out") or (watch_match and str(watch_info.event)=="Shoot Out")
	make_world()
	make_ui()
	start_match()
	if career_match and not previous_snapshot.is_empty(): restore_match(previous_snapshot)
	checkpoint()

func make_world():
	arena=Arena.new()
	add_child(arena)
	arena.build(sim.pockets)
	camera=arena.camera

func update_camera():
	camera_index=(camera_index+1)%4
	arena.set_camera(camera_index)
	if camera_button!=null: camera_button.text=arena.camera_names[camera_index]

func label(parent: Control, txt: String, size: int) -> Label:
	var n = Label.new()
	n.text = txt
	n.add_theme_font_size_override("font_size",size)
	parent.add_child(n)
	return n

func button(parent: Control, txt: String, action: Callable) -> Button:
	var n = Button.new()
	n.text = txt
	n.custom_minimum_size = Vector2(100,48)
	n.add_theme_font_size_override("font_size",19)
	n.pressed.connect(action)
	parent.add_child(n)
	return n

func option(parent: Control, items: Array, index: int) -> OptionButton:
	var n = OptionButton.new()
	n.custom_minimum_size = Vector2(130,44)
	n.add_theme_font_size_override("font_size",17)
	for item in items: n.add_item(str(item))
	n.select(index)
	parent.add_child(n)
	return n

func make_ui():
	var layer = CanvasLayer.new()
	add_child(layer)
	var base = Control.new()
	layer.add_child(base)
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var top = PanelContainer.new()
	base.add_child(top)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_bottom = 164
	var top_style=StyleBoxFlat.new()
	top_style.bg_color=Color("101c26e8")
	top.add_theme_stylebox_override("panel",top_style)
	var topcol = VBoxContainer.new()
	topcol.add_theme_constant_override("separation",1)
	top.add_child(topcol)
	var settings = HBoxContainer.new()
	settings.alignment = BoxContainer.ALIGNMENT_CENTER
	topcol.add_child(settings)
	if career_match:
		label(settings,CareerState.data.event.info.name+"  •  "+CareerState.ROUND_NAMES[int(CareerState.data.event.round)],22)
		plan_picker=option(settings,CareerState.PLANS,int(CareerState.player(0).plan))
		plan_picker.item_selected.connect(func(i):
			if between_frames or shot_count==0:
				CareerState.set_plan(i)
				career_skills[0]=CareerState.effective_skills(0)
			else: plan_picker.select(int(CareerState.player(0).plan))
		)
		return_button = button(settings,"Save & exit",func():
			if not shot_in_progress:
				checkpoint()
				get_tree().change_scene_to_file("res://Career.tscn")
		)
	elif watch_match:
		label(settings,str(watch_info.event)+" • Spectator",22)
		return_button=button(settings,"Exit spectator",func():
			CareerState.watch_request={}
			get_tree().change_scene_to_file("res://Career.tscn")
		)
	else:
		label(settings,"YOU",18)
		player_select = option(settings,NAMES,1)
		label(settings,"VS",18)
		opponent_select = option(settings,NAMES,2)
		length_select = option(settings,["Bo3","Bo5","Bo7","Bo9"],1)
		button(settings,"New match",start_match)
	score_label = label(topcol,"",28)
	score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	format_label=label(topcol,"",28)
	format_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	format_label.add_theme_color_override("font_color",Color("f3d193"))
	status_label = label(topcol,"",18)
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	snooker_label=label(topcol,"",20)
	snooker_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	snooker_label.add_theme_color_override("font_color",Color("e9be78"))
	var bottom = PanelContainer.new()
	base.add_child(bottom)
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_top = -123
	var bottom_style=StyleBoxFlat.new()
	bottom_style.bg_color=Color("101c26ed")
	bottom.add_theme_stylebox_override("panel",bottom_style)
	var col = VBoxContainer.new()
	col.add_theme_constant_override("separation",2)
	bottom.add_child(col)
	log_label = RichTextLabel.new()
	log_label.custom_minimum_size = Vector2(0,48)
	log_label.fit_content = false
	log_label.scroll_following = true
	log_label.add_theme_font_size_override("normal_font_size",16)
	col.add_child(log_label)
	var controls = HBoxContainer.new()
	controls.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(controls)
	mode_button = button(controls,"Play",toggle_auto)
	shot_button = button(controls,"Next shot",next_shot)
	safety_button = button(controls,"Safety",choose_safety)
	speed_select = option(controls,["1x","2x","4x","8x","16x","32x"],2)
	speed_select.item_selected.connect(func(i): speed = float([1,2,4,8,16,32][i]))
	camera_button = button(controls,"Broadcast",update_camera)
	instant_button=button(controls,"Instant Result",request_instant_result)
	if not watch_match: manual_button=button(controls,"Manual",toggle_manual)
	make_manual_controls(base)
	skill_label = label(col,"",15)
	skill_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func start_match():
	if career_match:
		target_frames = int((CareerState.best_of()+1)/2)
	elif watch_match:
		target_frames=int((int(watch_info.best_of)+1)/2)
	else:
		selected = [player_select.selected,opponent_select.selected]
		target_frames = length_select.selected+2
	frames = [0,0]
	high_break = [0,0]
	match_metrics={}
	manual_enabled=false
	instant_pending=false
	instant_finished=false
	match_over = false
	automatic = false
	mode_button.text = "Play"
	messages.clear()
	begin_frame()

func begin_frame():
	frame_seconds=0.0
	pre_stroke={}
	free_ball_available=false
	free_nomination=-1
	miss_sequence=0
	miss_warning=false
	cue_in_hand=false
	sim.rack()
	scores = [0,0]
	active = (frames[0]+frames[1])%2
	phase = 1
	current_break = 0
	shot_count = 0
	shot_in_progress = false
	between_frames = false
	delay = 0.0
	accumulator = 0.0
	if meshes.is_empty():
		for b in sim.balls:
			meshes.append(arena.make_ball(COLORS[b.value]))
	sync_meshes()
	say("Frame %d — %s to break." % [frames[0]+frames[1]+1,who(active)])
	update_score()

func who(i: int) -> String:
	return career_names[i] if career_match or watch_match else ("You" if i==0 else "Opponent")

func say(s: String):
	messages.append(s)
	if messages.size()>8: messages.pop_front()
	log_label.text = "\n".join(messages)
	log_label.scroll_to_line(maxi(0,log_label.get_line_count()-3))

func sync_meshes():
	for i in range(meshes.size()):
		var b = sim.balls[i]
		meshes[i].visible = b.live
		meshes[i].position = Vector3(b.p.x,Sim.R,b.p.y)
		arena.sync_ball(i,b.p,b.live)

func update_score():
	score_label.text = "%s  %d   [%d – %d]   %d  %s" % [who(0),scores[0],frames[0],frames[1],scores[1],who(1)]
	var target = "colour" if phase==0 else BALL_NAMES[phase]
	format_label.text="BEST OF %d   •   FIRST TO %d" % [target_frames*2-1,target_frames]
	status_label.text = "%s   •   %s on   •   Break %d   •   %d reds" % [who(active),target,current_break,sim.reds()]
	skill_label.text = "%s vs %s   |   Highest breaks %d / %d" % [who(0) if career_match or watch_match else NAMES[selected[0]],who(1) if career_match or watch_match else NAMES[selected[1]],high_break[0],high_break[1]]
	if not between_frames and not match_over:
		var remaining=sim.points_remaining(phase)
		var behind=0 if scores[0]<scores[1] else 1
		var needed=sim.snookers_required(scores[1-behind]-scores[behind],phase)
		snooker_label.text="%d POINTS REMAINING" % remaining
		if needed>0:
			snooker_label.text+="  •  %s NEEDS %d SNOOKER%s" % [who(behind),needed,"" if needed==1 else "S"]
			if active==behind: snooker_label.text+="  •  SNOOKER MODE"
	else: snooker_label.text="FRAME COMPLETE"
	if free_ball_available: snooker_label.text+="  •  FREE BALL"
	if miss_warning: snooker_label.text+="  •  FINAL MISS WARNING"
	skill_label.text+="   |   Engine r"+ENGINE_REVISION
	shot_button.disabled = shot_in_progress or match_over
	safety_button.disabled = shot_in_progress or between_frames or match_over or active!=0
	if career_match or watch_match: return_button.disabled=shot_in_progress
	if watch_match: safety_button.disabled=true
	if timed_frame: status_label.text+="  •  %d s remaining" % maxi(0,600-int(frame_seconds))
	if target_frames>=10: status_label.text+="  •  Session %d" % (int((frames[0]+frames[1])/8)+1)
	if is_instance_valid(manual_button):
		manual_button.disabled=match_over or shot_in_progress or instant_pending
		manual_button.text="Auto mode" if manual_enabled else "Manual"
	refresh_manual_controls()
	instant_button.disabled=match_over or instant_pending
	instant_button.text="Finishing shot…" if instant_pending else "Instant Result"
	if instant_finished:
		score_label.text="%s  [%d – %d]  %s" % [who(0),frames[0],frames[1],who(1)]
		status_label.text="MATCH COMPLETE — INSTANT RESULT"
		snooker_label.text="Remaining frames simulated; played statistics retained."

func toggle_auto():
	if match_over: return
	if manual_enabled:
		manual_enabled=false
		refresh_manual_controls()
	automatic = not automatic
	mode_button.text = "Pause" if automatic else "Play"
	if automatic and not shot_in_progress: delay = 0.0

func choose_safety():
	if watch_match or active!=0 or shot_in_progress or between_frames or match_over or manual_enabled: return
	force_safety = true
	next_shot()

func next_shot():
	if match_over or shot_in_progress: return
	if between_frames:
		begin_frame()
		checkpoint()
		return
	if manual_enabled and active==0:
		refresh_manual_controls()
		return
	var legal: Array[int] = []
	for i in range(1,sim.balls.size()):
		var b = sim.balls[i]
		if not b.live: continue
		if (phase==0 and b.value>1) or b.value==phase:
			legal.append(i)
	if legal.is_empty():
		finish_frame()
		return
	if timed_frame and frame_seconds>=600 and scores[0]!=scores[1]:
		finish_frame()
		return
	var skills: Array = career_skills[active] if career_match or watch_match else SKILLS[selected[active]]
	if career_match:
		var id=0 if active==0 else CareerState.opponent_id()
		skills=CareerState.effective_skills(id)
	elif watch_match:
		skills=CareerState.effective_skills(int(watch_info.a) if active==0 else int(watch_info.b))
	if check_concession(): 
		checkpoint()
		return
	var remaining=sim.points_remaining(phase)
	var deficit=scores[1-active]-scores[active]
	var seek_snooker=sim.snookers_required(deficit,phase)>0
	var must_attack=deficit>remaining*0.55 and deficit<=remaining
	# On a colour after a red, the opponent's next ball is a red (or yellow).
	var reply_legal:Array[int]=[]
	if phase==0:
		for i in range(1,sim.balls.size()):
			if sim.balls[i].live and int(sim.balls[i].value)==(1 if sim.reds()>0 else 2): reply_legal.append(i)
	chasing_snookers=seek_snooker
	free_nomination=-1
	if free_ball_available and not seek_snooker:
		free_nomination=Referee.choose_free_ball(sim,phase,skills)
		if free_nomination>=0:
			legal=[free_nomination]
			say("%s nominates %s as a free ball." % [who(active),BALL_NAMES[sim.balls[free_nomination].value]])
	capture_stroke()
	var plan=sim.plan(legal,skills,force_safety or shot_count==0 or seek_snooker,must_attack and not seek_snooker,seek_snooker,reply_legal,phase,current_break>0)
	planned_pot=bool(plan.pot)
	planned_long=planned_pot and sim.balls[0].p.distance_to(sim.balls[int(plan.i)].p)>1.4
	free_ball_available=false
	cue_in_hand=false
	force_safety = false
	nominated = sim.balls[plan.i].value
	var description = "attempts the %s" % BALL_NAMES[nominated] if plan.pot else ("tries to lay a snooker on the %s" % BALL_NAMES[nominated] if seek_snooker else "plays safe / escape on %s" % BALL_NAMES[nominated])
	if bool(plan.get("develops_pack",false)): description+=" and tries to develop the reds"
	say("%s %s." % [who(active),description])
	arena.show_stroke(sim.balls[0].p,plan.dir,speed)
	sim.strike(plan.dir,plan.speed,plan.spin)
	shot_in_progress = true
	shot_count += 1
	if timed_frame: frame_seconds+=sim.rng.randf_range(7.0,15.0) if frame_seconds<300 else sim.rng.randf_range(5.0,10.0)
	update_score()

func _process(delta):
	if arena!=null: arena.animate_stroke(delta)
	if shot_in_progress:
		accumulator += minf(delta,0.1)*speed
		var steps = 0
		while accumulator>=Sim.DT and sim.moving and steps<1200:
			sim.step()
			accumulator -= Sim.DT
			steps += 1
		sync_meshes()
		if not sim.moving:
			accumulator = 0.0
			shot_in_progress = false
			resolve_shot()
			if instant_pending:
				instant_pending=false
				if not match_over: instant_result()
			else: checkpoint()
			delay = 0.65
	elif (automatic or (manual_enabled and active==1 and not between_frames)) and not match_over:
		delay -= delta*minf(speed,8.0)
		if delay<=0.0:
			next_shot()

func skills_for(i:int)->Array:
	return career_skills[i] if career_match or watch_match else SKILLS[selected[i]]

func capture_stroke():
	pre_stroke={"balls":sim.balls.duplicate(true),"phase":phase,"remaining":sim.points_remaining(phase),"deficit":absi(scores[0]-scores[1]),"in_hand":cue_in_hand}

func handle_foul(foul:int,wrong_contact:bool,old_phase:int):
	var offender=active
	var incoming=1-active
	scores[incoming]+=foul
	current_break=0
	var old=Sim.new()
	old.balls=pre_stroke.get("balls",sim.balls).duplicate(true)
	var old_legal=old.legal_for_phase(old_phase)
	var straight=Referee.full_contact(old,old_legal)
	var next_phase=Referee.next_on(sim,old_phase)
	var needed_before=int(pre_stroke.get("deficit",0))>int(pre_stroke.get("remaining",old.points_remaining(old_phase)))
	var needed_after=absi(scores[0]-scores[1])>sim.points_remaining(next_phase)
	var miss=Referee.is_miss(wrong_contact,needed_before,needed_after,miss_sequence,straight)
	say(("Foul and a miss" if miss else "Foul")+" — %d points to %s." % [foul,who(incoming)])
	free_ball_available=false
	free_nomination=-1
	if old_phase==7:
		if scores[0]!=scores[1]:
			finish_frame()
			return
		miss_sequence=0
		miss_warning=false
		active=incoming
		phase=7
		sim.respot(6)
		Referee.place_in_d(sim,phase,skills_for(active))
		cue_in_hand=true
		return
	if miss and straight and miss_warning and miss_sequence>=2:
		say("Third consecutive miss after warning. %s forfeits the frame." % who(offender))
		finish_frame(incoming)
		return
	var white_in_hand=not sim.balls[0].live
	var free_after=false
	if white_in_hand:
		free_after=Referee.place_in_d(sim,next_phase,skills_for(incoming))
	else:
		free_after=sim.snooker_quality(sim.balls[0].p,sim.legal_for_phase(next_phase))>=1.0
	var response=Referee.response(sim,old,next_phase,old_phase,skills_for(offender),skills_for(incoming),miss,miss_sequence+1 if straight else 0,free_after)
	if response=="restore" and miss:
		sim.balls=old.balls.duplicate(true)
		phase=old_phase
		active=offender
		cue_in_hand=bool(pre_stroke.get("in_hand",false))
		if straight:
			miss_sequence+=1
			if miss_sequence>=2:
				miss_warning=true
				say("Referee warns: another miss from this position loses the frame.")
		else:
			miss_sequence=0
			miss_warning=false
		say("%s requests replacement of all balls. %s plays again." % [who(incoming),who(offender)])
	elif response=="again":
		active=offender
		phase=next_phase
		miss_sequence=0
		miss_warning=false
		cue_in_hand=white_in_hand
		if white_in_hand: Referee.place_in_d(sim,phase,skills_for(active))
		say("%s asks %s to play again from the position left." % [who(incoming),who(offender)])
	else:
		active=incoming
		phase=next_phase
		miss_sequence=0
		miss_warning=false
		cue_in_hand=white_in_hand
		free_ball_available=free_after
		say("%s accepts the position." % who(incoming))
		if free_ball_available: say("Referee: FREE BALL.")
	sim.moving=false

func resolve_shot():
	var old_phase=phase
	var on=nominated if phase==0 else phase
	var free=free_nomination
	var wrong_contact=sim.first_hit<0
	if not wrong_contact:
		wrong_contact=sim.first_hit!=free if free>=0 else int(sim.balls[sim.first_hit].value)!=on
	var foul=0
	var points=0
	if wrong_contact:
		foul=maxi(4,on)
		if sim.first_hit>=0: foul=maxi(foul,int(sim.balls[sim.first_hit].value))
		if free>=0: foul=maxi(foul,int(sim.balls[free].value))
	var free_potted=false
	var actual_potted=0
	for i in sim.sunk:
		var value:int=sim.balls[i].value
		if i==free: free_potted=true
		elif value==on: actual_potted+=1
		else: foul=maxi(foul,maxi(4,maxi(on,value)))
	if free>=0:
		points=on*(actual_potted+(1 if free_potted else 0)) if on==1 else (on if free_potted or actual_potted>0 else 0)
	else: points=on*actual_potted
	if free>=0 and foul==0 and points==0 and sim.balls[0].live:
		var legal=sim.legal_for_phase(phase)
		var count=0
		for i in range(1,sim.balls.size()):
			if sim.balls[i].live: count+=1
		if count>2:
			var cover=sim.snooker_quality(sim.balls[0].p,legal)
			var live=sim.balls[free].live
			sim.balls[free].live=false
			var without=sim.snooker_quality(sim.balls[0].p,legal)
			sim.balls[free].live=live
			if cover>=1.0 and without<1.0: foul=maxi(4,maxi(on,int(sim.balls[free].value)))
	for i in sim.sunk:
		var value:int=sim.balls[i].value
		if i==free or (value>1 and (phase<=1 or foul>0)): sim.respot(i)
	free_nomination=-1
	free_ball_available=false
	if career_match or watch_match:
		var stats=metrics_for(active)
		if planned_pot:
			stats.attempts=int(stats.attempts)+1
			if planned_long: stats.long_attempts=int(stats.long_attempts)+1
			if foul==0 and points>0:
				stats.pots=int(stats.pots)+1
				if planned_long: stats.long_pots=int(stats.long_pots)+1
		else:
			stats.safety_attempts=int(stats.safety_attempts)+1
			if foul==0 and points==0: stats.safeties=int(stats.safeties)+1
		if foul==0 and points>0:
			if current_break<100 and current_break+points>=100: stats.centuries=int(stats.centuries)+1
			if current_break<147 and current_break+points==147: stats.maximums=int(stats.maximums)+1
			stats.highest=maxi(int(stats.highest),current_break+points)
	if foul>0:
		handle_foul(foul,wrong_contact,old_phase)
		if between_frames or match_over: return
	elif points>0:
		miss_sequence=0
		miss_warning=false
		scores[active]+=points
		current_break+=points
		high_break[active]=maxi(high_break[active],current_break)
		if chasing_snookers: say("%s accidentally pots %d points during a snooker attempt." % [who(active),points])
		else: say("%s pots %d points. Break: %d." % [who(active),points,current_break])
		if phase==1: phase=0
		elif phase==0: phase=1 if sim.reds()>0 else 2
		elif phase==7:
			if scores[0]==scores[1]:
				sim.respot(6)
				end_visit()
				Referee.place_in_d(sim,7,skills_for(active))
				cue_in_hand=true
				say("Scores level — respotted black.")
			else:
				finish_frame()
				return
		else:
			# A free ball alone does not remove the actual colour on.
			if free<0 or actual_potted>0: phase+=1
	else:
		miss_sequence=0
		miss_warning=false
		say("No pot. Visit ends.")
		end_visit()
		phase=Referee.next_on(sim,phase)
	pre_stroke={}
	if check_concession(): return
	var targets=sim.legal_for_phase(phase)
	if not targets.is_empty() and sim.snooker_quality(sim.balls[0].p,targets)>=1.0: say("%s is snookered." % who(active))
	sync_meshes()
	update_score()

func check_concession()->bool:
	if between_frames or match_over: return false
	var behind=0 if scores[0]<scores[1] else 1
	var needed=sim.snookers_required(scores[1-behind]-scores[behind],phase)
	if phase==7 and absi(scores[0]-scores[1])>7 and (active==behind or current_break==0):
		say("Only black remains; the frame is decided.")
		finish_frame()
		return true
	# Allow a scoring visit to finish, including centuries and maximum attempts.
	if needed>=4 and (active==behind or current_break==0):
		say("%s concedes — %d snookers required." % [who(behind),needed])
		finish_frame()
		return true
	return false

func end_visit():
	current_break = 0
	active = 1-active

func finish_frame(forced_winner:int=-1):
	var winner = forced_winner if forced_winner>=0 else (0 if scores[0]>scores[1] else 1)
	frames[winner] += 1
	say("%s wins the frame %d–%d." % [who(winner),scores[winner],scores[1-winner]])
	between_frames = true
	if frames[winner]>=target_frames:
		complete_result(winner)
	elif target_frames>=10 and (frames[0]+frames[1])%8==0:
		automatic=false
		mode_button.text="Play"
		say("Session complete — resume when ready.")
	sync_meshes()
	update_score()

func checkpoint():
	if not career_match or match_over or shot_in_progress: return
	var balls: Array=[]
	for b in sim.balls: balls.append({"value":b.value,"x":b.p.x,"y":b.p.y,"live":b.live})
	CareerState.data["match_snapshot"]={"engine_revision":ENGINE_REVISION,"metrics":match_metrics.duplicate(true),"frame_seconds":frame_seconds,"miss_sequence":miss_sequence,"miss_warning":miss_warning,"free_ball_available":free_ball_available,"cue_in_hand":cue_in_hand,"balls":balls,"scores":scores.duplicate(),"frames":frames.duplicate(),"active":active,"phase":phase,"nominated":nominated,"current_break":current_break,"high_break":high_break.duplicate(),"shot_count":shot_count,"between_frames":between_frames,"rng_state":str(sim.rng.state),"messages":Array(messages)}
	CareerState.save_career()

func restore_match(s: Dictionary):
	sim.balls.clear()
	for b in s.balls:
		sim.add_ball(int(b.value),Vector2(float(b.x),float(b.y)))
		sim.balls.back().live=bool(b.live)
	sim.moving=false
	scores=[int(s.scores[0]),int(s.scores[1])]
	frames=[int(s.frames[0]),int(s.frames[1])]
	active=int(s.active)
	phase=int(s.phase)
	nominated=int(s.nominated)
	current_break=int(s.current_break)
	high_break=[int(s.high_break[0]),int(s.high_break[1])]
	shot_count=int(s.shot_count)
	match_metrics=s.get("metrics",{}).duplicate(true)
	frame_seconds=float(s.get("frame_seconds",0.0))
	between_frames=bool(s.between_frames)
	miss_sequence=int(s.get("miss_sequence",0))
	miss_warning=bool(s.get("miss_warning",false))
	free_ball_available=bool(s.get("free_ball_available",false))
	cue_in_hand=bool(s.get("cue_in_hand",false))
	sim.rng.state=int(str(s.rng_state))
	messages.assign(s.messages)
	say("Match resumed — engine r"+ENGINE_REVISION+".")
	sync_meshes()
	if not between_frames: check_concession()
	update_score()

func metrics_for(side:int)->Dictionary:
	var key=str(side)
	if not match_metrics.has(key):
		match_metrics[key]={"centuries":0,"maximums":0,"highest":0,"pots":0,"attempts":0,"long_pots":0,"long_attempts":0,"safeties":0,"safety_attempts":0}
	return match_metrics[key]

func complete_result(winner:int):
	if match_over: return
	match_over=true
	automatic=false
	instant_pending=false
	between_frames=true
	mode_button.text="Play"
	say("MATCH: %s wins %d–%d." % [who(winner),frames[winner],frames[1-winner]])
	if career_match:
		var details={str(0):metrics_for(0),str(CareerState.opponent_id()):metrics_for(1),"instant_result":instant_finished}
		CareerState.complete_match(winner==0,frames[0],frames[1],high_break[0],details)
		return_button.disabled=false
		return_button.text="Return to career"
	elif watch_match:
		var details={str(int(watch_info.a)):metrics_for(0),str(int(watch_info.b)):metrics_for(1),"instant_result":instant_finished}
		CareerState.save_watch_result(frames[0],frames[1],details)
		return_button.text="Return to career"

func instant_skills(side:int)->Array:
	if career_match: return CareerState.effective_skills(0 if side==0 else CareerState.opponent_id())
	if watch_match: return CareerState.effective_skills(int(watch_info.a) if side==0 else int(watch_info.b))
	return skills_for(side)

func instant_probabilities()->Dictionary:
	var base=Instant.frame_probability(instant_skills(0),instant_skills(1))
	var live=not between_frames
	var current=base
	if live:
		var legal=sim.legal_for_phase(phase)
		var snookered=not legal.is_empty() and sim.snooker_quality(sim.balls[0].p,legal)>=1.0
		current=Instant.live_probability(base,scores,sim.points_remaining(phase),phase,active,current_break,snookered,free_ball_available,shot_count,timed_frame,600.0-frame_seconds)
	return {"base":base,"live":live,"current":current,"match":Instant.match_probability(frames,target_frames,base,live,current)}

func request_instant_result():
	if match_over or instant_pending: return
	automatic=false
	mode_button.text="Play"
	if shot_in_progress:
		instant_pending=true
		update_score()
	else: instant_result()

func instant_result()->bool:
	if match_over or shot_in_progress: return false
	var odds=instant_probabilities()
	var previous=frames.duplicate()
	frames=Instant.simulate(frames,target_frames,float(odds.base),bool(odds.live),float(odds.current),sim.rng)
	instant_finished=true
	say("Instant Result from %d–%d • %d unfinished frame(s) simulated." % [previous[0],previous[1],frames[0]+frames[1]-previous[0]-previous[1]])
	complete_result(0 if frames[0]>=target_frames else 1)
	update_score()
	return true

func make_manual_controls(base:Control):
	manual_panel=PanelContainer.new()
	base.add_child(manual_panel)
	manual_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	manual_panel.offset_top=-237
	manual_panel.offset_bottom=-123
	var style=StyleBoxFlat.new()
	style.bg_color=Color("122d27f2")
	manual_panel.add_theme_stylebox_override("panel",style)
	var col=VBoxContainer.new()
	manual_panel.add_child(col)
	manual_hint=label(col,"Tap the table to aim • choose ball, pace and spin",20)
	manual_hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var row=HBoxContainer.new()
	row.alignment=BoxContainer.ALIGNMENT_CENTER
	col.add_child(row)
	manual_target=option(row,["Red"],0)
	label(row,"Power",18)
	manual_power=HSlider.new()
	manual_power.min_value=0.25
	manual_power.max_value=5.0
	manual_power.step=0.05
	manual_power.value=2.2
	manual_power.custom_minimum_size=Vector2(185,42)
	row.add_child(manual_power)
	# The strike point on the cue ball replaces the one-axis spin slider.
	manual_spin_panel=PanelContainer.new()
	base.add_child(manual_spin_panel)
	manual_spin_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	manual_spin_panel.offset_left=-186
	manual_spin_panel.offset_right=-12
	manual_spin_panel.offset_top=-112
	manual_spin_panel.offset_bottom=112
	var spin_style=StyleBoxFlat.new()
	spin_style.bg_color=Color("122d27e8")
	spin_style.set_corner_radius_all(10)
	spin_style.set_content_margin_all(6)
	manual_spin_panel.add_theme_stylebox_override("panel",spin_style)
	var spin_col=VBoxContainer.new()
	spin_col.add_theme_constant_override("separation",1)
	manual_spin_panel.add_child(spin_col)
	var spin_title=label(spin_col,"CUE BALL SPIN",18)
	spin_title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	manual_spin_picker=SpinPicker.new()
	manual_spin_picker.custom_minimum_size=Vector2(144,144)
	manual_spin_picker.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	spin_col.add_child(manual_spin_picker)
	manual_spin_text=label(spin_col,"Centre",17)
	manual_spin_text.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	manual_spin_picker.spin_changed.connect(update_spin_caption)
	var reset=button(spin_col,"Centre",func(): manual_spin_picker.set_spin(Vector2.ZERO))
	reset.custom_minimum_size=Vector2(0,34)
	reset.add_theme_font_size_override("font_size",17)
	manual_spin_panel.hide()
	button(row,"Aim −",func(): manual_direction=manual_direction.rotated(-0.006); update_aim_guide())
	button(row,"Aim +",func(): manual_direction=manual_direction.rotated(0.006); update_aim_guide())
	manual_strike_button=button(row,"Strike",manual_strike)
	manual_panel.hide()
	manual_guide=MeshInstance3D.new()
	add_child(manual_guide)
	manual_guide.hide()

func toggle_manual():
	if watch_match or match_over or shot_in_progress: return
	manual_enabled=not manual_enabled
	automatic=false
	mode_button.text="Play"
	if manual_enabled:
		arena.set_camera(2)
		camera_index=2
		camera_button.text="Overhead"
		manual_direction=Vector2.RIGHT
		delay=0.0
	update_score()

func refresh_manual_controls():
	if not is_instance_valid(manual_panel): return
	var ready=manual_enabled and not watch_match and not match_over and not between_frames and not shot_in_progress and active==0
	manual_panel.visible=ready
	manual_spin_panel.visible=ready
	if not ready:
		if is_instance_valid(manual_guide): manual_guide.hide()
		return
	shot_button.disabled=true
	safety_button.disabled=true
	var old_id=manual_target.get_selected_id()
	manual_target.clear()
	if phase==0:
		for value in range(2,8):
			for i in sim.legal_for_phase(phase):
				if int(sim.balls[i].value)==value:
					manual_target.add_item(BALL_NAMES[value].capitalize(),i)
					break
	else:
		manual_target.add_item(BALL_NAMES[phase].capitalize(),-1)
		if free_ball_available:
			for i in range(1,sim.balls.size()):
				if sim.balls[i].live and int(sim.balls[i].value)!=phase:
					manual_target.add_item("Free "+BALL_NAMES[int(sim.balls[i].value)],i)
	var found=manual_target.get_item_index(old_id)
	manual_target.select(found if found>=0 else 0)
	manual_strike_button.disabled=manual_target.item_count==0
	update_aim_guide()

func _unhandled_input(event:InputEvent):
	if not is_instance_valid(manual_panel) or not manual_panel.visible: return
	var tap=false
	var point=Vector2.ZERO
	if event is InputEventScreenTouch and event.pressed:
		tap=true
		point=event.position
	elif event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		tap=true
		point=event.position
	if not tap: return
	var from=camera.project_ray_origin(point)
	var direction=camera.project_ray_normal(point)
	if absf(direction.y)<0.0001: return
	var distance=(Sim.R-from.y)/direction.y
	if distance<=0.0: return
	var world=from+direction*distance
	if absf(world.x)>Sim.L+0.05 or absf(world.z)>Sim.W+0.05: return
	var offset=Vector2(world.x,world.z)-Vector2(sim.balls[0].p)
	if offset.length()<0.01: return
	manual_direction=offset.normalized()
	update_aim_guide()
	get_viewport().set_input_as_handled()

func update_aim_guide():
	if not is_instance_valid(manual_guide) or not manual_panel.visible: return
	var origin=Vector2(sim.balls[0].p)
	var d=manual_direction.normalized()
	var length=0.9
	if absf(d.x)>0.0001: length=minf(length,((Sim.L if d.x>0 else -Sim.L)-origin.x)/d.x)
	if absf(d.y)>0.0001: length=minf(length,((Sim.W if d.y>0 else -Sim.W)-origin.y)/d.y)
	var end=origin+d*maxf(0.0,length)
	var mesh=ImmediateMesh.new()
	var material=StandardMaterial3D.new()
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color=Color("ffdb75")
	mesh.surface_begin(Mesh.PRIMITIVE_LINES,material)
	mesh.surface_add_vertex(Vector3(origin.x,Sim.R+0.008,origin.y))
	mesh.surface_add_vertex(Vector3(end.x,Sim.R+0.008,end.y))
	mesh.surface_end()
	manual_guide.mesh=mesh
	manual_guide.show()

func manual_strike()->bool:
	if not manual_enabled or watch_match or active!=0 or match_over or between_frames or shot_in_progress: return false
	var legal=sim.legal_for_phase(phase)
	if legal.is_empty(): return false
	if timed_frame and frame_seconds>=600 and scores[0]!=scores[1]:
		finish_frame()
		return false
	if check_concession(): return false
	var selection=manual_target.get_selected_id()
	free_nomination=-1
	nominated=phase
	if phase==0:
		if not legal.has(selection): return false
		nominated=int(sim.balls[selection].value)
	elif free_ball_available and selection>0 and selection<sim.balls.size() and sim.balls[selection].live and int(sim.balls[selection].value)!=phase:
		free_nomination=selection
		say("Free ball nominated: "+BALL_NAMES[int(sim.balls[selection].value)])
	var skills=instant_skills(0)
	capture_stroke()
	planned_pot=true
	planned_long=false
	if selection>0: planned_long=Vector2(sim.balls[0].p).distance_to(Vector2(sim.balls[selection].p))>1.4
	chasing_snookers=sim.snookers_required(scores[1]-scores[0],phase)>0
	free_ball_available=false
	cue_in_hand=false
	force_safety=false
	var aim=manual_direction.rotated(sim.rng.randfn(0.0,0.0007*(21.0-float(skills[4]))))
	var pace=float(manual_power.value)*clampf(1.0+sim.rng.randfn(0.0,0.002*(21.0-float(skills[2]))),0.9,1.1)
	var chosen:Vector2=manual_spin_picker.selected_spin
	var error=0.007*(21.0-float(skills[5]))
	var applied=(chosen+Vector2(sim.rng.randfn(0.0,error),sim.rng.randfn(0.0,error))).limit_length(1.0) if chosen.length_squared()>0.000001 else Vector2.ZERO
	say("%s plays a manual shot on %s." % [who(0),BALL_NAMES[nominated]])
	arena.show_stroke(sim.balls[0].p,aim,speed)
	sim.strike(aim,pace,applied.y,applied.x)
	manual_spin_picker.set_spin(Vector2.ZERO)
	shot_in_progress=true
	shot_count+=1
	if timed_frame: frame_seconds+=10.0 if frame_seconds<300 else 7.0
	update_score()
	return true

func update_spin_caption(value:Vector2):
	if not is_instance_valid(manual_spin_text): return
	var parts:Array[String]=[]
	if absf(value.y)>=0.05: parts.append(("Top" if value.y>0.0 else "Screw")+" %d%%" % roundi(absf(value.y)*100.0))
	if absf(value.x)>=0.05: parts.append(("R" if value.x>0.0 else "L")+" %d%%" % roundi(absf(value.x)*100.0))
	manual_spin_text.text="Centre" if parts.is_empty() else " · ".join(parts)
