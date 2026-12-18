
-- Where structured tables shared across scripts of different execution environment are accessed or set.

--!strict
--!optimize 2
--!native

const common = require "../common"
const STRegistry = game:GetService "SharedTableRegistry"

const MOUSE_REF = '@Mouse'
const CHANNELS_REF = '@Channels'

type SharedMouse = common.SharedMouse
type Channels = common.Channels

const function SET_MOUSE(shader_id: number, mouse: SharedMouse?): ()
	STRegistry:SetSharedTable(shader_id..MOUSE_REF, mouse)
end

const function SET_CHANNELS(shader_id: number, channels: Channels?): ()
	STRegistry:SetSharedTable(shader_id..CHANNELS_REF, channels :: SharedTable?)
end

const function GET_MOUSE(shader_id: number): (SharedMouse)
	return STRegistry:GetSharedTable(shader_id..MOUSE_REF) :: SharedMouse
end

const function GET_CHANNELS(shader_id: number): (Channels)
	return STRegistry:GetSharedTable(shader_id..CHANNELS_REF)
end


return {
	setMouse = SET_MOUSE,
	setChannels = SET_CHANNELS,
	getMouse = GET_MOUSE,
	getChannels = GET_CHANNELS,
}