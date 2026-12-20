--!strict
-- Prix et améliorations.

local Economy = {}

Economy.StartingMoney = 50

-- Enclos : nombre de places au départ, maximum, et prix d'une place de plus.
Economy.StartingSlots = 6
Economy.MaxSlots = 30
function Economy.SlotPrice(currentSlots: number): number
	return math.floor(100 * 1.55 ^ (currentSlots - Economy.StartingSlots))
end

-- Filet : chaque niveau réduit le temps de capture.
Economy.Nets = {
	{ Name = "Filet en ficelle", Price = 0, CaptureFactor = 1 },
	{ Name = "Filet renforcé", Price = 600, CaptureFactor = 0.8 },
	{ Name = "Filet en soie", Price = 8000, CaptureFactor = 0.65 },
	{ Name = "Filet étoilé", Price = 120000, CaptureFactor = 0.5 },
	{ Name = "Filet légendaire", Price = 1500000, CaptureFactor = 0.35 },
}

-- Revendre une créature rapporte ce nombre de secondes de son gain.
Economy.SellSeconds = 30

return Economy
