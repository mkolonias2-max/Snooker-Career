extends Node

const SKILL_NAMES = ["Long Potting","Break-Building Efficiency","Cue Ball Control","Positional Recovery","Cue Action","Cue Ball Effects Strength","Rest Play / Bridging","Defense & Escape","Shot Selection","Tempo Control","Endgame (Colours)"]
const SAVE_PATH = "user://career_v1.json"
const Roster = preload("res://real_roster.gd")
const Origins = preload("res://origins.gd")
const ROUND_NAMES = ["Last 128","Last 64","Last 32","Last 16","Quarter-final","Semi-final","Final"]
const POINTS = [360,600,1000,1600,2500,4000,6000,10000]
# Official 2026/27 event roster; compressed game dates, estimated prize tables.
const CALENDAR = [
	{"name":"Championship League (Ranking)","start":1,"duration":2,"kind":"Ranking","field":128,"entry":"open","prize":33000,"formats":[5,5,5,5,5,5,5],"major":false},
	{"name":"Shanghai Masters","start":3,"duration":1,"kind":"Invitational","field":24,"entry":"world","prize":210000,"formats":[11,11,11,11,11,19,21],"major":false},
	{"name":"China Open","start":4,"duration":1,"kind":"Ranking","field":128,"entry":"open","prize":250000,"formats":[9,9,9,9,9,19,19],"major":false},
	{"name":"Wuhan Open","start":5,"duration":1,"kind":"Ranking","field":128,"entry":"open","prize":140000,"formats":[9,9,9,9,9,11,19],"major":false},
	{"name":"British Open","start":6,"duration":1,"kind":"Ranking","field":128,"entry":"open","prize":100000,"formats":[7,7,7,7,9,11,19],"major":false},
	{"name":"English Open","start":7,"duration":1,"kind":"Ranking","field":128,"entry":"open","prize":100000,"formats":[7,7,7,7,9,11,17],"major":false},
	{"name":"Shenzhen Open","start":8,"duration":1,"kind":"Ranking","field":128,"entry":"open","prize":177000,"formats":[9,9,9,9,9,11,19],"major":false},
	{"name":"Northern Ireland Open","start":9,"duration":1,"kind":"Ranking","field":128,"entry":"open","prize":100000,"formats":[7,7,7,7,9,11,17],"major":false},
	{"name":"International Championship","start":10,"duration":1,"kind":"Ranking","field":128,"entry":"open","prize":175000,"formats":[11,11,11,11,11,17,19],"major":false},
	{"name":"Champion of Champions","start":11,"duration":1,"kind":"Invitational","field":16,"entry":"champions","prize":150000,"formats":[7,7,7,7,11,11,19],"major":false},
	{"name":"UK Championship","start":12,"duration":1,"kind":"Ranking","field":128,"entry":"open","prize":312500,"formats":[11,11,11,11,11,11,19],"major":true},
	{"name":"Shoot Out","start":13,"duration":1,"kind":"Ranking","field":128,"entry":"open","prize":50000,"formats":[1,1,1,1,1,1,1],"major":false},
	{"name":"Scottish Open","start":14,"duration":1,"kind":"Ranking","field":128,"entry":"open","prize":100000,"formats":[7,7,7,7,9,11,17],"major":false},
	{"name":"Championship League (Invitational)","start":15,"duration":1,"kind":"Invitational","field":25,"entry":"world","prize":33000,"formats":[5,5,5,5,5,5,5],"major":false},
	{"name":"Masters","start":16,"duration":1,"kind":"Invitational","field":16,"entry":"world","prize":350000,"formats":[11,11,11,11,11,11,19],"major":true},
	{"name":"German Masters","start":17,"duration":1,"kind":"Ranking","field":128,"entry":"open","prize":100000,"formats":[9,9,9,9,9,11,19],"major":false},
	{"name":"Welsh Open","start":18,"duration":1,"kind":"Ranking","field":128,"entry":"open","prize":100000,"formats":[7,7,7,7,9,11,17],"major":false},
	{"name":"World Grand Prix","start":19,"duration":1,"kind":"Ranking","field":32,"entry":"season","prize":180000,"formats":[7,7,7,7,9,11,19],"major":false},
	{"name":"Players Championship","start":20,"duration":1,"kind":"Ranking","field":16,"entry":"season","prize":150000,"formats":[11,11,11,11,11,11,19],"major":false},
	{"name":"World Open","start":21,"duration":1,"kind":"Ranking","field":128,"entry":"open","prize":175000,"formats":[9,9,9,9,9,11,19],"major":false},
	{"name":"Tour Championship","start":22,"duration":1,"kind":"Ranking","field":12,"entry":"season","prize":150000,"formats":[19,19,19,19,19,19,19],"major":false},
	{"name":"World Championship","start":23,"duration":3,"kind":"Ranking","field":128,"entry":"open","prize":625000,"formats":[19,19,19,19,25,33,35],"major":true},
	{"name":"World Seniors Championship","start":26,"duration":1,"kind":"Seniors","field":24,"entry":"seniors","prize":50000,"formats":[7,7,7,7,7,9,9],"major":false}]
