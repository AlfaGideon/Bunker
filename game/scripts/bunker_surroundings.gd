extends RefCounted

const Facilities = preload("res://game/scripts/facility_art.gd")
const Ground = preload("res://game/scripts/exterior_ground.gd")
const Finish = preload("res://game/scripts/bunker_finish.gd")
const Art = preload("res://game/scripts/scene_art.gd")


static func build(room: Node3D) -> void:
	var plan: Dictionary = room.layout
	var side: float = plan["med_side"]
	room._box(Vector3(0, -1.15 if room.scenario["weather"] == "flood" else -0.52, 0), Vector3(160, 0.2, 160), Color("242c30"))
	preload("res://game/scripts/modular_shell.gd").build(room)
	var table: Vector3 = plan["table"]
	var desk := Art.spawn(room, "house_interior_pack_Table_RoundLarge", table, Vector3(3.1, 0.9, 1.7))
	for mesh in desk.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = Finish.metal(Color("35434e"))
	Art.spawn(room, "survival_pack_Radio", plan["items"]["radio"]["at"] - Vector3(0, 0.14, 0), Vector3(0.5, 0.3, 0.25))
	for key in plan["beds"]:
		var at: Vector3 = plan["items"][key]["at"]
		Art.spawn(room, "house_interior_pack_Bed_Single", Vector3(at.x, 0, at.z), Vector3(1.9, 0.65, 0.9))
	var medical_at: Vector3 = plan["items"]["medical"]["at"]
	Art.spawn(room, "survival_pack_FirstAidKit", medical_at + Vector3(0, 0.03, 0), Vector3(0.45, 0.25, 0.3))
	var terminal: Vector3 = plan["items"]["terminal"]["at"]
	Art.spawn(room, "modular_sci_fi_Props_ComputerSmall", Vector3(terminal.x, 0, terminal.z), Vector3(1.0, 1.5, 0.8))
	Art.spawn(room, "cyberpunk_pack_Computer_Large", Vector3(terminal.x - 1.2, 0, terminal.z + 0.4), Vector3(1.1, 1.6, 0.7))
	Art.spawn(room, "cyberpunk_pack_Antenna_1", Vector3(terminal.x + 0.9, 0, terminal.z - 0.5), Vector3(0.35, 1.8, 0.35))
	Art.spawn(room, "cyberpunk_pack_AC", Vector3(-8.2, 0, -4.2), Vector3(0.9, 0.7, 0.5))
	Art.spawn(room, "cyberpunk_pack_AC_Side", Vector3(-8.2, 0, -3.4), Vector3(0.9, 0.7, 0.5))
	Art.spawn(room, "modular_sci_fi_Column_2", Vector3(-4.5, 0, -4.3), Vector3(0.6, 2.6, 0.6))
	Art.spawn(room, "modular_sci_fi_Column_3", Vector3(4.5, 0, -4.3), Vector3(0.7, 2.6, 0.7))
	Art.spawn(room, "house_interior_pack_Carpet_1", Vector3(0.3, 0.02, 0), Vector3(3.4, 0.06, 2.0))
	for chair_offset in [Vector3(-1.4, 0, -0.9), Vector3(1.4, 0, -0.9), Vector3(-1.4, 0, 0.9), Vector3(1.4, 0, 0.9)]:
		Art.spawn(room, "house_interior_pack_Chair_2", table + chair_offset, Vector3(0.55, 0.8, 0.55))
	Art.spawn(room, "house_interior_pack_Bookshelf", Vector3(-8.3, 0, 1.5), Vector3(0.9, 1.8, 0.5))
	Art.spawn(room, "house_interior_pack_Shelf_Large", Vector3(-8.3, 0, 3.2), Vector3(0.9, 1.8, 0.5))
	Art.spawn(room, "house_interior_pack_Houseplant_1", Vector3(8.3, 0, -4.2), Vector3(0.5, 0.7, 0.5))
	Art.spawn(room, "modular_sci_fi_Props_Capsule", Vector3(8.2, 0, 3.5), Vector3(0.9, 1.9, 0.9))
	var supply: Vector3 = plan["items"]["supply"]["at"]
	Art.spawn(room, "modular_sci_fi_Props_Chest", Vector3(supply.x, 0, supply.z), Vector3(1.1, 0.8, 0.8))
	Art.spawn(room, "modular_sci_fi_Props_ContainerFull", Vector3(supply.x + 1.6, 0, supply.z + 0.8), Vector3(1.6, 1.1, 1.0))
	Art.spawn(room, "survival_pack_GasCan", Vector3(supply.x - 0.9, 0, supply.z + 0.5), Vector3(0.4, 0.55, 0.3))
	Art.spawn(room, "survival_pack_PropaneTank", Vector3(supply.x - 0.9, 0, supply.z - 0.3), Vector3(0.4, 0.7, 0.4))
	Art.spawn(room, "survival_pack_Battery_Big", Vector3(supply.x + 0.6, 0.82, supply.z - 0.4), Vector3(0.35, 0.3, 0.25))
	Art.spawn(room, "survival_pack_Pistol_1", Vector3(supply.x - 0.4, 0.82, supply.z + 0.2), Vector3(0.35, 0.15, 0.2))
	Art.spawn(room, "survival_pack_Shotgun_1", Vector3(supply.x + 0.2, 0.82, supply.z + 0.3), Vector3(0.6, 0.15, 0.2))
	Art.spawn(room, "survival_pack_Axe", Vector3(supply.x - 1.4, 0, supply.z - 0.6), Vector3(0.5, 0.7, 0.2))
	Art.spawn(room, "survival_pack_Backpack", Vector3(supply.x + 1.2, 0, supply.z - 0.8), Vector3(0.6, 0.7, 0.4))
	Art.spawn(room, "survival_pack_WaterBottle_1", Vector3(supply.x - 0.2, 0.82, supply.z - 0.2), Vector3(0.18, 0.3, 0.18))
	room._world_label("СНАБЖЕНИЕ • СКЛАД", supply + Vector3(0, 0.65, 0), 22)
	room._world_label("СПАЛЬНЯ • ОТДЫХ", Vector3(-side * 6.5, 2.1, -4.7), 24)
	room.med_label.text = "МЕДОТСЕК • ЗАКРЫТ"
	room.med_gate = room._box(plan["modules"]["medical"]["gate"], (Vector3(0.17, 2, 2.2) if plan["modules"]["medical"]["horizontal"] else Vector3(2.2, 2, 0.17)), Color("33464c"))
	room.door = room.med_gate
	room.med_cover = MeshInstance3D.new()
	room.med_cover.visible = false
	room.add_child(room.med_cover)
	room._world_label("УБЕЖИЩЕ %d • ПЛАН %d" % [room.capacity, plan["variant"] + 1], Vector3(0, 2.2, -5.1), 26)

	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, 3, 0)
	lamp.omni_range = 7
	lamp.light_color = Color("ffcf89")
	lamp.light_energy = 1.4
	room.add_child(lamp)
	Finish.decorate(room)
	Facilities.build(room)
	Ground.build(room)
