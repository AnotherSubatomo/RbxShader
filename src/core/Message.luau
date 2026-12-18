-- Type-strict and type-safe actor messenging wrapper.

--!native
--!optimize 2
--!strict

type SendOptions<ActorType> =
	((actor: ActorType, topic: "init", threads: number, order: number) -> ()) &
	((actor: ActorType, topic: "register", shader_id: number, canvas: EditableImage, y_offset: number, tile_height: number) -> ()) &
	((actor: ActorType, topic: "stop", shader_id: number) -> ()) &
	((actor: ActorType, topic: "start", shader_id: number) -> ()) &
	((actor: ActorType, topic: "pause", shader_id: number) -> ()) &
	((actor: ActorType, topic: "resume", shader_id: number) -> ()) &
	((actor: ActorType, topic: "interlace", shader_id: number, x_steps: number, y_steps: number) -> ()) &
	((actor: ActorType, topic: "resize", shader_id: number, view_width: number, view_height: number) -> ()) &
	((actor: ActorType, topic: "reorient", shader_id: number, offset_origin: Vector2, count_direction: Vector2) -> ())

type BindMethod<Topic, Callback> = (actor: Actor, topic: Topic, callback: Callback) -> (RBXScriptConnection)

type BindOptions =
	BindMethod<"init", (threads: number, order: number) -> ()> &
	BindMethod<"register", (shader_id: number, canvas: EditableImage, y_offset: number, tile_height: number) -> ()> &
	BindMethod<"stop", (shader_id: number) -> ()> &
	BindMethod<"start", (shader_id: number) -> ()> &
	BindMethod<"pause", (shader_id: number) -> ()> &
	BindMethod<"resume", (shader_id: number) -> ()> &
	BindMethod<"interlace", (shader_id: number, x_steps: number, y_steps: number) -> ()> &
	BindMethod<"resize", (shader_id: number, view_width: number, view_height: number) -> ()> &
	BindMethod<"reorient", (shader_id: number, offset_origin: Vector2, count_direction: Vector2) -> ()>

const function SEND(actor: Actor, topic: string, ...: any): ()
	actor:SendMessage(topic, ...)
end

const function SEND_BULK(actors: {Actor}, topic: string, ...: any): ()
	for _, actor in actors do
		actor:SendMessage(topic, ...)
	end
end

const function BIND(actor: Actor, topic: string, callback: (...any) -> ()): (RBXScriptConnection)
	return actor:BindToMessage(topic, callback)
end

return {
	send = SEND :: SendOptions<Actor>,
	sendBulk = SEND_BULK :: SendOptions<{Actor}>,
	bind = BIND :: BindOptions,
}