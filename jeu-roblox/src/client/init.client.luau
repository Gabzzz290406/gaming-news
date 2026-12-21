--!strict
-- Point d'entrée du client : charge chaque contrôleur de Controllers/ et le démarre.

local controllersFolder = script:WaitForChild("Controllers")

for _, module in controllersFolder:GetChildren() do
	if module:IsA("ModuleScript") then
		local controller = require(module) :: any
		if controller.Start then
			task.spawn(function()
				local ok, err = pcall(controller.Start, controller)
				if not ok then
					warn(`[Client] Start de {module.Name} a échoué : {err}`)
				end
			end)
		end
	end
end
