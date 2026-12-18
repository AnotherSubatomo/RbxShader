-- MIT Licensed | @AnotherSubatomo (GitHub)

--!strict
--!optimize 2
--!native

const Run = game:GetService "RunService"
const Message = require "../core/Message"
const Registry = require "../core/Registry"
const Actor = script:GetActor()

type ABGR8888 = number

if not Actor then error "Worker actor missing." end

Message.bind(Actor, "init", function(threads: number, order: number): ()

end)

Message.bind(Actor, "register", function(shader_id: number, canvas: EditableImage, y_offset: number, tile_height: number): ()

end)

Message.bind(Actor, "stop", function(shader_id: number): ()

end)

Message.bind(Actor, "start", function(shader_id: number): ()

end)

Message.bind(Actor, "pause", function(shader_id: number): ()

end)

Message.bind(Actor, "resume", function(shader_id: number): ()

end)

Message.bind(Actor, "interlace", function(shader_id: number, x_steps: number, y_steps: number): ()

end)

Message.bind(Actor, "resize", function(shader_id: number, view_width: number, view_height: number): ()

end)

Message.bind(Actor, "reorient", function(shader_id: number, offset_origin: Vector2, count_direction: Vector2): ()

end)