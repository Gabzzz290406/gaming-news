--!strict
-- Point d'entrée du serveur : charge chaque service de Services/,
-- appelle Init() sur tous, puis Start() sur tous.

local servicesFolder = script:WaitForChild("Services")

local services = {}
for _, module in servicesFolder:GetChildren() do
	if module:IsA("ModuleScript") then
		services[module.Name] = require(module) :: any
	end
end

for name, service in services do
	if service.Init then
		local ok, err = pcall(service.Init, service)
		if not ok then
			warn(`[Serveur] Init de {name} a échoué : {err}`)
		end
	end
end

for name, service in services do
	if service.Start then
		task.spawn(function()
			local ok, err = pcall(service.Start, service)
			if not ok then
				warn(`[Serveur] Start de {name} a échoué : {err}`)
			end
		end)
	end
end
