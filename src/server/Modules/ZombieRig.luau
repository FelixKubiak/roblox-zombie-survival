--[[
	ZombieRig : construit un zombie R6 entièrement par code (pas d'asset externe).

	Chaque zombie est un peu différent (peau, vêtements, yeux lumineux, taches de sang,
	bandage), bras tendus vers l'avant. Les articulations (épaules, hanches) sont définies ici
	pour que le client puisse les faire bouger (voir ZombieAnimator).
]]

local ZombieRig = {}

local SKINS = {
	Color3.fromRGB(88, 120, 78),
	Color3.fromRGB(100, 122, 84),
	Color3.fromRGB(82, 108, 88),
	Color3.fromRGB(112, 118, 84),
	Color3.fromRGB(94, 102, 74),
}
local SHIRTS = {
	Color3.fromRGB(62, 78, 96),
	Color3.fromRGB(96, 52, 48),
	Color3.fromRGB(70, 70, 66),
	Color3.fromRGB(54, 66, 50),
	Color3.fromRGB(110, 96, 70),
}
local PANTS = {
	Color3.fromRGB(72, 58, 46),
	Color3.fromRGB(44, 48, 56),
	Color3.fromRGB(60, 52, 50),
}
local EYES = {
	Color3.fromRGB(255, 60, 40),
	Color3.fromRGB(255, 60, 40),
	Color3.fromRGB(255, 200, 60),
}

local ARM_FORWARD = math.rad(80) -- bras tendus devant soi

local function pick(list)
	return list[math.random(1, #list)]
end

local function newPart(name, size, color, cframe, material)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.CFrame = cframe
	return part
end

-- Joint dont on choisit les repères : la pièce 1 se place à part0 * c0 * transform * c1:Inverse()
local function newJoint(name, part0, part1, c0, c1)
	local joint = Instance.new("Motor6D")
	joint.Name = name
	joint.Part0 = part0
	joint.Part1 = part1
	joint.C0 = c0
	joint.C1 = c1
	joint.Parent = part0
	return joint
end

-- Détail décoratif collé à une pièce : ne gêne ni les tirs, ni la physique
local function addDetail(model, host, name, size, offset, color, material)
	local part = newPart(name, size, color, host.CFrame * offset, material)
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = host
	weld.Part1 = part
	weld.Parent = part
	part.Parent = model
	return part
end

function ZombieRig.build()
	local model = Instance.new("Model")
	model.Name = "Zombie"

	local skin, shirt, pants = pick(SKINS), pick(SHIRTS), pick(PANTS)
	local origin = CFrame.new(0, 3, 0)
	local root = newPart("HumanoidRootPart", Vector3.new(2, 2, 1), skin, origin)
	root.Transparency = 1
	local torso = newPart("Torso", Vector3.new(2, 2, 1), shirt, origin, Enum.Material.Fabric)
	local head = newPart("Head", Vector3.new(2, 1, 1), skin, origin * CFrame.new(0, 1.5, 0))
	local rightArm = newPart("Right Arm", Vector3.new(1, 2, 1), skin, origin)
	local leftArm = newPart("Left Arm", Vector3.new(1, 2, 1), skin, origin)
	local rightLeg = newPart("Right Leg", Vector3.new(1, 2, 1), pants, origin, Enum.Material.Fabric)
	local leftLeg = newPart("Left Leg", Vector3.new(1, 2, 1), pants, origin, Enum.Material.Fabric)

	for _, part in { root, torso, head, rightArm, leftArm, rightLeg, leftLeg } do
		part.Parent = model
	end

	-- Articulations : épaules = rotation autour de l'axe X du torse (bras qui montent vers l'avant),
	-- hanches = rotation autour de l'axe X (jambes qui avancent / reculent)
	newJoint("RootJoint", root, torso,
		CFrame.new(0, 0, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0),
		CFrame.new(0, 0, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0))
	newJoint("Neck", torso, head,
		CFrame.new(0, 1, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0),
		CFrame.new(0, -0.5, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0))
	newJoint("Right Shoulder", torso, rightArm,
		CFrame.new(1, 0.5, 0) * CFrame.Angles(ARM_FORWARD, 0, 0), CFrame.new(-0.5, 0.5, 0))
	newJoint("Left Shoulder", torso, leftArm,
		CFrame.new(-1, 0.5, 0) * CFrame.Angles(ARM_FORWARD, 0, 0), CFrame.new(0.5, 0.5, 0))
	newJoint("Right Hip", torso, rightLeg, CFrame.new(0.5, -1, 0), CFrame.new(0, 1, 0))
	newJoint("Left Hip", torso, leftLeg, CFrame.new(-0.5, -1, 0), CFrame.new(0, 1, 0))

	-- On place les membres dans leur pose de départ (utile avant que les joints ne le fassent)
	for _, joint in torso:GetChildren() do
		if joint:IsA("Motor6D") and joint.Part1 ~= head then
			joint.Part1.CFrame = torso.CFrame * joint.C0 * joint.C1:Inverse()
		end
	end

	-- Visage : yeux lumineux et bouche ensanglantée (à la place du sourire par défaut)
	local eyeColor = pick(EYES)
	addDetail(model, head, "EyeLeft", Vector3.new(0.3, 0.18, 0.05), CFrame.new(-0.42, 0.12, -0.52), eyeColor, Enum.Material.Neon)
	addDetail(model, head, "EyeRight", Vector3.new(0.3, 0.18, 0.05), CFrame.new(0.42, 0.12, -0.52), eyeColor, Enum.Material.Neon)
	addDetail(model, head, "Mouth", Vector3.new(0.9, 0.2, 0.05), CFrame.new(0, -0.25, -0.52), Color3.fromRGB(58, 10, 10))

	-- Vêtements abîmés : taches de sang, déchirure qui laisse voir la peau, bandage
	addDetail(model, torso, "BloodStain", Vector3.new(0.9, 0.7, 0.05),
		CFrame.new(math.random() - 0.5, math.random() * 0.8 - 0.3, -0.52), Color3.fromRGB(96, 14, 14))
	addDetail(model, torso, "TornShirt", Vector3.new(0.7, 0.5, 0.05),
		CFrame.new((math.random() - 0.5) * 0.8, -0.65, -0.52), skin)
	local bandagedArm = math.random() < 0.5 and rightArm or leftArm
	addDetail(model, bandagedArm, "Bandage", Vector3.new(1.06, 0.4, 1.06),
		CFrame.new(0, -0.1, 0), Color3.fromRGB(176, 168, 140), Enum.Material.Fabric)
	addDetail(model, math.random() < 0.5 and rightLeg or leftLeg, "TornPants", Vector3.new(1.04, 0.7, 1.04),
		CFrame.new(0, -0.65, 0), skin)

	model.PrimaryPart = root

	local humanoid = Instance.new("Humanoid")
	humanoid.RigType = Enum.HumanoidRigType.R6
	humanoid.DisplayName = "Zombie"
	humanoid.NameDisplayDistance = 0
	humanoid.Parent = model

	return model
end

return ZombieRig
