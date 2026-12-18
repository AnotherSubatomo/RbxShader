-- RbxShader - An ergonomic, robust, and performant fragment shader engine.
-- Learn more about the engine via: https://github.com/AnotherSubatomo/RbxShader

-- Version: 4.0.0-rc.1
-- MIT Licensed | @AnotherSubatomo (GitHub)

-- * This API is not thread-safe.

--!strict
--!optimize 2
--!native

const MUTEX_TAG = "MutexRoot"
const MUTEX_ROOT = script:GetAttribute(MUTEX_TAG) :: string?

if MUTEX_ROOT then
	const MUTEX_INFO = "RbxShader is not thread-safe and is already mutexed at "
	const MUTEX_ERROR = MUTEX_INFO .. MUTEX_ROOT
	error(MUTEX_ERROR, 2)
else
	const INIT_MUTEX_ROOT = tostring(debug.info(1, "sl"))
	script:SetAttribute(MUTEX_TAG, INIT_MUTEX_ROOT)
end

const New = Instance.new
const Clone = Instance.fromExisting
const Vector2 = Vector2.new

const types = require "@self/common"
type SharedMouse = types.SharedMouse
type RenderConfiguration = types.RenderConfiguration
export type ShaderContext = types.ShaderContext

const Client = (game:GetService "Players").LocalPlayer
const Asset = game:GetService "AssetService"
const Message = require "@self/core/Message"
const Registry = require "@self/core/Registry"

const TEMPLATE_WORKER = script.acted.worker

const DEFAULT = {
	InterlaceStep = Vector2(2, 2),
	OriginOffset = Vector2(0, 0), --> by OpenGL convention
	CountDirection = Vector2(1, -1), --> by OpenGL convention
}

const ERROR = {
	ViewWidthNotPositiveInteger = "Given `view_width` is expected to be a positive integer.",
	ViewHeightNotPositiveInteger = "Given `view_height` is expected to be a positive integer.",
	ViewWidthExceedsMaxWidth = "Given `view_width` is expected to be a less than or equal to the initialized max width.",
	ViewHeightExceedsMaxHeight = "Given `view_height` is expected to be a less than or equal to the initialized max height.",
	XCountDirectionIsZero = "Given `count_direction.X` is expected to be a non-zero integer.",
	YCountDirectionIsZero = "Given `count_direction.Y` is expected to be a non-zero integer.",
	XStepsNotPositiveInteger = "Given `x_steps` is expected to be a positive integer.",
	YStepsNotPositiveInteger = "Given `y_steps` is expected to be a positive integer.",
}

const ACTORS = table.create<<Actor>>(8)
const CONTEXT_CONFIG_REGISTRY = table.create<<RenderConfiguration>>(4)
const CONTEXT_IDS_FREE = table.create<<number>>(4)

const function is_not_positive_integer(n: number): (boolean)
	return n < 1 or n // 1 ~= n
end

-- Asserts that the shader is structured properly for consumption.
const function AssertShaderModuleCorrectness(program: ModuleScript): ()
	if typeof(program) ~= "Instance" then error("Given `program` is not an Instance.", 3) end
	if not program:IsA "ModuleScript" then error("Given `program` is not a ModuleScript.", 3) end

	const shader = require(program) :: types.Shader
	if typeof(shader) ~= "table" then error("Given `program` does not return a table value upon requiring.", 3) end
	if typeof(shader.main) ~= "function" then error("Given `program.main` was expected to be a function value.", 3) end

	const configs = shader.CONFIGURATION
	const channels = shader.CHANNELS
	if configs and typeof(configs) ~= "table" then error("Given `program.CONFIGURATION` was expected to be a table value.", 3) end
	if channels and typeof(channels) ~= "table" then error("Given `program.CHANNELS` was expected to be a table value.", 3) end

	const shader_init = shader.init
	const shader_frame = shader.frame
	if shader_init and typeof(shader_init) ~= "function" then error("Given `program.init` was expected to be a function value.", 3) end
	if shader_frame and typeof(shader_frame) ~= "function" then error("Given `program.frame` was expected to be a function value.", 3) end
end

const function AllocateActors(threads: number): ()
	for order = 1, threads do
		const actor = New "Actor"
		const worker = Clone(TEMPLATE_WORKER)
		worker.Name = "Worker@" .. order
		worker.Parent = actor
		ACTORS[order] = actor
	end
end

const function ConstructIndustry(): ()
	const INDUSTRY = New "Folder"
	INDUSTRY.Name = "RbxShaderEngine"
	const MESSAGE_API = script.core.Message
	MESSAGE_API.Parent = INDUSTRY
	const REGISTER_API = script.core.Registry
	REGISTER_API.Parent = INDUSTRY
	for _, actor in ACTORS do
		actor.Parent = INDUSTRY
	end
