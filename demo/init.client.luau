
--[=[
	An example that shows how a LocalScript
	would host a shader program with RbxShader.

	Learn more about the engine via:
	https://github.com/AnotherSubatomo/RbxShader
]=]

--!strict
--!optimize 2
--!native

const Client = (game:GetService "Players").LocalPlayer
const RbxShader = require(script:WaitForChild "RbxShader")
const Shaders = script:WaitForChild "shaders"

RbxShader.host(script, 8)

-- Usual test resolution: 276, 184
-- Middle test resolution: 300, 200
-- Stress test resolution: 360, 240
const RESOLUTION = Vector2.new(276, 184)
const SHADER = Shaders.MouseInput
const BLUR = true

const SHADER_CTX = RbxShader.new(SHADER, RESOLUTION)

const SCREEN = Instance.new "ScreenGui"
SCREEN.Parent = Client.PlayerGui
SCREEN.IgnoreGuiInset = true
SCREEN.ResetOnSpawn = false
SCREEN.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

const BACKDROP = Instance.new "Frame"
BACKDROP.BackgroundTransparency = 0
BACKDROP.BackgroundColor3 = Color3.fromRGB()
BACKDROP.Size = UDim2.fromScale(1, 1)
BACKDROP.ZIndex = -1
BACKDROP.Parent = SCREEN

const DISPLAY = Instance.new "ImageButton"
DISPLAY.ResampleMode = if BLUR then Enum.ResamplerMode.Default else Enum.ResamplerMode.Pixelated
DISPLAY.ImageContent = Content.fromObject(SHADER_CTX.Canvas)
DISPLAY.AnchorPoint = Vector2.one * 0.5
DISPLAY.Position = UDim2.fromScale(0.5, 0.5)
DISPLAY.Size = UDim2.fromScale(1, 1)
DISPLAY.BackgroundTransparency = 1
DISPLAY.BorderSizePixel = 0
DISPLAY.Parent = SCREEN

RbxShader.integrateMouse(SHADER_CTX, DISPLAY)

const RATIO = Instance.new "UIAspectRatioConstraint"
RATIO.AspectRatio = RESOLUTION.X / RESOLUTION.Y
RATIO.Parent = DISPLAY

task.wait(3)

RbxShader.start(SHADER_CTX)

task.wait(5)

RbxShader.pause(SHADER_CTX)

task.wait(5)

RbxShader.resume(SHADER_CTX)

task.wait(5)

RbxShader.reinterlace(SHADER_CTX, 2, 2)
RbxShader.reorient(SHADER_CTX, Vector2.new(0, 0), Vector2.new(-1, -1))

task.wait(5)

RbxShader.stop(SHADER_CTX)

task.wait(5)

RbxShader.destroy(SHADER_CTX)