var data: Dictionary = {}
var rng = RandomNumberGenerator.new()
var match_requested = false
var slot = 1
var menu_seen = false
var origin_draft:Dictionary={}


func _ready():
	rng.randomize()
	load_career()

func exists() -> bool:
	return data.has("players") and data.has("turn")

func slot_path(n: int) -> String:
	return SAVE_PATH if n==1 else "user://career_slot_%d.json" % n

func slot_data(n: int) -> Dictionary:
	var path = slot_path(n)
	for candidate in [path,path+".bak"]:
		if not FileAccess.file_exists(candidate): continue
		var f = FileAccess.open(candidate,FileAccess.READ)
		if f==null: continue
		var parsed = JSON.parse_string(f.get_as_text())
		if parsed is Dictionary and parsed.has("players") and parsed.has("turn"): return parsed
	return {}

func select_slot(n: int):
	slot=n
	match_requested=false
	load_career()
	origin_draft=origin_slot(n)

func load_career():
	data=slot_data(slot)
	if data.is_empty(): return
	if not data.has("earnings"): data["earnings"]=0
	if not data.has("champions"): data["champions"]=[]
	if not data.has("skill_scale"):
		for p in data.players:
			for i in range(11): p.skills[i]=int(p.skills[i])*5
		data["skill_scale"]=100
	# Preserve existing career identities and historical results on migration.
	ensure_training()
	if data.has("rng_state"): rng.state=int(str(data.rng_state))
	ensure_longevity()
	ensure_q_school()

func save_career():
	if not exists(): return
	data["rng_state"]=str(rng.state)
	var path=slot_path(slot)
	var file=FileAccess.open(path+".tmp",FileAccess.WRITE)
	if file==null: return
	file.store_string(JSON.stringify(data))
	file.close()
	var absolute=ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(path):
		if FileAccess.file_exists(path+".bak"): DirAccess.remove_absolute(absolute+".bak")
		DirAccess.rename_absolute(absolute,absolute+".bak")
	DirAccess.rename_absolute(absolute+".tmp",absolute)

func ensure_training():
	if not data.has("training_focus"): data["training_focus"]=[-1,-1]
	if not data.has("training_log"): data["training_log"]=[]
	if not data.has("match_snapshot"): data["match_snapshot"]={}

func set_training(week: int,skill: int):
	ensure_training()
	data.training_focus[week]=skill
	save_career()

func train_fortnight():
	ensure_training()
	if is_retired(0): return
	for week in range(2):
		var skill=int(data.training_focus[week])
		if skill<0 or skill>=11: continue
		var level=int(player(0).skills[skill])
		var chance=clampf((0.94-float(level)*0.0075)*training_age_factor(0,skill)*origin_training_factor(),0.025,0.90)
		var gain=1 if level<100 and rng.randf()<chance else 0
		player(0).skills[skill]=mini(100,level+gain)
		var report="%s: %d → %d" % [SKILL_NAMES[skill],level,level+gain] if gain>0 else SKILL_NAMES[skill]+(": already at maximum" if level==100 else ": no improvement")
		data.training_log.append({"turn":int(data.turn),"week":week+1,"text":report})
	while data.training_log.size()>104: data.training_log.pop_front()