end

const function WakeUpWorkers(): ()
	for _, actor in ACTORS do
		const worker = actor:FindFirstChildOfClass "LocalScript" :: LocalScript
		worker.Enabled = true
	end
end

const function InitializeWorkers(): ()
	const threads = #ACTORS
	for order, actor in ACTORS do
		Message.send(actor, "init", threads, order)
	end
end

const function RegisterShaderContext(canvas: EditableImage, needed_threads: number): (number)
	const max_size = canvas.Size
	const config: RenderConfiguration = {
		ViewSize = max_size,
		InterlaceStep = DEFAULT.InterlaceStep,
		OriginOffset = DEFAULT.OriginOffset,
		CountDirection = DEFAULT.CountDirection,
	}

	const id = table.remove(CONTEXT_IDS_FREE) or #CONTEXT_CONFIG_REGISTRY + 1
	CONTEXT_CONFIG_REGISTRY[id] = config

	const y_tiles = needed_threads
	const max_height = max_size.Y
	const y_tile_size = max_height // y_tiles
	const y_tile_oversize = max_height - y_tile_size * (y_tiles - 1)

	for y = 1, y_tiles do
		const y_offset = y_tile_size * (y - 1)
		const tile_height = if y == y_tiles then y_tile_oversize else y_tile_size
		const actor = ACTORS[y]
		Message.send(actor, "register", id, canvas, y_offset, tile_height)
	end

	return id
end

-- Retargets the host script which the actors are rooted on. Can fatally error.
const function RBXSHADER_HOST(host: LocalScript, threads: number): ()
	if not host:IsA "LocalScript" then error("Given `host` must be a LocalScript.", 2) end
	if is_not_positive_integer(threads) then error("Given `threads` is expected to be a positive integer.", 2) end

	AllocateActors(threads)
	ConstructIndustry()
	WakeUpWorkers()
	InitializeWorkers()
end

