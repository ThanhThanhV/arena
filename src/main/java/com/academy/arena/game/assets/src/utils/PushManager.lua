local PushManager = {}

PushManager.pushImages = {}
PushManager.pushRunnum = {}
PushManager.pushstate = nil

function PushManager:addDelayNodes(handle, delaytime)
	local node = cc.Node:create()
	return node
end

function PushManager.push(cname__)
	if not g_player.id or g_player.id == 0 then
		return
	end
	if g_is_ios_check then
		return
	end
	if not g_manager:find('UIMainHomeTitle') then
		return
	end
	if cname__ == '' or cname__ == nil then
		cname__ = 'APOLLON'
	end
	table.insert(PushManager.pushRunnum, {time = os.time(), cname__ = cname__})

	--print('-----------------------------PushManager 更新红点---------------------------------', 'cname__ = ', cname__)
	if not PushManager.pushstate then
		PushManager.pushstate = true
		PushManager.handlerImages(cname__) --即刻推送一次
		g_delay(1, function()
			PushManager.pushstate = nil
			if #PushManager.pushRunnum > 0 then
				local pushtable = {}
				for i,v in ipairs(PushManager.pushRunnum) do
					if not table.indexOf(pushtable, v.cname__) then
						table.insert(pushtable, v.cname__)
					end
				end
				PushManager.pushRunnum = {{}}
				if table.indexOf(pushtable, 'APOLLON') then
					PushManager.handlerImages('APOLLON')
				else
					for i,_cname in ipairs(pushtable) do
						PushManager.handlerImages(_cname)
					end
				end
			end
		end)
	end
end

function PushManager.handlerImages(cname__)
	if not g_player.id or g_player.id == 0 then
		return
	end
	if g_is_ios_check then
		return
	end
	--print('[PushManager:showReddot]-=-=-=--=-=-=-=-=+-=+-=-=+-=-=+PushManager:showReddot-----+-=-=+-=-=+=-=+----+-=-=+-=+—------[PushManager:showReddot]', 'cname__ = ', cname__)
	local index = 1
	while(PushManager.pushImages[index]) do
		local image = PushManager.pushImages[index]
		if image.parent == nil or image:getParent() == nil then
			table.remove(PushManager.pushImages,index)
		elseif image:getParent() and image.parent.getParent and image.parent:getParent() == nil then
			table.remove(PushManager.pushImages,index)
		else
			if cname__ == "APOLLON" or image.root == cname__ then
				if image.func then
					if image.parent.R_OFF ~= nil and image.parent.R_OFF == true then
						image:hide() --功能未开启
					else
						local needPush,num = image.func(image.pushType, image.args, image.root, image.parent:getName(), image.clickarg)
						if needPush then
							image:show()
							if image.pushType == 5 then
								if num > 99 then
									image.text:setString("...")
								else
									image.text:setString(num)
								end
							end
						else
							image:hide()
						end
					end
				else
					print('[RedDot] -=-=-=-=-=--=-=-=-=-=-=func-=-=-=-=-=-=-=-=-=--= null:', image.root, image.parent:getName(), image.clickarg)
				end
				index = index + 1
			else
				index = index + 1
			end
		end
	end
	table.remove(PushManager.pushRunnum, 1)
end

return PushManager