func create_player(player_name: String, ratings: Array, through_q_school:bool=false,start_age:int=17,origin:Dictionary={}):
	data = {"version":1,"skill_scale":100,"turn":1,"players":[],"ledger":[],"events_done":{},"event":{},"history":[],"wins":0,"losses":0,"earnings":0,"champions":[]}
	data.players.append({"id":0,"name":player_name,"age":maxi(16,start_age),"skills":ratings.duplicate()})
	for i in range(Roster.NAMES.size()):
		var baseline=clampf(91.0-float(i)*0.25,59.0,94.0)
		var skills: Array=[]
		for k in range(11): skills.append(clampi(roundi(rng.randfn(baseline,5.5)),35,99))
		var n: String=Roster.NAMES[i]
		if Roster.PROFILES.has(n): skills=Roster.PROFILES[n].duplicate()
		data.players.append({"id":i+1,"name":n,"age":Roster.AGES[i],"skills":skills})
		var historical=maxi(500,roundi(105000.0*pow(1.0-float(i+1)/129.0,2.1))+500)
		for j in range(8):
			data.ledger.append({"id":i+1,"points":int(historical/8),"turn":-rng.randi_range(0,51)})
	ensure_training()
	ensure_longevity()
	ensure_q_school()
	player(0)["tour_member"]=not through_q_school
	if not origin.is_empty():
		data["origins"]=origin.duplicate(true)
		var origin_traits:Dictionary=origin.traits
		player(0).ageing.resilience=clampf(float(player(0).ageing.resilience)*(1.3-float(origin_traits.resilience)/140.0),0.35,1.7)
	save_career()

func season() -> int:
	return int((int(data.turn)-1)/26)+1

func local_turn() -> int:
	return (int(data.turn)-1)%26+1

func event_at(turn: int) -> Dictionary:
	var t = (turn-1)%26+1
	for item in CALENDAR:
		if t>=item.start and t<item.start+item.duration:
			var e = item.duplicate()
			e["absolute_start"] = turn-t+int(item.start)
			return e
	return {}

func event_key(event: Dictionary) -> String:
	return str(event.get("absolute_start",-1))

func player(id: int) -> Dictionary:
	return data.players[id]

func total_points(id: int) -> int:
	var total = 0
	for entry in data.ledger:
		if int(entry.id)==id and int(data.turn)-int(entry.turn)<52: total += int(entry.points)
	return total

func rankings(one_year: bool = false) -> Array:
	var result: Array = []
	var totals: Dictionary = {}
	for entry in data.ledger:
		if int(data.turn)-int(entry.turn)<52 and (not one_year or int(entry.turn)>=(season()-1)*26+1):
			var id = int(entry.id)
			totals[id] = int(totals.get(id,0))+int(entry.points)
	for i in range(data.players.size()):
		if is_retired(i) or not is_pro(i): continue
		result.append({"id":i,"points":int(totals.get(i,0))})
	result.sort_custom(func(a,b): return a.points>b.points if a.points!=b.points else a.id<b.id)
	return result

func active_event() -> bool:
	return not data.get("event",{}).is_empty()

func event_kind(e: Dictionary) -> String:
	return str(e.get("kind","Ranking"))

func age_of(id: int) -> int:
	return age_at(id,int(data.turn))

func eligible_field(e: Dictionary) -> Array:
	var n = int(e.get("field",128))
	var rule = str(e.get("entry","open"))
	var result: Array = []
	if rule=="open":
		if not is_retired(0) and is_pro(0): result.append(0)
		for item in rankings():
			if int(item.id)!=0 and result.size()<n: result.append(int(item.id))
		return result
	if rule=="champions":
		for item in data.get("champions",[]):
			if int(data.turn)-int(item.turn)<26 and not is_retired(int(item.id)) and is_pro(int(item.id)) and not result.has(int(item.id)): result.append(int(item.id))
		if result.size()>n: result.resize(n)
	for item in rankings(rule=="season"):
		var id = int(item.id)
		if rule=="seniors" and age_of(id)<40: continue
		if not result.has(id): result.append(id)
		if result.size()>=n: break
	return result

