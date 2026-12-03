local tutorialVocation = CreatureEvent("TutorialVocation")
tutorialVocation:type("extendedopcode")

local TUTORIAL_VOCATION_OPCODE = 201
local vocationIds = {
	knight = VOCATION.ID.KNIGHT,
	paladin = VOCATION.ID.PALADIN,
	sorcerer = VOCATION.ID.SORCERER,
	druid = VOCATION.ID.DRUID,
	monk = VOCATION.ID.MONK,
}

function tutorialVocation.onExtendedOpcode(player, opcode, buffer)
	if opcode ~= TUTORIAL_VOCATION_OPCODE then
		return true
	end

	local vocationId = vocationIds[string.lower(buffer or "")]
	if vocationId then
		applyTutorialVocation(player, vocationId)
	end
	return true
end

tutorialVocation:register()