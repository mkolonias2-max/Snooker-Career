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
	s.create_player("Test Rookie",[12,13,14,15,16,17,18,19,20,6,7])
	check(s.rankings().size()==128,"Full tour roster")
	check(int(s.rankings().back().id)==0,"Rookie starts at bottom")
	check(s.player(0).skills[10]==7,"Rolled skills preserved")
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
	check(s.advance() and s.can_enter(),"Next tournament available")
	check(s.advance() and not s.active_event(),"Skip tournament without player match")
	check(s.total_points(0)==1600,"Skipped event no player points")
	s.data.turn=53
	check(s.total_points(0)==0,"Points expire after 52 fortnights")
	if failures==0: print("Career checks passed")
	quit(0 if failures==0 else 1)