func eligibility(e: Dictionary) -> String:
	if e.is_empty(): return ""
	var rule = str(e.get("entry","open"))
	match rule:
		"open": return "Open to tour players"
		"seniors": return "Age 40+; limited senior field"
		"season": return "Top %d on season ranking" % e.field
		"champions": return "Recent event champions; remaining places by world rank"
		_: return "Top %d by world rank (simulated invitation)" % e.field

func can_enter() -> bool:
	if active_event() or is_retired(0) or not is_pro(0): return false
	var e = event_at(int(data.turn))
	return not e.is_empty() and int(data.turn)==int(e.absolute_start) and not data.events_done.has(event_key(e)) and eligible_field(e).has(0)

func shuffled(draw: Array) -> Array:
	for i in range(draw.size()-1,0,-1):
		var j = rng.randi_range(0,i)
		var temp = draw[i]
		draw[i] = draw[j]
		draw[j] = temp
	return draw

func new_draw(e: Dictionary, include_player: bool) -> Array:
	var entrants = eligible_field(e)
	if not include_player:
		entrants.erase(0)
		if str(e.get("entry","open"))=="open":
			for item in rankings():
				if int(item.id)!=0 and not entrants.has(int(item.id)) and entrants.size()<int(e.field): entrants.append(int(item.id))
	# Pad to the next power of two; distribute byes to separate pairs.
	var size = 2
	while size<entrants.size(): size*=2
	var byes = size-entrants.size()
	var draw: Array = []
	var seeded = entrants.slice(0,byes)
	var rest = shuffled(entrants.slice(byes))
	for id in seeded:
		draw.append(id)
		draw.append(-1)
	draw.append_array(rest)
	return draw

func initial_round(size: int) -> int:
	var r = 6
	while size>2:
		size = int(size/2)
		r-=1
	return r

func enter_event() -> bool:
	if not can_enter(): return false
	var e = event_at(int(data.turn))
	var draw = new_draw(e,true)
	data.event = {"info":e,"draw":draw,"round":initial_round(draw.size()),"results":[]}
	# A seeded bye needs no match or player input.
	while active_event() and opponent_id()==-1:
		resolve_round(true,false)
	save_career()
	return true

func opponent_id() -> int:
	if not active_event(): return -1
	var d: Array = data.event.draw
	var i=-1
	for j in range(d.size()):
		if int(d[j])==0:
			i=j
			break
	if i<0: return -1
	return int(d[i+1 if i%2==0 else i-1])

func best_of() -> int:
	if not active_event(): return 7
	var r = int(data.event.round)
	return int(data.event.info.get("formats",[7,7,7,7,9,11,17])[r])

func round_turn(event: Dictionary, r: int) -> int:
	var duration = int(event.duration)
	var offset = 0
	if duration==2: offset = [0,0,1,1,1,1,1][r]
	if duration==3: offset = [0,0,1,1,2,2,2][r]
	return int(event.get("absolute_start",data.turn))+offset

func can_play() -> bool:
	return active_event() and int(data.turn)>=round_turn(data.event.info,int(data.event.round))

func advance() -> bool:
	if active_event() and can_play(): return false
	var e = event_at(int(data.turn))
	if not active_event() and not e.is_empty() and int(data.turn)==int(e.absolute_start) and not data.events_done.has(event_key(e)):
		data.events_done[event_key(e)] = "Skipped" if eligible_field(e).has(0) else "Not qualified"
		play_skipped_event(e)
	train_fortnight()
	data.turn = int(data.turn)+1
	if local_turn()==1: annual_development()
	save_career()
	return true

func average(id: int) -> float:
	var sum = 0.0
	for value in player(id).skills: sum+=float(value)
	return sum/11.0

func npc_winner(a: int,b: int) -> int:
	if a<0: return b
	if b<0: return a
	var probability = clampf(0.5+(average(a)-average(b))*0.013,0.12,0.88)
	return a if rng.randf()<probability else b

