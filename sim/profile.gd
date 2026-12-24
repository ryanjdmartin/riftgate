class_name Profile
extends RefCounted

## What outlives a run (bible section 10, between campaigns: the pool, never power). A run
## lost or won leaves its first finds in the pool, the codex and a tier; one rare piece a
## sponsoring maker placed in the next run's kit; the colours unlocked by Sponsorship. Nothing here is
## power the next run starts with but that one piece. Placeholder fields where the systems
## that fill them are not built yet (the Sponsorship measures, livery, the offers' catalogues).

var pool: Array = []          # component ids found in any run (held at its end, basics aside): what a later run's offers may show
var codex: Array = []         # what the player has met: the ids of the chassis a run fielded and of the domains it beat a boss of
var tier: int = 0             # difficulty tiers cleared
var sponsorship_piece: String = "" # the rare component a sponsoring maker placed in the next run's kit ("" for none; the makers' favour was renamed Sponsorship 7 October, Favour being the currency now)
var livery: Array = []        # colours unlocked by a maker's Sponsorship (section 10; after the hangar)
var runs: int = 0
var runs_won: int = 0


## Fold a finished run in: its finds join the pool and the codex; a won run clears a tier.
func absorb(c: Campaign) -> void:
	runs += 1
	if c.won:
		runs_won += 1
		tier += 1
	for b in found(c):
		if not pool.has(b):
			pool.append(b)
	for m in c.roster:
		if not codex.has(m.chassis):
			codex.append(m.chassis)
	for f in c.bosses_beaten.keys():
		if not codex.has(f):
			codex.append(f)


## The components a run held at its end, in the stores and fitted, basics aside (the hangar
## builds those): its finds, now that nothing is a blueprint (economy_pass.md).
static func found(c: Campaign) -> Array:
	var out: Array = []
	var held: Array = c.components.keys()
	for m in c.roster:
		held.append_array(m.loadout)
	for cid in held:
		if not out.has(str(cid)) and not c.db.is_basic(str(cid)):
			out.append(str(cid))
	return out


func to_dict() -> Dictionary:
	return {"pool": pool, "codex": codex, "tier": tier, "sponsorship_piece": sponsorship_piece,
		"livery": livery, "runs": runs, "runs_won": runs_won}


static func from_dict(d: Dictionary) -> Profile:
	var p := Profile.new()
	for x in d.get("pool", []):
		p.pool.append(str(x))
	for x in d.get("codex", []):
		p.codex.append(str(x))
	p.tier = int(d.get("tier", 0))
	p.sponsorship_piece = str(d.get("sponsorship_piece", ""))
	for x in d.get("livery", []):
		p.livery.append(str(x))
	p.runs = int(d.get("runs", 0))
	p.runs_won = int(d.get("runs_won", 0))
	return p
