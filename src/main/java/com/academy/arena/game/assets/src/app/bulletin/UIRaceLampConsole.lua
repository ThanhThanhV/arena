local UIRaceLampConsole = class("UIRaceLampConsole",UIBase)

function UIRaceLampConsole:onInit()
	self.csbPath = "res/ccs/UIRaceLampConsole.csb"
	self:createNode()
	
	self.Image_des = g_seekWidgetByName(self._root,"Image_5")
	
	self.Text_des = g_seekWidgetByName(self._root,"Text_des")
	self.Text_des = g_createRichLabelByCopy(self.Text_des,"",OUTLINE_FLAG,cc.c3b(19,19,19))
	self:hide()
end

function UIRaceLampConsole:playActions()
	if self.isHaveAction then
		return
	end
	
	self:beginRun()
end

function UIRaceLampConsole:update()
	if g_manager:find("UILoading") then
		self:hide()
		return
	end

	if g_manager:find("UIFirstFight") then
		self:hide()
		return
	end

	if g_manager:find("UILoadingFirstFight") then
		self:hide()
		return
	end

	if g_manager:find("UILogin") then
		self:hide()
		return
	end
	self:show()
end

function UIRaceLampConsole:getNowPlayInfo()
	if not g_server_time then
		g_server_time = os.time()
	end
	PlayerCache.consolePushInfo = PlayerCache.consolePushInfo or {}
	for i,v in ipairs(PlayerCache.consolePushInfo) do 
		if g_server_time < v.expiretime and not table.indexof(PlayerCache.readyPlayerId,v.id) then -- 优先没播过的
			return v,i
		end
	end

end

function UIRaceLampConsole:getNextPlayInfo(index)
	for i,v in ipairs(PlayerCache.consolePushInfo) do 
		if g_server_time < v.expiretime and self.lastId ~= v.id then --  顺序
			return v,i
		end
	end

	for i,v in ipairs(PlayerCache.consolePushInfo) do 
		if g_server_time < v.expiretime then --  顺序
			return v,i
		end
	end
end

function UIRaceLampConsole:beginRun()
	local info  = self:getNowPlayInfo()
	if not info then
		info = self:getNextPlayInfo()
	end

	if not info then
		return
	end
	self.lastId = info.id
	table.insert(PlayerCache.readyPlayerId,info.id)
	self._root:show()
	self.isHaveAction = true

	self.Text_des:setString(info.content)
	self.Text_des:formatText()

	local speed = self.Image_des:getContentSize().width / 4

	local width = self.Text_des:getContentSize().width + self.Image_des:getContentSize().width

	local time = width/speed

	local moveAction = cc.MoveBy:create(time,cc.p(-width ,0))

	local call = cc.CallFunc:create(function ()
		self.Text_des:setPositionX(self.Image_des:getContentSize().width)
		-- dump(self.strList)
		self._root:hide()
		if g_server_time > info.expiretime  then
			local indexs = {}
			for i,v in ipairs(PlayerCache.consolePushInfo) do
				if g_server_time > v.expiretime then
					table.insert(indexs,i)
				end
			end
			for i,v in ipairs(indexs) do
				table.remove(PlayerCache.consolePushInfo,v)
			end
		end
		local delay = cc.DelayTime:create(info.interval)
		local call2 = cc.CallFunc:create(function ()
			self.isHaveAction = false
			self:beginRun()
		end)
		local seq = cc.Sequence:create(delay,call2)
		self._root:runAction(seq)
	end)

	local seq = cc.Sequence:create(moveAction,call)
	self.Text_des:runAction(seq)
end

return UIRaceLampConsole