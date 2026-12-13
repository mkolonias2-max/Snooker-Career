extends Node

const SKILL_NAMES = ["Long Potting","Break-Building Efficiency","Cue Ball Control","Positional Recovery","Cue Action","Cue Ball Effects Strength","Rest Play / Bridging","Defense & Escape","Shot Selection","Tempo Control","Endgame (Colours)"]
const SAVE_PATH = "user://career_v1.json"
const ROUND_NAMES = ["Last 128","Last 64","Last 32","Last 16","Quarter-final","Semi-final","Final"]
const POINTS = [360,600,1000,1600,2500,4000,6000,10000]
const CALENDAR = [
	{"name":"Wessex Open","start":1,"duration":2,"major":false},
	{"name":"Northbridge Classic","start":3,"duration":2,"major":false},
	{"name":"Crown Major I","start":5,"duration":3,"major":true},
	{"name":"Welsh Classic","start":9,"duration":2,"major":false},
	{"name":"European Open","start":11,"duration":2,"major":false},
	{"name":"Crown Major II","start":13,"duration":3,"major":true},
	{"name":"Scottish Open","start":17,"duration":2,"major":false},
	{"name":"Continental Masters","start":19,"duration":2,"major":false},
	{"name":"World Championship","start":22,"duration":3,"major":true}]
var data: Dictionary = {}
var rng = RandomNumberGenerator.new()
var match_requested = false

func _ready():
	rng.randomize()
	load_career()

func exists() -> bool:
	return data.has("players") and data.has("turn")

func load_career():
	if not FileAccess.file_exists(SAVE_PATH): return
	var file = FileAccess.open(SAVE_PATH,FileAccess.READ)
	if file == null: return
	var parsed = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary and parsed.get("version",0)==1 and parsed.has("players"):
		data = parsed

func save_career():
	var file = FileAccess.open(SAVE_PATH,FileAccess.WRITE)
	if file != null: file.store_string(JSON.stringify(data))

func create_player(player_name: String, ratings: Array):
	data = {"version":1,"turn":1,"players":[],"ledger":[],"events_done":{},"event":{},"history":[],"wins":0,"losses":0}
	data.players.append({"id":0,"name":player_name,"age":17,"skills":ratings.duplicate()})
	var first = ["Jack","Oliver","Rhys","Liam","Viktor","Marco","Tom","Dylan","Mason","Jamie","Kacper","Hugo","Jonas","Gareth","Callum","Rafi"]
	var last = ["Maddock","Harland","Sarenko","Bellini","Ellison","Mercer","Kydd","Keel","Nowak","Langlois","Bremer","Vale","Rowe","Qureshi","Doyle","Parker"]
	for i in range(1,128):
		var base = clampf(17.5-float(i)*0.065,8.5,18.0)
		var skills: Array = []
		for k in range(11): skills.append(clampi(roundi(rng.randfn(base,2.1)),1,20))
		var n = first[(i-1)%first.size()]+" "+last[(int((i-1)/first.size())+(i-1)%first.size())%last.size()]
		data.players.append({"id":i,"name":n,"age":rng.randi_range(20,51),"skills":skills})
		var historical = maxi(500,roundi(105000.0*pow(1.0-float(i)/128.0,2.1))+500)
		for j in range(8):
			data.ledger.append({"id":i,"points":int(historical/8),"turn":-rng.randi_range(0,51)})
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

func rankings() -> Array:
	var result: Array = []
	var totals: Dictionary = {}
	for entry in data.ledger:
		if int(data.turn)-int(entry.turn)<52:
			var id = int(entry.id)
			totals[id] = int(totals.get(id,0))+int(entry.points)
	for i in range(data.players.size()):
		result.append({"id":i,"points":int(totals.get(i,0))})
	result.sort_custom(func(a,b): return a.points>b.points if a.points!=b.points else a.id<b.id)
	return result

func active_event() -> bool:
	return not data.get("event",{}).is_empty()

