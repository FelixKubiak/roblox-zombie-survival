--[[
	ZombieAnimator : fait marcher les zombies (jambes et bras qui balancent).
	Purement visuel et local à chaque joueur : le serveur ne sait rien de ces mouvements
	et aucune règle de jeu n'en dépend.
]]

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local folder = Workspace:WaitForChild("Zombies")

local records = {} -- [model] = { ... }

local function track(model)
	local torso = model:WaitForChild("Torso", 5)
	local root = model:WaitForChild("HumanoidRootPart", 5)
	if not torso or not root then
		return
	end
	records[model] = {
		root = root,
		humanoid = model:FindFirstChildOfClass("Humanoid"),
		rightHip = torso:WaitForChild("Right Hip", 5),
		leftHip = torso:WaitForChild("Left Hip", 5),
		rightShoulder = torso:WaitForChild("Right Shoulder", 5),
		leftShoulder = torso:WaitForChild("Left Shoulder", 5),
		phase = math.random() * math.pi * 2, -- chaque zombie a son propre rythme
	}
end

folder.ChildAdded:Connect(function(model)
	task.spawn(track, model)
end)
for _, model in folder:GetChildren() do
	task.spawn(track, model)
end
folder.ChildRemoved:Connect(function(model)
	records[model] = nil
end)

RunService.RenderStepped:Connect(function(dt)
	for model, record in records do
		local humanoid = record.humanoid
		-- Zombie mort ou joints cassés : on laisse la physique faire tomber le cadavre
		if not model.Parent or not humanoid or humanoid.Health <= 0 or not record.rightHip.Parent then
			records[model] = nil
			continue
		end
		local velocity = record.root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
		local speed = velocity.Magnitude
		local moving = math.clamp(speed / 6, 0, 1)
		record.phase += dt * (3 + speed * 0.7)

		local swing = math.sin(record.phase)
		record.rightHip.Transform = CFrame.Angles(swing * 0.65 * moving, 0, 0)
		record.leftHip.Transform = CFrame.Angles(-swing * 0.65 * moving, 0, 0)
		-- bras tendus qui tremblent un peu, même à l'arrêt
		local sway = math.sin(record.phase * 0.5) * 0.12
		record.rightShoulder.Transform = CFrame.Angles(sway, 0, 0)
		record.leftShoulder.Transform = CFrame.Angles(-sway, 0, 0)
	end
end)
