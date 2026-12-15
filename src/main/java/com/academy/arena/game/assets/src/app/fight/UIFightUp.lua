local UIFightUp = class("UIFightUp",UIBase)

function UIFightUp:onInit()
	self.csbPath = "res/ccs/UIFightUp.csb"
	self:createNode()
	-- if self._args[3] and self._args[3] == 'dueldisk' then
		
	-- end
	-- display.loadSpriteFrames(g_getdecode("res/plist/UIMyHeroBag.plist"),g_getdecode("res/plist/UIMyHeroBag.png"))
	-- AudioUtils.playEffect("ui/zhanlitisheng.mp3")
	self.fights = {}
	-- local fightpower = 9865674
    -- local lastfightpower = 56486
    -- local fightpower = g_player.fightpower
	-- local lastfightpower = g_player.lastfightpower
	-- self.Panel_add = g_seekWidgetByName(self._root,"Panel_add")
	-- self.x = self.Panel_add:getPositionX()

	self:drawUI()
	
end

function UIFightUp:drawUI( )
	-- if self._args[1] then
	-- 	lastfightpower = self._args[1]
	-- 	fightpower = self._args[2]
	-- end
	local lastfightpower = self._args[1]
	local fightpower    =  self._args[2]
	self:setOpacity(255)
	local fightPower = self.nodes.Panel_up:clone()
	table.insert(self.fights,fightPower)
	local AtlasLabel_num = g_seekWidgetByName(fightPower,"AtlasLabel_num")
	local AtlasLabel_addNum = g_seekWidgetByName(fightPower,"AtlasLabel_addNum")
	local Image_fight_word = g_seekWidgetByName(fightPower,"Image_fight_word")
	AtlasLabel_num:setString(lastfightpower)
	local addNum = fightpower - lastfightpower
	AtlasLabel_addNum:setString("+"..addNum)

	local posX = AtlasLabel_addNum:getContentSize().width/2*0.76 - Image_fight_word:getContentSize().width/2
	AtlasLabel_num:setPositionX(AtlasLabel_num:getPositionX() - posX)
	Image_fight_word:setPositionX(AtlasLabel_num:getPositionX() - AtlasLabel_num:getContentSize().width/2)
	AtlasLabel_addNum:setPositionX(AtlasLabel_num:getPositionX() + AtlasLabel_num:getContentSize().width/2)

	local picId = 16
	if self._args[3] and self._args[3] == 'dueldisk' then
		effectid = 192
		-- Image_fight_word:loadTexture('ui_myherobag_28',1)
	end
	-- Image_fight_word:loadTexture('ui_myherobag_28.png',1)
	print(picId)
	-- g_loadTextureByCode(Image_fight_word,"res/icon/UITitle/title_"..picId..".png",self)

	self:addChild(fightPower)
	local posY = (display.height/2) + 200
	fightPower:setPosition(display.width/2,posY)
	fightPower:setOpacity(0)
	local fadeIn1 = cc.FadeIn:create(0.2)
	local moveTo1 = cc.MoveTo:create(0.2, cc.p(display.width/2, posY + 50))
	local spa1 = cc.Spawn:create(fadeIn1,moveTo1)
	local delay1 = cc.DelayTime:create(1.5)
	local fadeOut2 = cc.FadeOut:create(0.2)
	local moveTo2 = cc.MoveTo:create(0.2, cc.p(display.width/2, posY + 80))
	local spa2 = cc.Spawn:create(fadeOut2,moveTo2)
	local func = cc.CallFunc:create(function ( ... )
		fightPower:removeFromParent()
		table.remove(self.fights,#self.fights)
		if not next(self.fights) then
			self:close()
		end	
	end)
	local seq 	= cc.Sequence:create(spa1,delay1,spa2,func)
	fightPower:runAction(seq)

	-- self.AtlasLabel_addNum_0 = g_seekWidgetByName(self._root,"AtlasLabel_addNum_0")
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
		-- self.Panel_effect_fight = g_seekWidgetByName(self._root,"Panel_effect_fight")
		-- self.Panel_effect_fight:removeAllChildren()
		-- self.Panel_effect_shine = g_seekWidgetByName(self._root,"Panel_effect_shine")

		-- -- self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
		-- local effectid = 16
		-- if self._args[3] and self._args[3] == 'dueldisk' then
		-- 	effectid = 192
		-- 	-- self.nodes.Panel_root:setPositionX(self.nodes.Panel_root:getPositionX() + 50)
		-- end
		-- self.ArmatureNode_fight = GameEffect.createEffect(self,4,effectid,nil,nil,false)
		-- self.ArmatureNode_fight:setPosition(self.Panel_effect_fight:getContentSize().width/2,self.Panel_effect_fight:getContentSize().height/2)
		-- self.ArmatureNode_fight:addTo(self.Panel_effect_fight)
		-- self.ArmatureNode_fight:setAnimation(0,"animation")
		-- -- self.ArmatureNode_shine = g_playUIeffect(1041)
		-- -- self.ArmatureNode_shine:setPosition(self.Panel_effect_shine:getContentSize().width/2,self.Panel_effect_shine:getContentSize().height/2)
		-- -- self.ArmatureNode_shine:addTo(self.Panel_effect_shine)

		-- local num = fightpower--g_getBigNumString(fightpower)

		-- local addNum = fightpower - lastfightpower
		-- print(fightpower,lastfightpower)
		-- -- local len = string.utf8len(num)
		
		-- -- self.strs = {}
		-- -- local str = ""
		-- -- for i=1,len do
		-- -- 	self.strs[i] = string.sub(num,i,i)
		-- -- 	if self.strs[i] == "W" then
		-- -- 		self.strs[i] = "/"
		-- -- 	end
		-- -- 	str = str..self.strs[i]
		-- -- end
		-- -- -- dump(self.strs)
		-- self:stopAllActions()
		-- self.AtlasLabel_addNum:setString("+"..addNum)

		-----
		-- self.AtlasLabel_addNum_0:hide()
		-- self.AtlasLabel_addNum:setString("+"..addNum)
		-- self.AtlasLabel_addNum_0:setString("+"..addNum)
		-- -- self.AtlasLabel_addNum_0:setString("+"..addNum)
		-- self.AtlasLabel_num:setString(lastfightpower)
		-- self.AtlasLabel_num:setOpacity(255)
		-- self.Panel_add:setOpacity(255)
		-- self:stopAllActions()
		-- self.AtlasLabel_num:stopAllActions()
		-- self.Panel_add:stopAllActions()
		-- self.Panel_add:setPositionX(self.x + self.AtlasLabel_num:getContentSize().width/1.2)
		-- -- self:playWindowsActions()
		
		-- local actions = {}
		-- local delay2 = cc.DelayTime:create(0.8)
		-- local delay3 = cc.DelayTime:create(0.8)
		-- local delay4 = cc.DelayTime:create(0.8)
		-- -- local callFunc2 = cc.CallFunc:create(function ( ... )
		-- -- 	self.AtlasLabel_addNum:setString("+"..addNum)
		-- -- 	self.AtlasLabel_addNum_0:setString("+"..addNum)
		-- -- end)

		

		-- -- table.insert( actions, delay2)
		-- -- table.insert( actions, callFunc3)
		-- table.insert( actions, delay2)
		-- for j = 1,5 do
		-- 	local delay = cc.DelayTime:create(0.1)
		-- 	local callFunc = cc.CallFunc:create(function ( ... )
		-- 		local add = math.floor(addNum/5)
		-- 		lastfightpower = lastfightpower + add
		-- 		addNum = addNum - add*j
		-- 		-- self.AtlasLabel_addNum:setString("+"..addNum)
		-- 		-- self.AtlasLabel_addNum_0:setString("+"..addNum)
		-- 		if addNum <= 0 then
		-- 			-- self.AtlasLabel_addNum:hide()
		-- 			-- self.AtlasLabel_addNum_0:hide()
		-- 		end
		-- 		self.AtlasLabel_num:setString(lastfightpower)
				
		-- 	end)
			
		-- 	table.insert( actions, delay)
		-- 	table.insert( actions, callFunc)
		-- end	
		-- local callFunc = cc.CallFunc:create(function ( ... )
		-- 	self.AtlasLabel_num:setString(fightpower)
		-- end)
		-- local callFunc4 = cc.CallFunc:create(function ( ... )
		-- 	self:releaseChildren()
		-- 	self:close()
		-- end	)
		-- local callFunc5 = cc.CallFunc:create(function ( ... )
		-- 	local fOut = cc.FadeOut:create(0.8)
		-- 	self.AtlasLabel_num:runAction(fOut)
		-- end	)
		-- local callFunc6 = cc.CallFunc:create(function ( ... )
		-- 	local fOut = cc.FadeOut:create(0.8)
		-- 	self.ArmatureNode_fight:runAction(fOut)
		-- end	)
		-- local spa2 	= cc.Spawn:create(callFunc5,callFunc6)


		-- table.insert( actions, callFunc)
		-- table.insert( actions, delay4)
		-- table.insert( actions, spa2)
		-- table.insert( actions, delay4)
		-- table.insert( actions, callFunc4)
		
		-- local callFunc3 = cc.CallFunc:create(function ( ... )
			
		-- 	local move = cc.MoveTo:create(0.2,cc.p(self.x - 50,self.Panel_add:getPositionY()))
		-- 	local fOut = cc.FadeOut:create(0.2)
		-- 	local spa 	= cc.Spawn:create(move,fOut)
		-- 	self.Panel_add:runAction(spa)
		-- end)
		-- local seq = cc.Sequence:create(delay3,callFunc3)
		-- local seq2 = cc.Sequence:create(actions)
		-- local spa 	= cc.Spawn:create(seq,seq2)
		-- self:runAction(spa)			
		------
		-- self.ArmatureNode_shine:hide()
		
		-- self.ArmatureNode_fight:getAnimation():playWithIndex(0,-1,-1)
		-- self.ArmatureNode_fight:getAnimation():setMovementEventCallFunc(function (frame,event)
	    --     if event == 0 then
	    --         -- print("play___start",event)
	    --     elseif event == 1 then

	    --     end
		-- end)
		
	-- end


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
    	-- self:releaseChildren()
    	-- self:close()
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