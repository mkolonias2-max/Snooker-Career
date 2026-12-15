extends SceneTree

var failures = 0

func check(condition: bool, message: String):
	if not condition:
		failures += 1
		printerr("FAIL: "+message)

func _initialize():
	call_deferred("run_checks")

func run_checks():
	var s = root.get_node("CareerState")
	s.rng.seed = 414
	s.create_player("Test Rookie",[60,65,70,75,80,85,90,95,100,30,35])
	check(s.rankings().size()==129,"Full tour roster")
	check(int(s.rankings().back().id)==0,"Rookie starts at bottom")
	check(s.player(0).skills[10]==35,"Rolled skills preserved")
	check(s.can_enter() and s.enter_event(),"Enter first tournament")
	check(s.data.event.draw.size()==128,"128-player draw")
	check(s.opponent_id()>0 and s.can_play(),"First opponent and first round")
	check(not s.advance(),"Cannot skip a live round by advancing")
	s.complete_match(true,4,2,63)
	check(int(s.data.event.round)==1 and int(s.data.turn)==1 and s.can_play(),"Second round remains in first fortnight")
	s.complete_match(true,4,3,80)
	check(int(s.data.event.round)==2 and not s.can_play(),"Last 32 scheduled for second fortnight")
	check(s.advance() and int(s.data.turn)==2 and s.can_play(),"Advance only to scheduled round")
	s.complete_match(true,4,0,90)
	check(s.can_play() and int(s.data.event.round)==3,"Last 16 remains in same fortnight")
	s.complete_match(false,2,4,55)
	check(not s.active_event() and s.total_points(0)==5280,"Last 16 exit awards exactly 5280")
	check(s.data.history.size()==4 and s.data.wins==3 and s.data.losses==1,"Actual record retained")
	s.load_career()
	check(s.total_points(0)==5280 and s.data.history.size()==4,"Career reload")
	check(s.advance() and not s.can_enter(),"Rookie cannot enter Shanghai Masters")
	check(s.advance() and s.can_enter(),"Ineligible invitational is simulated without rookie")
	check(s.advance() and not s.active_event(),"Skip open event without player match")
	check(s.total_points(0)==5280,"Skipped event no player points")
	var types = {"Ranking":0,"Invitational":0,"Seniors":0}
	for e in s.CALENDAR: types[e.kind]+=1
	check(types.Ranking==18 and types.Invitational==4 and types.Seniors==1,"Full official tour roster and Seniors")
	var before = s.total_points(0)
	s.award(0,7,s.CALENDAR[1])
	check(s.total_points(0)==before,"Invitational prize never counts toward world rank")
	check(not s.eligible_field(s.CALENDAR.back()).has(0),"Rookie ineligible for seniors")
	check(s.player(3).name=="Judd Trump","Real player roster")
	s.set_training(0,9)
	s.set_training(1,9)
	var initial=int(s.player(0).skills[9])
	for j in range(30): s.train_fortnight()
	check(int(s.player(0).skills[9])>initial and int(s.player(0).skills[9])<=100,"Training grows selected skill")
	check(int(s.player(0).skills[10])==35,"Unselected skill unchanged")
	s.save_career()
	s.select_slot(2)
	check(not s.exists(),"Second save independent")
	s.select_slot(1)
	check(s.exists() and s.player(0).name=="Test Rookie","First slot preserved")
	s.data.turn=53
	check(s.total_points(0)==0,"Points expire after 52 fortnights")
	verify_resumed_match(s)
	verify_longevity(s)
	verify_q_school(s)
	verify_origins(s)
	verify_management(s)
	verify_spectator(s)
	verify_instant_result(s)
	verify_fast_full_match(s)
	verify_creation_controls(s)
	await verify_fixed_dashboard(s)
	verify_amateur_life(s)
	verify_manual_play(s)
	verify_aim_prediction()
	verify_two_axis_spin()
	await verify_touch_menus(s)
	if failures==0: print("Career checks passed")
	quit(0 if failures==0 else 1)