func award(id: int,round_index: int,event: Dictionary):
	if id<0: return
	if id!=0: note_competition(id,int(event.get("absolute_start",data.turn)))
	if round_index==7:
		var p=player(id)
		p["oldest_title_age"]=maxi(int(p.get("oldest_title_age",0)),age_at(id,int(event.get("absolute_start",data.turn))))
	if event_kind(event)=="Ranking":
		var pts = POINTS[round_index]*(2 if event.major else 1)
		data.ledger.append({"id":id,"points":pts,"turn":int(event.get("absolute_start",data.turn))})
	if id==0:
		data.earnings = int(data.get("earnings",0))+roundi(float(event.get("prize",100000))*float(POINTS[round_index])/10000.0)
	if round_index==7 and event_kind(event)!="Seniors":
		data.champions.append({"id":id,"turn":int(event.get("absolute_start",data.turn))})

func complete_match(won: bool, our_frames: int, their_frames: int, high_break: int):
	if not active_event() or opponent_id()<0 or not can_play(): return
	var e: Dictionary = data.event
	if event_kind(e.info)=="Qualification":
		complete_q_school(won,our_frames,their_frames,high_break)
		return
	var r = int(e.round)
	var opp = opponent_id()
	note_competition(0,int(data.turn))
	note_competition(opp,int(data.turn))
	data.history.append({"event":e.info.name,"round":ROUND_NAMES[r],"opponent":player(opp).name,"us":our_frames,"them":their_frames,"turn":int(data.turn),"break":high_break})
	var key = "wins" if won else "losses"
	data[key] = int(data[key])+1
	resolve_round(won,true)
	data["match_snapshot"]={}
	match_requested = false
	save_career()

func resolve_round(won: bool, played: bool):
	var e: Dictionary = data.event
	var r = int(e.round)
	var opp = opponent_id()
	var next: Array = []
	var previous: Array = e.draw
	for i in range(0,previous.size(),2):
		var a = int(previous[i])
		var b = int(previous[i+1])
		var w = (0 if won else opp) if a==0 or b==0 else npc_winner(a,b)
		var loser = b if w==a else a
		award(loser,r,e.info)
		next.append(w)
		e.results.append({"round":r,"winner":w,"loser":loser})
	if won and r<6:
		e.draw = next
		e.round = r+1
	else:
		for future in range(r+1,7):
			var later: Array = []
			for i in range(0,next.size(),2):
				var a = int(next[i])
				var b = int(next[i+1])
				var w = npc_winner(a,b)
				award(b if w==a else a,future,e.info)
				later.append(w)
			next = later
		award(int(next[0]),7,e.info)
		data.events_done[event_key(e.info)] = "Champion" if won else ROUND_NAMES[r]
		data.event = {}

func play_skipped_event(e: Dictionary):
	var draw = new_draw(e,false)
	for r in range(initial_round(draw.size()),7):
		var next: Array = []
		for i in range(0,draw.size(),2):
			var a = int(draw[i])
			var b = int(draw[i+1])
			var w = npc_winner(a,b)
			award(b if w==a else a,r,e)
			next.append(w)
		draw = next
	award(int(draw[0]),7,e)

# All players have individual age curves. No age cutoff for any competition.
func ensure_longevity():
	var migrating=not data.has("longevity_version")
	for p in data.players:
		if not p.has("debut_turn"): p["debut_turn"]=1
		if not p.has("retired"): p["retired"]=false
		if not p.has("ageing"):
			var prng=RandomNumberGenerator.new()
			prng.seed=7919+int(p.id)*104729+int(p.age)*31
			p["ageing"]={"peak_shift":prng.randi_range(-5,10),"resilience":prng.randf_range(0.45,1.55)}
		for key in ["first_competition","last_competition","oldest_title_age","retired_turn","comebacks"]:
			if not p.has(key): p[key]=0
	if not data.has("longevity_log"): data["longevity_log"]=[]
	if not data.has("last_ageing_season"): data["last_ageing_season"]=season()
	if migrating:
		for entry in data.ledger:
			if int(entry.turn)>0 and int(entry.id)!=0: note_competition(int(entry.id),int(entry.turn))
		for h in data.history: note_competition(0,int(h.turn))
		for c in data.champions:
			var p=player(int(c.id))
			p["oldest_title_age"]=maxi(int(p.oldest_title_age),age_at(int(c.id),int(c.turn)))
		data["longevity_version"]=1