-- Creates a new `ShaderContext` for the given program. Can fatally error.
const function RBXSHADER_NEW(program: ModuleScript, max_size: Vector2): (ShaderContext)
	if is_not_positive_integer(max_size.X) then error("Given `max_size.X` is expected to be a positive integer.", 2) end
	if is_not_positive_integer(max_size.Y) then error("Given `max_size.Y` is expected to be a positive integer.", 2) end
	AssertShaderModuleCorrectness(program)

	const canvas = Asset:CreateEditableImage { Size = max_size }
	const needed_threads = math.min(#ACTORS, max_size.Y)
	const id = RegisterShaderContext(canvas, needed_threads)

	const SharedMouse = SharedTable.new { x = 0, y = 0, z = 0, tracked = false } :: SharedMouse
	Registry.setMouse(id, SharedMouse)

	return table.freeze { ID = id, Canvas = canvas }
end

-- Destroys the `ShaderContext`, rendering it unusable.
const function RBXSHADER_DESTROY(context: ShaderContext): ()
	const id = context.ID
	Message.sendBulk(ACTORS, "stop", id)
	Registry.setMouse(id, nil)
	Registry.setChannels(id, nil)

	CONTEXT_CONFIG_REGISTRY[id] = nil
	table.insert(CONTEXT_IDS_FREE, id)

	context.Canvas:Destroy()

	table.clear(context)
end

-- Stops the shader instance from running.
const function RBXSHADER_STOP(context: ShaderContext): ()
	Message.sendBulk(ACTORS, "stop", context.ID)
end

-- Starts running the instance of a shader.
const function RBXSHADER_START(context: ShaderContext): ()
	Message.sendBulk(ACTORS, "start", context.ID)
end

-- Pauses the instance of a shader.
const function RBXSHADER_PAUSE(context: ShaderContext): ()
	Message.sendBulk(ACTORS, "pause", context.ID)
end

-- Resumes the instance of a shader.
const function RBXSHADER_RESUME(context: ShaderContext): ()
	Message.sendBulk(ACTORS, "resume", context.ID)
end

-- Resizes the view resolution in which the shader is rendered in. Returns an error string if an input is semantically invalid.
const function RBXSHADER_RESIZE(context: ShaderContext, view_width: number, view_height: number): (string?)
	if is_not_positive_integer(view_width) then return ERROR.ViewWidthNotPositiveInteger end
	if is_not_positive_integer(view_height) then return ERROR.ViewHeightNotPositiveInteger end
	const max_size = context.Canvas.Size
	if view_width > max_size.X then return ERROR.ViewWidthExceedsMaxWidth end
	if view_height > max_size.Y then return ERROR.ViewHeightExceedsMaxHeight end
	Message.sendBulk(ACTORS, "resize", context.ID, view_width, view_height)
	return nil
end

-- Reconfigures the orientation of the canvas' coordinate mappings. Returns an error string if an input is semantically invalid.
const function RBXSHADER_REORIENT(context: ShaderContext, offset_origin: Vector2, count_direction: Vector2): (string?)
	if count_direction.X == 0 then return ERROR.XCountDirectionIsZero end
	if count_direction.Y == 0 then return ERROR.YCountDirectionIsZero end
	Message.sendBulk(ACTORS, "reorient", context.ID, offset_origin, count_direction)
	return nil
end

-- Changes the size of the step by which the canvas interlacer operates on.  Returns an error string if an input is semantically invalid.
const function RBXSHADER_REINTERLACE(context: ShaderContext, x_steps: number, y_steps: number): (string?)
	if is_not_positive_integer(x_steps) then return ERROR.XStepsNotPositiveInteger end
	if is_not_positive_integer(y_steps) then return ERROR.YStepsNotPositiveInteger end
	Message.sendBulk(ACTORS, "interlace", context.ID, x_steps, y_steps)
	return nil
end

-- Integrates mouse inputs onto the shader instance. Returns a destructor function or nil if the mouse has already been integrated before.
const function RBXSHADER_INTEGRATE_MOUSE(context: ShaderContext, input_sink: GuiButton): (() -> ()?)
	const config = CONTEXT_CONFIG_REGISTRY[context.ID]
	const view_size = config.ViewSize
	const origin_offset = config.OriginOffset
	const count_direction = config.CountDirection

	const Mouse = Client:GetMouse()
	const SharedMouse = Registry.getMouse(context.ID) :: SharedMouse

	if SharedMouse.tracked then return nil end
	SharedMouse.tracked = true

	local MouseHasBeenClicked = false

	const function MouseUpdater(): ()
		const vs = workspace.CurrentCamera.ViewportSize --@ viewport size (in pixels)
		const eas = input_sink.AbsoluteSize             --@ easel absolute pixel size
		const e = vs - eas                              --@ excess viewport space

		const mpx = Mouse.X + input_sink.AbsolutePosition.X
		const mpy = Mouse.Y + 48 + e.Y / 2
		const mp = Vector2(mpx, mpy)

		const rmp = mp - e                         --@ relative mouse position (to the input sink)
		const prc = (rmp / eas * view_size):Ceil() --@ mouse position relative to canvas size

		-- * account for the pixel mapping
		const vo = origin_offset * view_size       --@ virtual origin
		const vp = vo + count_direction * prc      --@ (the `fragCoord` the mouse is at)
		
		SharedMouse.x = vp.X
		SharedMouse.y = vp.Y

		if MouseHasBeenClicked then
			SharedMouse.z = -1
		end
	end

	local MoveConnection: RBXScriptConnection? = nil

	const function ConnectMoveConnection(): ()
		MouseUpdater()
		MoveConnection = Mouse.Move:Connect(MouseUpdater)
		SharedMouse.z = 1
		
		task.wait()
		MouseHasBeenClicked = true
	end
	
	const function DisconnectMoveConnection(): ()
		if not MoveConnection then return end
		MoveConnection:Disconnect()
		MoveConnection = nil
		SharedMouse.z = 0
		MouseHasBeenClicked = false
	end

	-- Only consider input when the mouse is at the input sink.
	const MouseButton1DownConnection = input_sink.MouseButton1Down:Connect(ConnectMoveConnection)
	const MouseButton1UpConnection = input_sink.MouseButton1Up:Connect(DisconnectMoveConnection)
	const MouseLeaveConnection = input_sink.MouseLeave:Connect(DisconnectMoveConnection)
	const DestroyingConnection = input_sink.Destroying:Connect(DisconnectMoveConnection)

	return function(): ()
		MouseButton1DownConnection:Disconnect()
		MouseButton1UpConnection:Disconnect()
		MouseLeaveConnection:Disconnect()
		DestroyingConnection:Disconnect()
	end
end

return {
	VERSION = vector.create(4, 0, 0),
	DEFAULT = DEFAULT,
	Error = ERROR,

	host = RBXSHADER_HOST,

	new = RBXSHADER_NEW,
	destroy = RBXSHADER_DESTROY,
	stop = RBXSHADER_STOP,
	start = RBXSHADER_START,
	pause = RBXSHADER_PAUSE,
	resume = RBXSHADER_RESUME,

	resize = RBXSHADER_RESIZE,
	reorient = RBXSHADER_REORIENT,
	reinterlace = RBXSHADER_REINTERLACE,

	integrateMouse = RBXSHADER_INTEGRATE_MOUSE,
}