func verify_resumed_match(s):
	s.select_slot(3)
	s.create_player("Resume regression",[100,95,90,85,80,75,70,65,60,55,50])
	check(s.enter_event(),"Open tournament for old checkpoint")
	if not s.can_play():
		check(false,"Playable match available")
		return
	var table=preload("res://table_sim.gd").new()
	table.rack()
	var saved_balls:Array=[]
	for i in range(table.balls.size()):
		var b=table.balls[i]
		saved_balls.append({"value":b.value,"x":b.p.x,"y":b.p.y,"live":i<7})
	s.data.match_snapshot={"balls":saved_balls,"scores":[68,33],"frames":[1,1],"active":1,"phase":2,"nominated":2,"current_break":0,"high_break":[68,33],"shot_count":55,"between_frames":false,"rng_state":str(table.rng.state),"messages":["Old checkpoint"]}
	s.save_career()
	var slot=int(s.slot)
	s.select_slot(slot)
	s.match_requested=true
	var match_scene=load("res://Main.tscn").instantiate()
	root.add_child(match_scene)
	check(is_equal_approx(float(match_scene.career_skills[0][0]),float(s.effective_skills(0)[0])) and is_equal_approx(float(match_scene.career_skills[0][10]),float(s.effective_skills(0)[10])),"Career attributes converted to 20-point engine scale")
	check(match_scene.frames==[1,1] and match_scene.scores==[68,33],"Old match preserves completed frames and score")
	check(match_scene.arena.camera.projection==Camera3D.PROJECTION_PERSPECTIVE,"Broadcast camera defaults to perspective")
	check(match_scene.arena.shadows.size()==22,"All balls have contact shadows")
	match_scene.update_camera()
	check(match_scene.arena.camera_mode==1,"Corner camera available")
	match_scene.update_camera()
	check(match_scene.arena.camera.projection==Camera3D.PROJECTION_ORTHOGONAL,"Overhead camera optional")
	check(match_scene.snooker_label.text.contains("2 SNOOKERS"),"New scoreboard active in old saved match")
	check(s.data.match_snapshot.get("engine_revision","")==match_scene.ENGINE_REVISION,"Resumed checkpoint uses new engine revision")
	# The actual resumed match must play a non-potting snooker attempt.
	match_scene.next_shot()
	check(match_scene.chasing_snookers,"Trailing striker enters snooker mode")
	for tick in range(12000):
		if not match_scene.sim.moving: break
		match_scene.sim.step()
	check(match_scene.sim.sunk.is_empty(),"Resumed chaser preserves remaining balls")
	match_scene.shot_in_progress=false
	match_scene.resolve_shot()
	# Four snookers required, now on yellow, no scoring visit in progress.
	match_scene.phase=2
	match_scene.active=1
	match_scene.current_break=0
	match_scene.scores=[73,33]
	match_scene.next_shot()
	check(match_scene.between_frames and match_scene.frames==[2,1],"Resumed match automatically concedes at four snookers")
	check(not match_scene.shot_in_progress,"Conceded frame does not play another shot")
	verify_referee(match_scene)
	root.remove_child(match_scene)
	match_scene.free()

func verify_referee(m):
	var Ref=preload("res://referee.gd")
	check(Ref.is_miss(true,false,false,0,true),"Wrong first contact is miss")
	check(not Ref.is_miss(true,true,false,0,true),"Snookers required exception")
	check(not Ref.is_miss(true,false,true,0,true),"Snookers required after stroke exception")
	check(Ref.is_miss(true,true,true,1,true),"Restored full-ball sequence overrides score exception")
	check(not Ref.is_miss(false,false,false,0,true),"Legal first contact not miss")
	m.match_over=false
	m.between_frames=false
	m.frames=[0,0]
	m.target_frames=5
	m.scores=[0,0]
	m.active=0
	m.phase=2
	m.current_break=0
	m.miss_sequence=2
	m.miss_warning=true
	m.sim.rack()
	for i in range(1,m.sim.balls.size()): m.sim.balls[i].live=i==1 or i==6
	m.sim.balls[0].p=Vector2(-0.5,0.0)
	m.sim.balls[1].p=Vector2(0.5,0.0)
	m.capture_stroke()
	m.sim.first_hit=-1
	m.sim.sunk.clear()
	m.resolve_shot()
	check(m.frames==[0,1] and m.between_frames,"Third warned miss forfeits frame")
	check(m.scores==[0,4],"Foul points retained")
	m.between_frames=false
	m.frames=[0,0]
	m.scores=[0,0]
	m.active=0
	m.phase=2
	m.current_break=0
	m.miss_sequence=0
	m.miss_warning=false
	m.free_nomination=6
	m.sim.rack()
	for i in range(7,m.sim.balls.size()): m.sim.balls[i].live=false
	m.capture_stroke()
	m.sim.first_hit=6
	m.sim.balls[6].live=false
	m.sim.sunk.assign([6])
	m.resolve_shot()
	check(m.scores==[2,0] and m.phase==2 and m.sim.balls[6].live,"Free ball scores ball-on value and is respotted; actual yellow remains on")

func verify_longevity(s):
	s.select_slot(2)
	s.create_player("Longevity test",[90,90,90,90,90,90,90,90,90,90,90])
	check(s.age_of(0)==17,"Age at debut")
	s.note_competition(0,1)
	s.data.turn=1+26*65
	s.note_competition(0,int(s.data.turn))
	check(s.age_of(0)==82,"No fixed maximum career age")
	check(s.career_span(0)==65.0,"65-year competition span recorded")
	check(s.eligible_field(s.CALENDAR[0]).has(0),"Elderly player eligible for open tournament")
	check(s.set_retired(0,true),"Voluntary retirement")
	check(not s.can_enter() and not s.eligible_field(s.CALENDAR[0]).has(0),"Retired player excluded")
	check(s.set_retired(0,false) and s.can_enter_q_school() and not s.can_enter(),"Comeback requires Q School")
	check(s.enter_q_school(),"Veteran enters Q School")
	for i in range(4): s.complete_match(true,4,0,70)
	check(s.is_pro(0) and s.can_enter(),"Veteran qualifies for professional tour")
	check(int(s.player(0).comebacks)==1,"Comeback recorded")
	s.player(0).ageing={"peak_shift":0,"resilience":1.0}
	s.rng.seed=1234
	s.annual_development()
	check(s.age_of(0)==82 and not s.is_retired(0),"Annual update never forces human retirement")
	check(int(s.player(0).skills[0])<90,"Physical skill declines")
	check(s.player(0).skills[8]>=s.player(0).skills[0],"Tactical skill ages more slowly")
	var n:int=s.data.players.size()
	s.add_prospect()
	check(s.data.players.size()==n+1 and s.age_of(n)>=16 and s.age_of(n)<=21,"New prospect receives permanent identity and correct age")
	s.save_career()
	s.load_career()
	check(s.career_span(0)==65.0 and int(s.player(0).comebacks)==1,"Longevity survives save reload")
	check(s.age_of(n)<=21,"Prospect age survives reload")