func age_at(id:int,turn:int)->int:
	var p=player(id)
	var debut=int(p.get("debut_turn",1))
	return int(p.age)+maxi(0,int((turn-1)/26)-int((debut-1)/26))

func is_retired(id:int)->bool:
	return bool(player(id).get("retired",false))

func note_competition(id:int,turn:int):
	if turn<1: return
	var p=player(id)
	var first=int(p.get("first_competition",0))
	p["first_competition"]=turn if first==0 else mini(first,turn)
	p["last_competition"]=maxi(int(p.get("last_competition",0)),turn)

func career_span(id:int)->float:
	var p=player(id)
	var first=int(p.get("first_competition",0))
	if first==0: return 0.0
	return maxf(0.0,float(int(p.get("last_competition",first))-first)/26.0)

func oldest_competition_age(id:int)->int:
	var last=int(player(id).get("last_competition",0))
	return age_at(id,last) if last>0 else 0

func longevity_records()->Array:
	var records:Array=[]
	for p in data.players:
		var id=int(p.id)
		if int(p.get("first_competition",0))>0:
			records.append({"id":id,"span":career_span(id),"oldest":oldest_competition_age(id),"oldest_title":int(p.get("oldest_title_age",0))})
	records.sort_custom(func(a,b): return a.span>b.span if a.span!=b.span else a.id<b.id)
	return records

func add_longevity_log(message:String):
	data.longevity_log.append({"turn":int(data.turn),"text":message})

func set_retired(id:int,retire:bool)->bool:
	if is_retired(id)==retire or active_event(): return false
	var p=player(id)
	p["retired"]=retire
	if retire:
		p["retired_turn"]=int(data.turn)
		add_longevity_log("%s retired at age %d." % [p.name,age_of(id)])
	else:
		p["retired_turn"]=0
		p["comebacks"]=int(p.comebacks)+1
		if id==0: p["tour_member"]=false
		add_longevity_log("%s returned to competition at age %d." % [p.name,age_of(id)])
	if id==0: save_career()
	return true

func training_age_factor(id:int,skill:int)->float:
	var p=player(id)
	var adjusted=float(age_of(id))-float(p.ageing.peak_shift)
	var physical=skill in [0,4,5,6]
	var mental=skill in [7,8,9,10]
	var onset=36.0 if physical else (56.0 if mental else 44.0)
	if adjusted<25.0: return 1.15
	return clampf(1.0-maxf(0.0,adjusted-onset)*0.019*float(p.ageing.resilience),0.15,1.0)

func develop_player(id:int):
	var p=player(id)
	var adjusted=float(age_of(id))-float(p.ageing.peak_shift)
	var resilience=float(p.ageing.resilience)
	for i in range(11):
		var physical=i in [0,4,5,6]
		var mental=i in [7,8,9,10]
		var onset=36.0 if physical else (56.0 if mental else 44.0)
		var level=int(p.skills[i])
		var delta=0
		if id!=0 and not is_retired(id) and adjusted<28.0:
			var growth=clampf((28.0-adjusted)*0.12*(1.0-float(level)/115.0),0.0,3.0)
			delta=int(growth)+(1 if rng.randf()<fmod(growth,1.0) else 0)
		elif id!=0 and not is_retired(id) and mental and adjusted<onset:
			if rng.randf()<0.22: delta=1
		if adjusted>onset:
			var rate=minf(4.0,(adjusted-onset)*(0.053 if physical else (0.032 if mental else 0.043))*resilience)
			delta-=int(rate)+(1 if rng.randf()<fmod(rate,1.0) else 0)
		p.skills[i]=clampi(level+delta,1,100)

