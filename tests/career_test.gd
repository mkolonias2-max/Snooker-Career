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
	check(not s.active_event() and s.total_points(0)==1600,"Last 16 exit awards exactly 1600")
	check(s.data.history.size()==4 and s.data.wins==3 and s.data.losses==1,"Actual record retained")
	s.load_career()
	check(s.total_points(0)==1600 and s.data.history.size()==4,"Career reload")
	check(s.advance() and not s.can_enter(),"Rookie cannot enter Shanghai Masters")
	check(s.advance() and s.can_enter(),"Ineligible invitational is simulated without rookie")
	check(s.advance() and not s.active_event(),"Skip open event without player match")
	check(s.total_points(0)==1600,"Skipped event no player points")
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
	if failures==0: print("Career checks passed")
	quit(0 if failures==0 else 1)