func verify_q_school(s):
	s.select_slot(2)
	s.create_player("Late bloomer",[90,90,90,90,90,90,90,90,90,90,90],true,65)
	check(s.age_of(0)==65 and not s.is_pro(0),"Selectable starting age and amateur status")
	check(not s.can_enter() and s.can_enter_q_school(),"New amateur must qualify")
	check(s.rankings().size()==128,"Amateur excluded from world rankings")
	check(s.enter_q_school() and s.best_of()==7,"First Q School event")
	check(s.data.event.draw.size()==16 and s.can_play(),"Full 16-player draw")
	s.complete_match(false,2,4,40)
	check(not s.active_event() and s.q_attempts_used()==1 and s.can_enter_q_school(),"Second attempt available")
	check(s.enter_q_school(),"Enter second Q School event")
	s.complete_match(true,4,1,71)
	s.save_career()
	s.load_career()
	check(s.active_event() and int(s.data.event.round)==4 and s.q_attempts_used()==2,"Q School bracket survives reload")
	for i in range(3): s.complete_match(true,4,0,80)
	check(s.is_pro(0) and s.can_enter() and not s.can_enter_q_school(),"Four victories qualify for tour")
	check(s.total_points(0)==0 and int(s.data.earnings)==0 and int(s.data.wins)==0,"Qualification gives no professional stats, points or prize money")
	check(s.data.q_school.history.size()==5,"Q School history recorded separately")
	s.create_player("Retry next season",[60,60,60,60,60,60,60,60,60,60,60],true,16)
	for i in range(2):
		check(s.enter_q_school(),"Enter qualifying attempt")
		s.complete_match(false,0,4,12)
	check(not s.can_enter_q_school() and not s.is_pro(0),"Two failed attempts exhaust season")
	s.data.turn=27
	check(s.can_enter_q_school() and s.q_attempts_used()==0,"Next season opens new qualification attempts")

func verify_origins(s):
	var O=preload("res://origins.gd")
	var a=O.new_story("Story test",17,2026)
	var b=O.new_story("Story test",17,2026)
	check(a==b,"Origins seeded generation is reproducible")
	check(a.ages.size()==36 and int(a.ages[0])==5,"Childhood through age sixteen")
	var start_skills=a.skills.duplicate()
	for i in range(5): check(O.choose(a,0),"Valid life decision")
	check(not a.mini.is_empty() and a.mini.kind=="timing","Timing mini-game appears")
	check(not O.choose(a,0),"Pending challenge cannot be bypassed by choosing twice")
	check(O.finish_mini(a,100),"Mini-game applies once")
	check(not O.finish_mini(a,100),"Cannot farm a completed mini-game")
	check(a.skills!=start_skills,"Decisions change attributes")
	for i in range(5): O.choose(a,1)
	check(a.mini.kind=="memory","Memory challenge appears")
	var seq=a.mini.sequence.duplicate()
	for v in seq: check(O.memory_press(a,int(v)),"Memory input accepted")
	check(a.mini.is_empty(),"Memory challenge completes")
	var guard=0
	while not O.ready_to_finish(a) and guard<100:
		if not a.mini.is_empty(): O.finish_mini(a,80)
		else: O.choose(a,guard%3)
		guard+=1
	check(O.ready_to_finish(a),"Origins reaches adulthood")
	for value in a.skills: check(int(value)>=1 and int(value)<=100,"Skill bounds preserved")
	var adult=O.new_story("Late entry",65,42)
	check(int(adult.entry_age)==65 and int(adult.ages.back())==64,"Older entry includes adult life")
	# Test actual draft persistence and handoff without overwriting an existing save.
	s.select_slot(3)
	s.data={}
	for path in [s.slot_path(3),s.slot_path(3)+".bak",s.origin_path(3),s.origin_path(3)+".bak"]:
		if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	s.origin_draft={}
	check(s.begin_origin("Origins rookie",17),"Start persistent Origins draft")
	for i in range(5): s.origin_choose(i%3)
	s.origin_mini(90)
	s.select_slot(3)
	check(int(s.origin_draft.step)==5 and s.origin_draft.history.size()==6,"Origins resumes from saved event and mini-game")
	guard=0
	while not O.ready_to_finish(s.origin_draft) and guard<100:
		if not s.origin_draft.mini.is_empty(): s.origin_mini(75)
		else: s.origin_choose(guard%3)
		guard+=1
	var expected=s.origin_draft.skills.duplicate()
	check(s.finish_origin(),"Origins becomes a career")
	check(s.player(0).skills==expected and s.age_of(0)==17 and not s.is_pro(0),"Origins attributes and amateur status transferred")
	check(s.can_enter_q_school() and s.data.has("origins"),"Q School and permanent life story available")
	check(s.origin_slot(3).is_empty(),"Completed draft removed")
	check(not s.origin_mini(100) and not s.origin_memory(1),"Origins mini-games unavailable after career begins")
	s.load_career()
	check(s.data.has("origins") and s.can_enter_q_school(),"Life story persists in career save")

