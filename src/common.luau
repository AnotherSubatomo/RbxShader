
-- Common types found across the scripts.

--!strict
--!optimize 2
--!native

export type vec3 = vector
export type vec2 = vector
export type iDate = {number}

-- * Channel types are temporarily an `any` for now
export type Channel = any
export type Channels = any

export type SharedMouse = SharedTable & {x: number, y: number, z: number, tracked: boolean}

export type FragmentOperator<vecn> = (
	fragCoord:   vecn,
	iResolution: vec2,
	iTime:       number,
	iDate:       iDate,
	iMouse:      vec2,
	iChannels:   Channels,
	iTimeDelta:  number
) -> (vec3, number)

export type PerFrame = (
	iTime:     number,
	iDate:     iDate,
	iMouse:    vec2,
	iChannels: Channels
) -> ()

export type PerStart = (iResolution: vec2) -> ()

-- [v3.0.0] You can technically name the buffer to anything now,
-- but it is still recommended to follow the conventional buffer[LETTER]
export type OperatorName = string

export type Shader = {
	read CONFIGURATION:  RenderConfiguration?,
	read CHANNELS:       {any},
	read [OperatorName]: FragmentOperator<vector>,
	read init:           PerStart?,
	read frame:          PerFrame?,
	read main:           FragmentOperator<vec3>
}

export type ShaderContext = {
	read ID: number,
	read Canvas: EditableImage,
}

export type RenderConfiguration = {
	ViewSize: Vector2,
	InterlaceStep: Vector2,
	OriginOffset: Vector2,
	CountDirection: Vector2
}

return true