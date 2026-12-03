
-- Bullet callbacks -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- --

local initCallbacks = {
	setVelocity = function(id, bullet, sender)
		bullet.velocity = vmath.rotate(bullet.rotation, vmath.vector3(0, bullet.speed, 0))
	end,
	setOffset = function(id, bullet, sender)
		bullet.position = bullet.position + vmath.rotate(bullet.rotation, vmath.vector3(0, bullet.offset, 0))
	end,
	lifetimeInit = function(id, bullet, sender)
		bullet.lifetime = 2
	end,
	recoil = function(id, bullet, sender)
		local senderVelocity = go.get(sender,"velocity")
		go.set(sender, "velocity", senderVelocity - bullet.velocity * 0.01 * bullet.damage)
	end
}

local updateCallbacks = {
	move = function(id, bullet, dt)
		bullet.position = bullet.position + bullet.velocity * dt
	end,
	lifetime = function(id, bullet, dt)
		bullet.lifetime = bullet.lifetime - dt
		if bullet.lifetime < 0 then
			bullet.destroy = true
		end
	end
}

local impactCallbacks = {
	moveToEdge = function(id, bullet, bullets, event, other_event, type, map, players)
		bullet.position = bullet.position + event.normal * (event.distance + 0.1)
	end,
	bounce = function(id, bullet, bullets, event, other_event, type, map, players)
		if bullet.bounces > 0 and (type == hash("wall") or type == hash("border")) then
			bullet.doNotDestroy = true
			bullet.velocity = bullet.velocity - 2 * vmath.dot(bullet.velocity, event.normal) * event.normal
			bullet.bounces = bullet.bounces - 1
			-- If velocity is directly downwards the rotation will be undefined so add an edge case catch
			if (math.abs(vmath.dot(vmath.normalize(bullet.velocity), vmath.vector3(0, 1, 0))) > 0.999) then
				bullet.rotation = vmath.quat_rotation_z(180)
			else
				bullet.rotation = vmath.quat_from_to(vmath.vector3(0, 1, 0), vmath.normalize(bullet.velocity))
			end
		end
	end,
	damageIfPlayer = function(id, bullet, bullets, event, other_event, type, map, players)
		if type == hash("player_damage") and not go.get(msg.url(nil, other_event.id, "character"), "shieldExport") then
			msg.post(other_event.id, "damage", {damage = bullet.damage})
		elseif type == hash("player_damage") then
			bullet.velocity = -bullet.velocity
			bullet.doNotDestroy = true
		end
	end,
	explode = function(id, bullet, bullets, event, other_event, type, map, players)
		local numberOfRays = 60
		local explosionTime = 0.2
		local from = bullet.position
		local radius = bullet.radius * bullet.damage * 0.01

		local hitIds = {}

		if event.id ~= nil and event.group == hash("player_damage") then
			hitIds[event.id] = true
		end
		if other_event.id ~= nil and other_event.group == hash("player_damage") then
			hitIds[other_event.id] = true
		end
		local explosion = factory.create(msg.url(nil,nil,"explosion-factory"), bullet.position + vmath.vector3(0, 0, 0.6), nil, nil, vmath.vector3(radius * 2, radius * 2, 0))
		print("hitIds")
		pprint(hitIds)
		for i = 0,numberOfRays - 1 do
			local to = bullet.position + vmath.rotate(vmath.euler_to_quat(0, 0, i*360/numberOfRays), vmath.vector3(0,radius * 50,0))
			local result = physics.raycast(from, to, {
				hash("player_damage"),
				hash("wall")
			})
			if result ~= nil and result.group == hash("player_damage") and not go.get(msg.url(nil, result.id, "character"), "shieldExport") and not hitIds[result.id] then
				msg.post(result.id, "damage", {damage = bullet.damage * (1 - result.fraction)})
				hitIds[result.id] = true
			end
		end
		
		timer.delay(explosionTime, false, function () go.delete(explosion) end)
	end
}


-- Bullet callbacks end-- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- --

return {init = initCallbacks, update = updateCallbacks, impact = impactCallbacks}