func verify_management(s):
	s.create_player("Systems",[70,70,70,70,70,70,70,70,70,70,70])
	check(not s.player(0).has("potential") and s.player(0).aptitude.size()==11,"Aptitude replaces individual ceilings")
	check(s.mastery_rate(70)>s.mastery_rate(90) and s.mastery_rate(90)>s.mastery_rate(99),"Mastery curve still slows at higher ratings")
	check(s.mastery_rate(99)>=0.20 and s.mastery_rate(90)>=0.30,"High-level training no longer stalls")
	var expected_weeks=0.0
	for level in range(90,100): expected_weeks+=1.0/s.mastery_rate(level)
	check(expected_weeks<40.0,"Baseline 90 to 100 takes fewer than 40 focused weeks on average")
	check(s.mastery_rate(100)==0.0,"Mastery stops at 100")
	var chance=s.training_chance(0,0)
	s.player(0).skills[0]=95
	check(s.training_chance(0,0)>0.0 and s.training_chance(0,0)<chance,"Elite development remains possible but slower")
	s.player(0).skills[0]=100
	check(s.training_chance(0,0)==0.0,"Shared 100 point scale preserved")
	s.player(0).skills[0]=70
	var normal=s.effective_skills(0)
	s.set_plan(1)
	var attack=s.effective_skills(0)
	check(float(attack[0])>float(normal[0]) and float(attack[7])<float(normal[7]),"Tactical tradeoffs reach engine")
	s.set_management("coach",1)
	check(int(s.data.finance.coach)==1,"Coach selected")
	var balance=int(s.data.finance.cash)
	check(s.enter_event(),"Enter event for finance checks")
	check(int(s.data.finance.cash)<balance,"Travel expense deducted")
	var opponent=s.opponent_id()
	s.complete_match(true,3,1,105,{"0":{"centuries":1,"highest":105,"attempts":12,"pots":10}})
	check(int(s.player(0).stats.centuries)==1 and int(s.player(0).stats.pots)==10,"Match metrics persisted")
	check(int(s.player(0).rivals[str(opponent)].wins)==1,"Head to head tracked")
	check(s.effective_skills(0)==attack,"Match outcome and travel do not change effective attributes")
	for key in ["form","confidence","fatigue"]: check(not s.player(0).has(key),"No temporary modifier created: "+key)
	check(not s.data.match_archive.is_empty(),"Full tour records")
	var support=s.training_support(0)
	var rating=s.competitive_rating(0)
	# Even stale values from an older save cannot influence gameplay.
	s.player(0)["form"]=-20
	s.player(0)["confidence"]=-25
	s.player(0)["fatigue"]=100
	check(s.effective_skills(0)==attack and is_equal_approx(s.training_support(0),support) and is_equal_approx(s.competitive_rating(0),rating),"Legacy modifiers ignored by match, training and AI simulation")
	s.settle_fortnight()
	s.save_career()
	s.load_career()
	for key in ["form","confidence","fatigue"]: check(not s.player(0).has(key),"Obsolete modifier removed on load: "+key)
	check(int(s.player(0).stats.centuries)==1 and int(s.player(0).plan)==1,"Management and statistics survive save reload")

func verify_spectator(s):
	s.create_player("Spectator",[75,75,75,75,75,75,75,75,75,75,75])
	check(s.enter_event(),"Enter tournament for bracket test")
	s.complete_match(false,0,3,44)
	check(not s.active_event() and not s.data.spectator_event.is_empty(),"Eliminated player may watch remaining tournament")
	var bracket=s.tournament_view()
	var a=int(bracket.draw[0])
	var b=int(bracket.draw[1])
	check(s.request_watch(a,b),"NPC bracket match available")
	s.save_watch_result(3,0,{str(a):{"centuries":1,"highest":101}})
	check(not s.can_watch_pair(a,b),"Watched result stored once")
	var before=int(s.player(a).stats.wins)
	check(s.advance_spectator_round(),"Advance spectator bracket")
	check(int(s.player(a).stats.wins)==before+1 and int(s.player(a).stats.centuries)==1,"Observed result feeds tournament and records")
	while not s.data.spectator_event.is_empty(): s.advance_spectator_round()
	check(not s.data.champions.is_empty(),"Tournament champion resolved")

