local STEP_INTERVAL = 80 -- ms between each swing of the spin
local MAX_RADIUS = 2 -- laps: the first hits the adjacent tiles, each next one goes one sqm further out

-- Clockwise ring of the 8 tiles around the caster, starting at north
local SPIN_RING = {
	DIRECTION_NORTH,
	DIRECTION_NORTHEAST,
	DIRECTION_EAST,
	DIRECTION_SOUTHEAST,
	DIRECTION_SOUTH,
	DIRECTION_SOUTHWEST,
	DIRECTION_WEST,
	DIRECTION_NORTHWEST,
}

local RING_INDEX = {}
for index, direction in ipairs(SPIN_RING) do
	RING_INDEX[direction] = index
end

local combat = Combat()
combat:setParameter(COMBAT_PARAM_TYPE, COMBAT_PHYSICALDAMAGE)
combat:setParameter(COMBAT_PARAM_EFFECT, CONST_ME_HITAREA)
combat:setParameter(COMBAT_PARAM_DISTANCEEFFECT, CONST_ANI_WEAPONTYPE)
combat:setParameter(COMBAT_PARAM_BLOCKARMOR, 1)
combat:setParameter(COMBAT_PARAM_USECHARGES, 1)
combat:setArea(createCombatArea({ { 3 } }))

function onGetFormulaValues(player, skill, attack, factor)
	local level = player:getLevel()

	local min = (level / 5) + (skill + attack) * 0.4
	local max = (level / 5) + (skill + attack) * 1.1

	return -min * 1.1, -max * 1.1 -- TODO : Use New Real Formula instead of an %
end

combat:setCallback(CALLBACK_PARAM_SKILLVALUE, "onGetFormulaValues")

-- Cardinal direction the character faces during a given swing
local function getFacing(direction)
	if direction == DIRECTION_NORTHEAST then
		return DIRECTION_NORTH
	elseif direction == DIRECTION_SOUTHEAST then
		return DIRECTION_EAST
	elseif direction == DIRECTION_SOUTHWEST then
		return DIRECTION_SOUTH
	elseif direction == DIRECTION_NORTHWEST then
		return DIRECTION_WEST
	end
	return direction
end

-- Offsets of the square ring at the given radius, clockwise, starting at the tile north of the caster
local function buildRingOffsets(radius)
	local offsets = {}
	for x = 0, radius do
		offsets[#offsets + 1] = { x = x, y = -radius }
	end
	for y = -radius + 1, radius do
		offsets[#offsets + 1] = { x = radius, y = y }
	end
	for x = radius - 1, -radius, -1 do
		offsets[#offsets + 1] = { x = x, y = radius }
	end
	for y = radius - 1, -radius, -1 do
		offsets[#offsets + 1] = { x = -radius, y = y }
	end
	for x = -radius + 1, -1 do
		offsets[#offsets + 1] = { x = x, y = -radius }
	end
	return offsets
end

-- One lap per radius. A ring has 8 * radius tiles, so every lap takes the same 8 swings
local LAPS = {}
for radius = 1, MAX_RADIUS do
	LAPS[radius] = buildRingOffsets(radius)
end
local STEPS_PER_LAP = #SPIN_RING
local TOTAL_STEPS = STEPS_PER_LAP * MAX_RADIUS

local function swingTile(player, origin, offset)
	local position = Position(origin.x + offset.x, origin.y + offset.y, origin.z)
	if not origin:isSightClear(position) then
		return
	end

	local var = {}
	var.instantName = "Whirling Axe"
	var.runeName = ""
	var.type = 2 -- VARIANT_POSITION
	var.pos = position
	combat:execute(player, var)
end

-- Swings one slice of the spin. Stale work (dead, removed or moved caster) is a no-op.
local function spinStep(playerId, origin, startIndex, step, startDirection)
	local player = Player(playerId)
	if not player or player:isRemoved() or player:getHealth() <= 0 then
		return
	end

	if player:getPosition() ~= origin then
		return
	end

	if step > TOTAL_STEPS then
		-- Spin finished: face the original direction again
		player:setDirection(startDirection)
		return
	end

	local lap = math.floor((step - 1) / STEPS_PER_LAP) + 1
	local stepInLap = (step - 1) % STEPS_PER_LAP + 1
	local offsets = LAPS[lap]

	local direction = SPIN_RING[((startIndex + stepInLap - 2) % #SPIN_RING) + 1]
	player:setDirection(getFacing(direction))

	-- The ring starts at north; rotate it so each lap starts in front of the caster
	local tilesPerStep = lap
	local first = ((startIndex - 1) * lap + (stepInLap - 1) * tilesPerStep) % #offsets
	for i = 0, tilesPerStep - 1 do
		swingTile(player, origin, offsets[(first + i) % #offsets + 1])
	end

	addEvent(spinStep, STEP_INTERVAL, playerId, origin, startIndex, step + 1, startDirection)
end

local spell = Spell("instant")

function spell.onCastSpell(creature, var)
	local player = creature and creature:getPlayer() or nil
	if not player then
		return false
	end

	local startDirection = player:getDirection()
	local startIndex = RING_INDEX[startDirection]
	if not startIndex then
		return false
	end

	spinStep(player:getId(), player:getPosition(), startIndex, 1, startDirection)
	return true
end

spell:group("attack")
spell:id(298)
spell:name("Whirling Axe")
spell:words("exori rota")
spell:castSound(SOUND_EFFECT_TYPE_SPELL_BERSERK)
spell:level(60)
spell:mana(180)
spell:isPremium(true)
spell:needDirection(true)
spell:needWeapon(true)
spell:cooldown(8 * 1000)
spell:groupCooldown(2 * 1000)

spell:vocation("berserker;true")
spell:register()
