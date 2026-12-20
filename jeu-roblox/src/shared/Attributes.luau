--!strict
-- Lecture d'attributs avec une valeur par défaut et le bon type.

local Attributes = {}

function Attributes.number(instance: Instance, name: string, default: number): number
	local value = instance:GetAttribute(name)
	return if type(value) == "number" then value else default
end

return Attributes