func add_prospect(amateur:bool=false):
	var first=["Jack","Oliver","Ethan","Ryan","Liam","Daniel","Alex","Thomas","Callum","Ben","Luke","Noah","Adam","George","Harry","Jamie","Isaac","Jacob","Leo","Max","Sam","Nathan","Dylan","Owen"]
	var last=["Bennett","Clarke","Davies","Foster","Evans","Hughes","Morgan","Reed","Shaw","Turner","Wright","Wilson","Scott","Taylor","Baker","Cooper","Morris","Walker","Ward","Hill"]
	var names:Dictionary={}
	for p in data.players: names[p.name]=true
	var id=data.players.size()
	var n="%s %s" % [first[rng.randi_range(0,first.size()-1)],last[rng.randi_range(0,last.size()-1)]]
	if names.has(n): n+=" "+str(id)
	var skills:Array=[]
	var talent=rng.randf_range(48.0,78.0)
	for i in range(11): skills.append(clampi(roundi(rng.randfn(talent,9.0)),25,95))
	data.players.append({"id":id,"name":n,"age":rng.randi_range(16,55) if amateur and rng.randf()<0.45 else rng.randi_range(16,21),"skills":skills,"debut_turn":int(data.turn),"retired":false,"ageing":{"peak_shift":rng.randi_range(-5,10),"resilience":rng.randf_range(0.45,1.55)},"first_competition":0,"last_competition":0,"oldest_title_age":0,"retired_turn":0,"comebacks":0})
	player(id)["tour_member"]=not amateur
	if not amateur: add_longevity_log("%s, age %d, joins the tour." % [n,age_of(id)])

func annual_development():
	ensure_longevity()
	if int(data.last_ageing_season)>=season(): return
	data.last_ageing_season=season()
	var active_count=0
	for p in data.players:
		var id=int(p.id)
		develop_player(id)
		if id!=0 and is_pro(id):
			var adjusted=float(age_of(id))-float(p.ageing.peak_shift)
			if not is_retired(id):
				var chance=clampf(maxf(0.0,adjusted-43.0)*0.009*float(p.ageing.resilience)+maxf(0.0,55.0-average(id))*0.006,0.0,0.65)
				if rng.randf()<chance: set_retired(id,true)
			elif int(data.turn)-int(p.retired_turn)>=26 and average(id)>38.0 and rng.randf()<0.035:
				set_retired(id,false)
		if not is_retired(id) and is_pro(id): active_count+=1
	# Keep the tour populated without recycling identities or deleting records.
	while active_count<(129 if is_pro(0) and not is_retired(0) else 128):
		add_prospect()
		active_count+=1

# Two compact 16-player qualification events in the opening fortnight.
# Q School is separate from the professional tour, rankings and prize money.
func ensure_q_school():
	if not data.has("q_school"): data["q_school"]={"season":season(),"attempts":0,"history":[],"last_result":""}
	for p in data.players:
		if not p.has("tour_member"): p["tour_member"]=true

func is_pro(id:int)->bool:
	return bool(player(id).get("tour_member",true))

func q_attempts_used()->int:
	var q:Dictionary=data.q_school
	return int(q.attempts) if int(q.season)==season() else 0

func can_enter_q_school()->bool:
	return not active_event() and not is_retired(0) and not is_pro(0) and local_turn()==1 and q_attempts_used()<2

func enter_q_school()->bool:
	if not can_enter_q_school(): return false
	var q:Dictionary=data.q_school
	if int(q.season)!=season():
		q.season=season()
		q.attempts=0
		q.last_result=""
	q.attempts=int(q.attempts)+1
	var amateurs:Array=[]
	for p in data.players:
		if int(p.id)>0 and not is_pro(int(p.id)) and not is_retired(int(p.id)): amateurs.append(int(p.id))
	while amateurs.size()<15:
		add_prospect(true)
		amateurs.append(data.players.size()-1)
	amateurs=shuffled(amateurs)
	var entrants:Array=[0]
	entrants.append_array(amateurs.slice(0,15))
	var info={"name":"Q School — Event %d" % int(q.attempts),"start":1,"duration":1,"kind":"Qualification","field":16,"entry":"amateur","prize":0,"formats":[7,7,7,7,7,7,7],"major":false,"absolute_start":int(data.turn)}
	data.event={"info":info,"draw":shuffled(entrants),"round":3,"results":[]}
	q.last_result="In progress"
	save_career()
	return true

