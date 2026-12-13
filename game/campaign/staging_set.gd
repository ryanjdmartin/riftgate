class_name StagingSet
extends RefCounted

## A setting of the staging ground (StagingGround): where the scene is. It gives the lanes their
## measures, builds the ground and what stands on it, lays the stops along the lanes, puts out the
## crew and the wheels its bustle calls for beyond the stops' own, and says where the lens stands
## and where the rift's light is on its sky. What the hour lights and how busy the place is are
## the ground's to say (`light`, `pace`, `lit`, `inside`), and so is everything a setting builds
## with (`lamp`, `tower`, `clouds`, `hills`, `tech`, `pair`, `walker`, `porter`, `motor`, `drive`, `blink`). Every setting
## keeps the lens at the lanes' south end, looking north up them: the Frames go north up the east
## lane and south down the west, between lay-bys either side and a hold past the north end.

var ground: StagingGround


## The lanes' measures (StagingGround's of the same names): a lane's middle either side of the
## ground's, a lay-by's middle, the fronts where a lay-by's crew wait, where the lanes turn round
## at the south and at the north, and how far past their ends a turn's apex stands.
func measures() -> Dictionary:
	return {"lane": 4.4, "bay": 10.9, "front": 16.5, "south": 34.0, "north": -66.0, "turn": 8.0}


## The ground and all that stands on it.
func build() -> void:
	pass


## The stops, in the circuit's order (StagingGround.lay_by up the east lane, its hold, then down
## the west), and their marks on the ground.
func stops() -> void:
	pass


## Who is out besides the stops' own crew, and what drives about, by the bustle.
func crew() -> void:
	pass


## Where the lens stands, what it looks at, and its field of view in degrees top to bottom.
func eye() -> Array:
	return [Vector3(0.8, 15.5, 40.0), Vector3(0.0, 1.5, -34.0), 64.0]


## Where the rift's light stands on the sky, and how large (1 as the capital sees it).
func rift() -> Array:
	return [Vector3(-46.0, 52.0, -442.0), 1.0]


## A frame of what is the setting's own to move.
func tick(_delta: float) -> void:
	pass


## A lay-by's paint on a made ground: its outline, the stop bar at its far end and its number.
func paint_bay(b: YardKit.Batch, at: Vector3, ahead: float, number: String, colour: Color = Color("d8d8d0")) -> void:
	var line := YardKit.flat(colour)
	var side := signf(at.x)
	for z in [-8.0, 8.0]:
		b.box(Vector3(9.0, 0.02, 0.25), Vector3(at.x, 0.05, at.z + z), line)
	b.box(Vector3(0.25, 0.02, 16.0), Vector3(at.x + side * 4.5, 0.05, at.z), line)
	b.box(Vector3(9.0, 0.03, 0.9), Vector3(at.x, 0.05, at.z + ahead * 8.9), YardKit.hazard(1.2))
	YardKit.words(ground, number, Vector3(at.x, 0.07, at.z - ahead * 5.5), 3.4, ground.painted(colour), Vector3(-PI * 0.5, 0.0, 0.0))
