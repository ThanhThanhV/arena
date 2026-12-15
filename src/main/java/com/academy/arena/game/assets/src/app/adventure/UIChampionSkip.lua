local UIChampionSkip = class("UIChampionSkip",UIBase)

function UIChampionSkip:onInit()
	self.csbPath = "res/ccs/UIChampionSkip.csb"
	self:createNode()
	g_seekWidgetByName(self._root, "Panel_touch", handler(self, self.close))
	g_seekWidgetByName(self._root,"Button_sure",handler(self,self.sure))
	g_seekWidgetByName(self._root,"Button_back",handler(self,self.close))
	self.Image_item = g_seekWidgetByName(self._root,"Image_item")
	self.Text_cost_num = g_seekWidgetByName(self._root,"Text_cost_num")
	local cost =  g_tab("TAB_ConquerReward",math.floor( (ConquerCache.floor or 101) / 100),"u_Cost")
	local configid = cost[1][1]
	local num = cost[1][2]
	self.costNum = num
	self.costConfigid = configid
	dump(configid)
	g_loadTextureByCode(self.Image_item,"res/icon/Item/item_"..g_tab("TAB_Item",configid,"Icon")..".png",self)
	self.Text_cost_num:setString(num)
	-- self.effect = GameEffect.createEffect(self,1,42515111014,nil,nil,false,true)
	-- self.effect:setPosition(self.nodes.Panel_effect:getContentSize().width/2,self.nodes.Panel_effect:getContentSize().height/2)
	-- self.effect:addTo(self.nodes.Panel_effect)
	-- self.effect:setAnimation(0,"animation_0",true)
end

function UIChampionSkip:sure()
    -- if math.floor(ConquerCache.floor / 100) == 8 and GameUserDefault.getString(g_player.id .. "champion_skip") ~= "1" then
    --     local str = "ACE层，需要玩家通关一次后才能开启扫荡"
    --     return g_showListTips(str)
    -- end
    if ItemCache.getItemCount(self.costConfigid) < self.costNum then
    	g_showItemNotEnough(self.costConfigid)
    	return
    end
	if g_tab("TAB_GlobleValue",10358,"Value") <= g_player.vipLv then
		self._actions:play("skip",false)
	else
		g_showTipsById(2099)
	end
end

function UIChampionSkip:selfatk(bool)
	if bool then
		GameUserDefault.setString("UIChampionSkip_"..g_player.id,ConquerCache.start_time)
	end
end

function UIChampionSkip:actionsCallBackEventBase(frame)
	local eventName = frame:getEvent()  
    if eventName == "end" then
    	
    	-- if g_manager:find("UIChampion") then
    	-- 	g_manager:find("UIChampion").Button_skip:hide()
    	-- end
    	-- self:close()
    elseif eventName == "skill" then
    	self.nodes.Panel_effect:show()
    	self.effect = GameEffect.createEffect(self,1,42515111016,nil,function()
    		NetWorkManager.sendMsg(msg_pb.MSGID_CONQUER_AUTO_CHALLENGE_REQ)
    		-- self:delayFunc(function ()
    		-- 	self:close()
	    	-- end)
	    end,true,false)
        AudioUtils.playEffect('ui_invasion')

		self.effect:setAnimation(0,"animation_0",false)
		self.effect:setPosition(self.nodes.Panel_effect:getContentSize().width/2,self.nodes.Panel_effect:getContentSize().height/2)
		self.effect:addTo(self.nodes.Panel_effect)
	end  
end

function UIChampionSkip:update()
	
end

function UIChampionSkip:onMessage(msgid,reader)
	if msgid == msg_pb.MSGID_CONQUER_AUTO_CHALLENGE_RESP and reader.returncode == 0 then
		g_openDlgWithName("UIChampionOverElse",nil,{award = reader.award,isSaodang = true})
		self:close()
	end
end
return UIChampionSkip