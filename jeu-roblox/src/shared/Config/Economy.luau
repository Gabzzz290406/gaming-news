--!strict
-- Prix et améliorations.

local Economy = {}

Economy.StartingMoney = 50

-- Enclos : nombre de places au départ, maximum, et prix d'une place de plus.
-- Les œufs qui couvent prennent aussi une place.
Economy.StartingSlots = 6
Economy.MaxSlots = 30
function Economy.SlotPrice(currentSlots: number): number
	return math.floor(100 * 1.55 ^ (currentSlots - Economy.StartingSlots))
end

-- Sac : combien d'œufs on peut porter en même temps.
Economy.Bags = {
	{ Name = "Petit sac", Price = 0, Capacity = 3 },
	{ Name = "Besace", Price = 500, Capacity = 5 },
	{ Name = "Sac d'aventurier", Price = 6000, Capacity = 8 },
	{ Name = "Grand sac", Price = 80000, Capacity = 12 },
	{ Name = "Sac sans fond", Price = 1000000, Capacity = 18 },
}

-- Bottes : vitesse de marche en plus.
Economy.Boots = {
	{ Name = "Sabots", Price = 0, Bonus = 0 },
	{ Name = "Bottes de course", Price = 800, Bonus = 3 },
	{ Name = "Bottes de vent", Price = 10000, Bonus = 6 },
	{ Name = "Bottes éclair", Price = 150000, Bonus = 9 },
	{ Name = "Bottes célestes", Price = 2000000, Bonus = 12 },
}

-- Vitesse : base, perte par point de poids porté, et plancher (en fraction).
Economy.BaseWalkSpeed = 16
Economy.SlowPerWeight = 0.05
Economy.MinSpeedFactor = 0.4

-- Revendre une créature rapporte ce nombre de secondes de son gain.
Economy.SellSeconds = 30

return Economy