func verify_instant_result(s):
	var I=preload("res://instant_result.gd")
	var equal=[15,15,15,15,15,15,15,15,15,15,15]
	check(is_equal_approx(I.frame_probability(equal,equal),0.5),"Equal skill frame probability")
	var lead=I.match_probability([13,8],17,0.5,false,0.5)
	check(lead>0.92 and lead<0.94,"13–8 leader favored in best of 33")
	check(is_equal_approx(lead+I.match_probability([8,13],17,0.5,false,0.5),1.0),"Match probability symmetric")
	check(I.live_probability(0.5,[60,20],27,2,1,0,false,false,20)==1.0,"Current score and snookers matter")
	check(I.live_probability(0.5,[20,60],27,2,0,0,false,false,20)<0.02,"Trailing side has limited comeback chance")
	check(I.live_probability(0.5,[50,42],7,7,1,0,false,false,20)==1.0,"Decided final black frame")
	var rng=RandomNumberGenerator.new()
	rng.seed=1234
	var wins=0
	for i in range(2000):
		var result=I.simulate([13,8],17,0.5,false,0.5,rng)
		check(int(result[0])>=13 and int(result[1])>=8 and maxi(int(result[0]),int(result[1]))==17 and int(result[0])!=int(result[1]),"Existing frames preserved and valid finish")
		if result[0]==17: wins+=1
	check(wins>1750 and wins<1950,"Seeded simulation respects lead, without eliminating comebacks")
	check(I.simulate([16,8],17,0.5,true,1.0,rng)==[17,8],"Live frame clinches match")
	s.create_player("Instant test",[80,80,80,80,80,80,80,80,80,80,80])
	var event=s.event_at(23)
	s.data.turn=s.round_turn(event,6)
	s.data.event={"info":event,"draw":[0,1],"round":6,"results":[]}
	check(s.can_play(),"World final test starts in its scheduled fortnight")
	s.match_requested=true
	var scene=load("res://Main.tscn").instantiate()
	root.add_child(scene)
	check(scene.career_match and scene.target_frames==18,"World final opens as career best of 35")
	check(scene.format_label.text=="BEST OF 35   •   FIRST TO 18","Dedicated match format scoreboard")
	scene.frames=[17,17]
	prepare_instant_black(scene)
	scene.high_break=[104,72]
	scene.metrics_for(0)["centuries"]=1
	scene.metrics_for(0)["highest"]=104
	check(scene.instant_result(),"In-match instant result callable")
	check(scene.fast_mode==2 and not scene.match_over,"Instant match queues real strokes")
	drain_instant_sim(scene)
	check(int(scene.metrics_for(0).get("shots",0))+int(scene.metrics_for(1).get("shots",0))>0,"Instant result resolves actual shots")
	check(int(scene.metrics_for(0).get("frames_measured",0))==1,"Actual deciding frame measured")
	check(scene.match_over and int(scene.frames[0])>=13 and int(scene.frames[1])>=8 and maxi(int(scene.frames[0]),int(scene.frames[1]))==18,"World final finishes from actual frame count")
	check(s.data.history.size()==1 and int(s.data.wins)+int(s.data.losses)==1,"Career match committed once")
	check(int(s.player(0).stats.centuries)>=1 and int(s.player(0).stats.highest)>=104,"Played break statistics retained")
	check(s.data.match_snapshot.is_empty() and not s.active_event(),"Completed instant result clears checkpoint")
	check(not scene.instant_result() and s.data.history.size()==1,"Cannot reroll completed match")
	var lifetime:Dictionary=s.shot_stats_for(0,3,event)
	check(int(lifetime.get("frames_measured",0))==1 and int(lifetime.get("wins",0))+int(lifetime.get("losses",0))==1,"Lifetime totals persist once")
	check(not scene.stats_panel.visible,"Statistics initially hidden")
	scene.toggle_statistics(0,3)
	check(scene.stats_panel.visible and scene.stats_heading.text.contains("Lifetime"),"Lifetime statistics opens")
	scene.toggle_statistics(0,3)
	check(not scene.stats_panel.visible,"Same button hides statistics")
	root.remove_child(scene)
	scene.free()

# Seeded final-black position: preserve the live score and finish through individual shot outcomes.
func prepare_instant_black(m):
	m.begin_frame()
	for i in range(1,m.sim.balls.size()): m.sim.balls[i].live=i==6
	m.sim.balls[0].p=Vector2(-0.15,0.05)
	m.sim.balls[6].p=Vector2(0,0.48)
	m.phase=7
	m.active=0
	m.scores=[51,48]
	m.shot_count=1
	m.sim.rng.seed=10

func drain_instant_sim(m):
	var deadline:int=Time.get_ticks_msec()+15000
	while m.fast_mode!=0 and Time.get_ticks_msec()<deadline:
		m.process_fast_sim()
	check(m.fast_mode==0,"Instant shot simulation finishes within bounded test time")

func verify_fast_full_match(s):
	s.match_requested=false
	s.watch_request={}
	var scene=load("res://Main.tscn").instantiate()
	root.add_child(scene)
	scene.target_frames=18
	scene.sim.rng.seed=1234
	var started:int=Time.get_ticks_msec()
	check(scene.instant_result(),"Full best-of-35 instant match starts")
	drain_instant_sim(scene)
	var elapsed:int=Time.get_ticks_msec()-started
	print("Fast shot model best-of-35: %d ms" % elapsed)
	check(elapsed<5000,"Full long match finishes within five seconds on build runner")
	check(scene.match_over and maxi(int(scene.frames[0]),int(scene.frames[1]))==18,"Full match reaches correct winning target")
	var shots:int=0
	for side in range(2):
		var d:Dictionary=scene.metrics_for(side)
		shots+=int(d.get("shots",0))
		check(int(d.get("model_shots",0))==int(d.get("shots",0)),"All instant shots individually counted")
		check(int(d.get("pots",0))<=int(d.get("attempts",0)),"Pot accuracy denominator valid")
		check(int(d.get("safeties",0))<=int(d.get("safety_attempts",0)),"Safety denominator valid")
		check(int(d.get("escapes",0))<=int(d.get("escape_attempts",0)),"Escape denominator valid")
		check(int(d.get("frames_measured",0))==int(scene.frames[0])+int(scene.frames[1]),"Every simulated frame records shot data")
	check(shots>100,"Full match generates substantial shot data")
	root.remove_child(scene)
	scene.free()

