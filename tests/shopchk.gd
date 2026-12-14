extends Node
func _ready() -> void:
	for s in Items.SHOPS:
		for id in Items.SHOPS[s]:
			if Items.def(id).is_empty() and not Items.GOODS.has(id):
				print("BAD ", s, " ", id)
	print("regions ", get_parent().regions.size(), " last ", Story.LAST, " req ", Story.RIFT_REQ, " guardians ", Story.GUARDIANS.size())
	for k in [0, 8, 15, 34, 56, 59]:
		print(k, " ", get_parent().regions[k]["name"], " ", Story.GUARDIANS[k][0], " ch ", get_parent().chapter_of(k))
	get_tree().quit()
