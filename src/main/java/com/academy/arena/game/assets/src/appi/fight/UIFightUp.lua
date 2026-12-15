local UIFightUp = class("UIFightUp",UIBase)

function UIFightUp:onInit()
	self.csbPath = "res/ccs/UIFightUp.csb"
	self:createNode()
	-- AudioUtils.playEffect("ui/zhanlitisheng.mp3")

	-- local fightpower = 9865674
    -- local lastfightpower = 56486
    -- local fightpower = g_player.fightpower
	-- local lastfightpower = g_player.lastfightpower
	if self._args[1] then
		lastfightpower = self._args[1]
		fightpower = self._args[2]
	end
	self.AtlasLabel_num = g_seekWidgetByName(self._root,"AtlasLabel_num")
	self.AtlasLabel_addNum = g_seekWidgetByName(self._root,"AtlasLabel_addNum")
	self.AtlasLabel_addNum_0 = g_seekWidgetByName(self._root,"AtlasLabel_addNum_0")
	-- if g_is_ios_check then
		
	-- 	-- self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	-- 	self.ArmatureNode_fight = g_seekWidgetByName(self._root,"ArmatureNode_fight")
	-- 	self.ArmatureNode_shine = g_seekWidgetByName(self._root,"ArmatureNode_shine")

	-- 	local num = fightpower--g_getBigNumString(g_player.fightpower)

	-- 	local addNum = fightpower - lastfightpower
	-- 	-- local len = string.utf8len(num)
		
	-- 	-- self.strs = {}
	-- 	-- local str = ""
	-- 	-- for i=1,len do
	-- 	-- 	self.strs[i] = string.sub(num,i,i)
	-- 	-- 	if self.strs[i] == "W" then
	-- 	-- 		self.strs[i] = "/"
	-- 	-- 	end
	-- 	-- 	str = str..self.strs[i]
	-- 	-- end
	-- 	-- -- dump(self.strs)
	-- 	self.AtlasLabel_addNum:setString("+"..addNum)
	-- 	self.AtlasLabel_addNum_0:setString("+"..addNum)
	-- 	self.AtlasLabel_num:setString(lastfightpower)
		
	-- 	self.Panel_add = g_seekWidgetByName(self._root,"Panel_add")
	-- 	self.Panel_add:setPositionX(self.Panel_add:getPositionX() + self.AtlasLabel_num:getContentSize().width)
	-- 	self.ArmatureNode_shine:hide()
		
	-- 	self.ArmatureNode_fight:getAnimation():playWithIndex(0,-1,-1)
	-- 	self.ArmatureNode_fight:getAnimation():setMovementEventCallFunc(function (frame,event)
	--         if event == 0 then
	--             -- print("play___start",event)
	--         elseif event == 1 then

	--         end
	-- 	end)
		
	-- else
		self.Panel_effect_fight = g_seekWidgetByName(self._root,"Panel_effect_fight")
		self.Panel_effect_shine = g_seekWidgetByName(self._root,"Panel_effect_shine")

		-- self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))

		self.ArmatureNode_fight = GameEffect.createEffect(self,4,16)
		self.ArmatureNode_fight:setPosition(self.Panel_effect_fight:getContentSize().width/2,self.Panel_effect_fight:getContentSize().height/2)
		self.ArmatureNode_fight:addTo(self.Panel_effect_fight)
		self.ArmatureNode_fight:setAnimation(0,"animation",true)
		-- self.ArmatureNode_shine = g_playUIeffect(1041)
		-- self.ArmatureNode_shine:setPosition(self.Panel_effect_shine:getContentSize().width/2,self.Panel_effect_shine:getContentSize().height/2)
		-- self.ArmatureNode_shine:addTo(self.Panel_effect_shine)

		local num = fightpower--g_getBigNumString(fightpower)

		local addNum = fightpower - lastfightpower
		-- local len = string.utf8len(num)
		
		-- self.strs = {}
		-- local str = ""
		-- for i=1,len do
		-- 	self.strs[i] = string.sub(num,i,i)
		-- 	if self.strs[i] == "W" then
		-- 		self.strs[i] = "/"
		-- 	end
		-- 	str = str..self.strs[i]
		-- end
		-- -- dump(self.strs)
		self.AtlasLabel_addNum:setString("+"..addNum)
		self.AtlasLabel_addNum_0:setString("+"..addNum)
		self.AtlasLabel_num:setString(lastfightpower)
		
		self.Panel_add = g_seekWidgetByName(self._root,"Panel_add")
		self.Panel_add:setPositionX(self.Panel_add:getPositionX() + self.AtlasLabel_num:getContentSize().width/1.2)
		-- self.ArmatureNode_shine:hide()
		
		-- self.ArmatureNode_fight:getAnimation():playWithIndex(0,-1,-1)
		-- self.ArmatureNode_fight:getAnimation():setMovementEventCallFunc(function (frame,event)
	    --     if event == 0 then
	    --         -- print("play___start",event)
	    --     elseif event == 1 then

	    --     end
		-- end)
		
	-- end
	self:playWindowsActions()
	print("--------战斗力提升")
	AudioUtils.playEffect('ui_herolevelup')
end

function UIFightUp:playWindowsActions()
	print("-----播放战力动画")
	self._actions:play("show_fight",false)
end

function UIFightUp:actionsCallBackEventBase(frame)
	local eventName = frame:getEvent() 
    if eventName == "show_shine" then
    	-- self.ArmatureNode_shine:show()
    	-- self.ArmatureNode_shine:getAnimation():playWithIndex(0,-1,-1)
    elseif eventName == "fade_end" then
    	self:releaseChildren()
    	self:close()
   	end
end

function UIFightUp:releaseChildren()
	-- if self.ArmatureNode_fight then
	-- 	self.ArmatureNode_fight:destroy()
	-- 	self.ArmatureNode_fight = nil
	-- end
	g_realease_heroup_uieffect()
end

return UIFightUp