func verify_creation_controls(s):
	var ui=load("res://Career.tscn").instantiate()
	root.add_child(ui)
	ui.rolled.resize(11)
	ui.rolled.fill(-1)
	ui.show_creation()
	ui.rng.seed=417
	for i in range(11): ui.roll_skill(i)
	check(ui.rerolls_left==3 and not ui.rolled.has(-1),"Initial rolls do not consume rerolls")
	ui.roll_skill(0)
	ui.roll_skill(0)
	ui.roll_skill(7)
	check(ui.rerolls_left==0,"Exactly three shared rerolls")
	var previous=ui.rolled.duplicate()
	ui.roll_skill(1)
	check(ui.rolled==previous and ui.roll_buttons[1].disabled,"No fourth reroll")
	var old_data=s.data
	s.data={}
	var O=preload("res://origins.gd")
	s.origin_draft=O.new_story("Ready test",17,542)
	for kind in ["timing","reaction","memory"]:
		s.origin_draft.mini={"kind":kind,"target":0.55,"wait":2.5,"sequence":[1,2,3,4],"guesses":[]}
		ui.show_origins()
		check(ui.mini_mode=="" and ui.mini_started==0 and is_instance_valid(ui.mini_ready_button),"Challenge waits for ready: "+kind)
		ui._process(10.0)
		check(ui.mini_mode=="" and ui.mini_started==0,"No timer before ready: "+kind)
		ui.mini_ready_button.pressed.emit()
		check(ui.mini_mode==kind and ui.mini_started>0,"Ready starts challenge: "+kind)
		if kind=="memory": check(ui.mini_hint.text=="1   2   3   4","Memory pattern first appears after ready")
	s.origin_draft={}
	s.data=old_data
	root.remove_child(ui)
	ui.free()

func verify_fixed_dashboard(s):
	s.create_player("Dashboard Long Player Name",[50,50,50,50,50,50,50,50,50,50,50])
	var ui=load("res://Career.tscn").instantiate()
	root.add_child(ui)
	# Explicit portrait content rectangle, independent of the headless window size.
	ui.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	ui.position=Vector2.ZERO
	ui.size=Vector2(720,1280)
	ui.show_dashboard()
	await verify_dashboard_bounds(ui,"Initial dashboard")
	check(is_instance_valid(ui.dashboard_canvas),"Dashboard uses fixed canvas")
	check(s.latest_training_report().is_empty(),"No training report before first fortnight")
	s.set_training(0,0)
	s.set_training(1,-1)
	check(s.advance(),"Advance for dashboard training report")
	var report=s.latest_training_report()
	check(int(report.turn)==1 and report.weeks.size()==2,"Both weekly outcomes automatically recorded")
	check(int(report.weeks[0].skill)==0 and str(report.weeks[1].text)=="No training selected","Report includes actual focused and skipped week")
	s.save_career()
	s.load_career()
	check(s.latest_training_report().weeks.size()==2,"Training summary survives reload")
	ui.show_dashboard()
	check(ui.dashboard_canvas.get_node_or_null("TrainingSummary")!=null,"Training summary visible on main page")
	s.data.turn=23
	var event=s.event_at(23)
	s.data.turn=s.round_turn(event,6)
	s.data.event={"info":event,"draw":[0,1],"round":6,"results":[]}
	s.data.history.append({"event":"Masters","round":"Final","opponent":"Long opponent name","us":4,"them":3,"turn":16,"break":90})
	ui.show_dashboard()
	check(is_instance_valid(ui.dashboard_canvas),"Active match dashboard uses fixed canvas")
	await verify_dashboard_bounds(ui,"Active match dashboard")
	s.data.event={}
	s.data.turn=1
	s.player(0).tour_member=false
	ui.show_dashboard()
	await verify_dashboard_bounds(ui,"Q School dashboard")
	s.player(0).tour_member=true
	ui.show_dashboard()
	await verify_dashboard_bounds(ui,"Tournament entry dashboard")
	s.player(0).retired=true
	ui.show_dashboard()
	await verify_dashboard_bounds(ui,"Retirement dashboard")
	root.remove_child(ui)
	ui.free()

func verify_dashboard_bounds(ui:Control,description:String):
	await process_frame
	await process_frame
	await process_frame
	var canvas:Control=ui.dashboard_canvas
	var bounds=ui.get_global_rect().grow(1.0)
	check(is_instance_valid(canvas),description+" fixed dashboard canvas")
	check(bounds.encloses(canvas.get_global_rect()),description+" canvas fits portrait: "+str(canvas.get_global_rect()))
	check_dashboard_controls(canvas,bounds,description)
	for card in ["NextAction","CareerStats","TrainingSummary","UpcomingMonth"]:
		check(canvas.has_node(card),description+" includes "+card)

