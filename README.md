# Snooker Career

Android snooker player career prototype, using planar table physics with a separate 3D Godot presentation.

## Career flow

Create a named 17-year-old professional. Roll each of the 11 agreed skills once (2d8+4, 6–20); then enter the dashboard. The calendar uses 26 fortnights per year. Enter or skip events at their start; the dashboard shows the coming month, and the schedule shows the full season. The 128-player fictional tour uses rolling 52-fortnight points, with simulated historical points for established players. The player starts unranked in points at the bottom of the list.

Matches use the selected player's rolled attributes and their actual drawn opponent. The bracket persists and the next round cannot be skipped by advancing the calendar. Actual player match results feed the bracket, points and match history. Other tour matches use a faster skill-based probabilistic result model. Career data is saved locally between matches and turns; unfinished matches restart if the app is closed.

## Match viewer

Play or advance one shot at a time; Safety overrides the human-side AI for one shot. Camera switches between overhead and angled views. Playback speed scales physics time without changing the fixed integration step.

Includes collisions, cloth drag, cushion rebound, pockets, simplified follow/draw, geometric pot selection, basic safety and escape candidates, red/colour scoring, foul points, respotting, colours and frame/match scoring. Not a complete referee or calibrated professional physics engine: spin, multi-shot planning, snooker/miss/free-ball rules, cue-in-hand, rest and pace modelling and AI safety need further work. Agents, sponsorships and training are not yet implemented.

Godot 4.4.1, Compatibility renderer. Open project.godot in Godot to run on desktop. Android APK build is via Actions, using a debug signing key. Automated physics and career progression checks run before export.

## Official event roster and orientation
Career screens use portrait; the match scene requests landscape. Calendar includes the 18 ranking events and four invitationals of the 2026/27 WST season plus World Seniors Championship. In-game dates are compressed; prizes, qualification details and match formats are simplified. Both Championship League events currently use knockout brackets rather than real groups, Shoot Out uses one frame without the special timer, and senior entries use age and world ranking as a placeholder for separate qualification. Fictional tour players remain in this prototype.
Sources: https://www.wst.tv/snookerforbeginners/howdoestheprotourwork/ ; https://www.wst.tv/tournaments/ ; https://www.seniorssnooker.com/tickets-on-sale-now-for-2027-world-seniors-snooker-championship/