func complete_q_school(won:bool,our_frames:int,their_frames:int,high_break:int):
	var e:Dictionary=data.event
	var q:Dictionary=data.q_school
	var round_index=int(e.round)
	var opp=opponent_id()
	q.history.append({"event":e.info.name,"round":ROUND_NAMES[round_index],"opponent":player(opp).name,"us":our_frames,"them":their_frames,"turn":int(data.turn),"break":high_break,"won":won})
	var next:Array=[]
	var draw:Array=e.draw
	for i in range(0,draw.size(),2):
		var a=int(draw[i])
		var b=int(draw[i+1])
		var w=(0 if won else opp) if a==0 or b==0 else npc_winner(a,b)
		next.append(w)
		e.results.append({"round":round_index,"winner":w,"loser":b if w==a else a})
	if won and round_index<6:
		e.draw=next
		e.round=round_index+1
	else:
		if won:
			player(0)["tour_member"]=true
			q.last_result="Professional tour card earned"
			add_longevity_log("%s qualified through Q School at age %d." % [player(0).name,age_of(0)])
		else:
			q.last_result="Eliminated — "+ROUND_NAMES[round_index]
		data.event={}
	data["match_snapshot"]={}
	match_requested=false
	save_career()

func origin_training_factor()->float:
	if not data.has("origins"): return 1.0
	var traits:Dictionary=data.origins.traits
	return clampf(0.8+(float(traits.learning)+float(traits.discipline))/500.0,0.9,1.2)

func origin_path(n:int)->String:
	return "user://origins_slot_%d.json"%n

func origin_slot(n:int)->Dictionary:
	for path in [origin_path(n),origin_path(n)+".bak"]:
		if not FileAccess.file_exists(path): continue
		var f=FileAccess.open(path,FileAccess.READ)
		if f==null: continue
		var d=JSON.parse_string(f.get_as_text())
		if d is Dictionary and d.has("ages") and d.has("skills") and d.has("rng_state"): return d
	return {}

func save_origin():
	if origin_draft.is_empty(): return
	var path=origin_path(slot)
	var f=FileAccess.open(path+".tmp",FileAccess.WRITE)
	if f==null: return
	f.store_string(JSON.stringify(origin_draft))
	f.close()
	var absolute=ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(path):
		if FileAccess.file_exists(path+".bak"): DirAccess.remove_absolute(absolute+".bak")
		DirAccess.rename_absolute(absolute,absolute+".bak")
	DirAccess.rename_absolute(absolute+".tmp",absolute)

func begin_origin(n:String,entry_age:int)->bool:
	if exists() or not origin_draft.is_empty() or entry_age<16 or n.strip_edges().is_empty(): return false
	origin_draft=Origins.new_story(n,entry_age,rng.randi())
	save_origin()
	return true

func origin_choose(index:int)->bool:
	if exists() or origin_draft.is_empty() or not Origins.choose(origin_draft,index): return false
	save_origin()
	return true

func origin_memory(value:int)->bool:
	if exists() or origin_draft.is_empty() or not Origins.memory_press(origin_draft,value): return false
	save_origin()
	return true

func origin_mini(score:int)->bool:
	if exists() or origin_draft.is_empty() or not Origins.finish_mini(origin_draft,score): return false
	save_origin()
	return true

func finish_origin()->bool:
	if exists() or origin_draft.is_empty() or not Origins.ready_to_finish(origin_draft): return false
	var d=origin_draft.duplicate(true)
	create_player(str(d.name),d.skills,true,int(d.entry_age),d)
	if not slot_data(slot).has("origins"): return false
	for path in [origin_path(slot),origin_path(slot)+".bak",origin_path(slot)+".tmp"]:
		if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	origin_draft={}
	return true