func check_dashboard_controls(node:Node,bounds:Rect2,description:String):
	for child in node.get_children():
		if child is Control:
			check(not child is ScrollContainer,description+" contains no scrolling")
			check(bounds.encloses(child.get_global_rect()),description+" control inside viewport: "+str(child.get_global_rect()))
			if child is Button: check(child.size.y>=70.0,description+" has large touch target")
		check_dashboard_controls(child,bounds,description)

func verify_amateur_life(s):
	var O=preload("res://origins.gd")
	var ratings=[65,65,65,65,65,65,65,65,65,65,65]
	s.create_player("Dice test",ratings,true,22)
	check(not s.amateur_open() and s.amateur_event().is_empty(),"Dice start excludes amateur circuit")
	var origin=O.new_story("Origins amateur",22,1234)
	s.create_player("Origins amateur",ratings,true,22,origin)
	check(s.amateur_open() and not s.amateur_event().is_empty(),"Origins entry offers optional club event")
	check(s.enter_amateur() and s.best_of()==3,"Short amateur match available")
	s.complete_match(true,2,0,45)
	s.complete_match(true,2,1,55)
	s.complete_match(true,2,0,60)
	check(not s.active_event() and s.data.amateur_circuit.titles.size()==1,"Amateur title awarded separately")
	check(s.data.wins==0 and s.data.history.is_empty() and s.total_points(0)==0,"No professional wins or points from amateur")
	check(s.enter_q_school() and not s.amateur_open(),"Amateur circuit permanently closes on Q School entry")
	s.data.event={}
	s.data.life.meeting={"name":"Alex","age":22,"turn":1}
	check(s.decide_meeting(true),"Voluntary relationship")
	s.data.turn=27
	check(s.marry_partner() and s.welcome_child("Charlie"),"Marriage and child recorded")
	check(not s.welcome_child("Second child"),"Child arrival cooldown")
	var balance=int(s.data.finance.cash)
	check(s.buy_luxury("watch") and int(s.data.finance.cash)==balance-4500,"Luxury purchase debited")
	check(not s.buy_luxury("watch"),"Duplicate purchase blocked")
	s.save_career()
	s.load_career()
	check(s.data.life.children.size()==1 and s.data.life.possessions.has("watch"),"Family and purchases persist")
	check(s.end_relationship() and s.data.life.children.size()==1,"Children retained after separation")

func verify_manual_play(s):
	s.create_player("Manual player",[75,75,75,75,75,75,75,75,75,75,75])
	check(s.enter_event(),"Enter event for direct play")
	s.match_requested=true
	var scene=load("res://Main.tscn").instantiate()
	root.add_child(scene)
	scene.toggle_manual()
	check(scene.manual_enabled and scene.manual_panel.visible and scene.active==0,"Manual play enabled for human visit")
	check(scene.camera_index==4 and scene.arena.camera_mode==4 and scene.camera.projection==Camera3D.PROJECTION_PERSPECTIVE,"Manual defaults to first-person perspective")
	var white:Vector2=scene.sim.balls[0].p
	var eye=scene.camera.position
	check((Vector2(eye.x,eye.z)-white).dot(scene.manual_direction)< -0.5 and eye.y<0.4,"First-person eye is behind white at cue level")
	scene.manual_direction=Vector2.RIGHT
	scene.update_aim_guide()
	check(scene.arena.aiming_cue and scene.manual_guide.visible and not scene.manual_aim_preview.is_empty(),"Cue and projected path visible while aiming")
	check(scene.manual_strike_panel.visible and scene.manual_strike_button.get_parent()==scene.manual_strike_panel and not scene.manual_aim_row.is_ancestor_of(scene.manual_strike_button),"Strike isolated from fine aiming controls")
	scene.update_camera()
	check(scene.camera_index==2 and scene.camera.projection==Camera3D.PROJECTION_ORTHOGONAL,"Overhead still available from manual view")
	scene.camera_index=4
	scene.update_aim_guide()
	var shot_eye=scene.camera.position
	scene.manual_spin_picker.set_spin(Vector2(0.5,-0.5))
	check(scene.manual_strike() and scene.shot_in_progress and scene.sim.moving and scene.shot_count==1,"Human strike uses real table physics")
	check(scene.sim.side_spin>0.2 and scene.sim.spin< -0.2,"Manual diagonal strike sends both spin components to physics")
	check(scene.camera.position.is_equal_approx(shot_eye) and not scene.manual_guide.visible,"Eye remains stationary during stroke; aiming guide hidden")
	check(not scene.manual_strike_panel.visible,"Strike hidden while balls move")
	check(scene.manual_spin_picker.selected_spin==Vector2.ZERO,"Cue ball selector resets after shot")
	check(not scene.manual_strike(),"Cannot shoot twice during motion")
	root.remove_child(scene)
	scene.free()