func can_enter() -> bool:
	if active_event(): return false
	var e = event_at(int(data.turn))
	return not e.is_empty() and int(data.turn)==int(e.absolute_start) and not data.events_done.has(event_key(e))

func enter_event() -> bool:
	if not can_enter(): return false
	var e = event_at(int(data.turn))
	var draw: Array = []
	for i in range(128): draw.append(i)
	for i in range(draw.size()-1,0,-1):
		var j = rng.randi_range(0,i)
		var temp = draw[i]
		draw[i] = draw[j]
		draw[j] = temp
	data.event = {"info":e,"draw":draw,"round":0,"results":[]}
	save_career()
	return true

func opponent_id() -> int:
	if not active_event(): return -1
	var d: Array = data.event.draw
	var i = d.find(0)
	if i<0: return -1
	return int(d[i+1 if i%2==0 else i-1])

func best_of() -> int:
	if not active_event(): return 7
	var r = int(data.event.round)
	if not data.event.info.major:
		return 9 if r==6 else 7
	return [9,9,11,11,13,15,17][r]

func round_turn(event: Dictionary, r: int) -> int:
	var offset = [0,0,1,1,2,2,2][r] if event.major else [0,0,1,1,1,1,1][r]
	return int(event.absolute_start)+offset

func can_play() -> bool:
	return active_event() and int(data.turn)>=round_turn(data.event.info,int(data.event.round))

func advance() -> bool:
	if active_event() and can_play(): return false
	if can_enter():
		var e = event_at(int(data.turn))
		data.events_done[event_key(e)] = "Skipped"
		play_skipped_event(e)
	data.turn = int(data.turn)+1
	save_career()
	return true

func average(id: int) -> float:
	var sum = 0.0
	for value in player(id).skills: sum+=float(value)
	return sum/11.0

func npc_winner(a: int,b: int) -> int:
	var probability = clampf(0.5+(average(a)-average(b))*0.065,0.12,0.88)
	return a if rng.randf()<probability else b

func award(id: int,round_index: int,event: Dictionary):
	var pts = POINTS[round_index]*(2 if event.major else 1)
	data.ledger.append({"id":id,"points":pts,"turn":int(event.absolute_start)})

func complete_match(won: bool, our_frames: int, their_frames: int, high_break: int):
	if not active_event() or opponent_id()<0 or not can_play(): return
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
	data.history.append({"event":e.info.name,"round":ROUND_NAMES[r],"opponent":player(opp).name,"us":our_frames,"them":their_frames,"turn":int(data.turn),"break":high_break})
	var key = "wins" if won else "losses"
	data[key] = int(data[key])+1
	if won and r<6:
		e.draw = next
		e.round = r+1
	else:
		# Complete the remaining AI bracket after the human is eliminated.
		for future in range(r+1,7):
			var later: Array = []
			for i in range(0,next.size(),2):
				var a = int(next[i])
				var b = int(next[i+1])
				var w = npc_winner(a,b)
				var loser = b if w==a else a
				award(loser,future,e.info)
				later.append(w)
				e.results.append({"round":future,"winner":w,"loser":loser})
			next = later
		award(int(next[0]),7,e.info)
		data.events_done[event_key(e.info)] = "Champion" if won else ROUND_NAMES[r]
		data.event = {}
	match_requested = false
	save_career()

func play_skipped_event(e: Dictionary):
	var draw: Array = []
	for id in range(1,128): draw.append(id)
	for i in range(draw.size()-1,0,-1):
		var j = rng.randi_range(0,i)
		var temp = draw[i]
		draw[i] = draw[j]
		draw[j] = temp
	# 127 other tour players: one first-round bye.
	for r in range(7):
		var next: Array = []
		for i in range(0,draw.size(),2):
			if i+1==draw.size():
				next.append(draw[i])
				continue
			var a = int(draw[i])
			var b = int(draw[i+1])
			var w = npc_winner(a,b)
			award(b if w==a else a,r,e)
			next.append(w)
		draw = next
	award(int(draw[0]),7,e)