func verify_two_axis_spin():
	var Picker=preload("res://spin_picker.gd")
	var picker=Picker.new()
	root.add_child(picker)
	picker.size=Vector2(144,144)
	var c=picker.size*0.5
	picker.select_point(c)
	check(picker.selected_spin.is_zero_approx(),"Centre tap selects no spin")
	picker.select_point(c+Vector2(24,-24))
	check(picker.selected_spin.x>0.0 and picker.selected_spin.y>0.0,"Upper right combines follow and right English")
	picker.select_point(c+Vector2(-200,200))
	check(picker.selected_spin.x<0.0 and picker.selected_spin.y<0.0 and is_equal_approx(picker.selected_spin.length(),1.0),"Diagonal contact constrained to reachable radius")
	root.remove_child(picker)
	picker.free()
	var Sim=preload("res://table_sim.gd")
	var velocities:Array=[]
	for english in [-1.0,0.0,1.0]:
		var table=Sim.new()
		table.add_ball(0,Vector2(Sim.L-Sim.R-0.002,0.45))
		table.strike(Vector2.RIGHT,1.5,0.0,english)
		table.step()
		velocities.append(table.balls[0].v)
		check(float(table.balls[0].v.x)<0.0,"Cushion reflects cue ball")
	check(float(velocities[0].y)< -0.1 and is_zero_approx(float(velocities[1].y)) and float(velocities[2].y)>0.1,"Opposite side spin changes rebound in opposite directions; centre unchanged")
	var follow=Sim.new()
	var screw=Sim.new()
	for table in [follow,screw]:
		table.add_ball(0,Vector2(-0.06,0.0))
		table.add_ball(1,Vector2(0.0,0.0))
	follow.strike(Vector2.RIGHT,2.0,0.9,0.0)
	screw.strike(Vector2.RIGHT,2.0,-0.9,0.0)
	for i in range(5):
		follow.step()
		screw.step()
	check(float(follow.balls[0].v.x)>0.0 and float(screw.balls[0].v.x)<0.0,"Follow and screw continue working independently")

func verify_touch_menus(s):
	s.create_player("Touch menu test",[60,60,60,60,60,60,60,60,60,60,60])
	var ui=load("res://Career.tscn").instantiate()
	root.add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	ui.position=Vector2.ZERO
	ui.size=Vector2(720,1280)
	ui.show_management()
	await process_frame
	await process_frame
	check(ui.menu_scroll is ScrollContainer and ui.menu_scroll.scroll_deadzone==14,"Office enables touch scrolling with gesture deadzone")
	check(ui.body.mouse_filter==Control.MOUSE_FILTER_PASS,"Scroll body passes gestures")
	check(not contains_label(ui.body,"RECENT TRANSACTIONS"),"Office omits recent transactions")
	var button_found=false
	for card in ui.body.get_children():
		for node in card.get_children():
			for item in node.get_children():
				if item is Button:
					button_found=true
					check(item.mouse_filter==Control.MOUSE_FILTER_PASS,"Nested menu button passes drag gestures")
	check(button_found,"Office contains interactive controls")
	var scroll=ui.menu_scroll
	check(scroll.get_v_scroll_bar().max_value>scroll.get_v_scroll_bar().page,"Office content is scrollable")
	ui.show_dashboard()
	check(ui.menu_scroll==null and is_instance_valid(ui.dashboard_canvas),"Dashboard stays fixed")
	root.remove_child(ui)
	ui.free()

func contains_label(node:Node,value:String)->bool:
	if node is Label and node.text==value: return true
	for child in node.get_children():
		if contains_label(child,value): return true
	return false

func verify_aim_prediction():
	var Sim=preload("res://table_sim.gd")
	var table=Sim.new()
	table.add_ball(0,Vector2(-1.0,0.0))
	table.add_ball(1,Vector2(0.0,0.03))
	table.add_ball(1,Vector2(0.5,0.6))
	var original=table.balls.duplicate(true)
	var rng_state=table.rng.state
	var preview=table.preview_shot(Vector2.RIGHT,3.0)
	check(int(preview.object_id)==1,"Aim guide selects first actual object contact")
	check(Vector2(preview.object_direction).y>0.4 and Vector2(preview.object_direction).x>0.0,"Cut produces a distinct object-ball direction")
	check(Vector2(preview.object_end).distance_to(Vector2(preview.object_start))>0.1,"Object guide extends beyond ball")
	check(table.balls==original and table.rng.state==rng_state,"Aiming prediction leaves physics and RNG untouched")
	check(Vector2(preview.white_direction).y< -0.3 and Vector2(preview.white_end).distance_to(Vector2(preview.cue_end))>0.1,"Cut predicts cue-ball deflection after contact")
	var slow=table.preview_shot(Vector2.RIGHT,0.25)
	check(int(slow.object_id)==-1 and Vector2(slow.cue_end).x< -0.9,"Low power can stop before contact")
	var miss=table.preview_shot(Vector2.UP,3.0)
	check(int(miss.object_id)==-1,"Cushion-only shot has no object path")
	var straight=Sim.new()
	straight.add_ball(0,Vector2(-0.6,0.0))
	straight.add_ball(1,Vector2.ZERO)
	straight.add_ball(1,Vector2(0.5,0.0))
	var blocked=straight.preview_shot(Vector2.RIGHT,4.0)
	check(int(blocked.object_id)==1 and absf(Vector2(blocked.object_end).x-(0.5-2.0*Sim.R))<0.002,"Object guide stops at next obstructing ball")
	var follow=straight.preview_shot(Vector2.RIGHT,3.0,1.0)
	var screw=straight.preview_shot(Vector2.RIGHT,3.0,-1.0)
	check(Vector2(follow.white_end).x>Vector2(follow.cue_end).x and Vector2(screw.white_end).x<Vector2(screw.cue_end).x,"Post-contact guide reacts to follow and screw")
