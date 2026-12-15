local UIGuildGame = class("UIGuildGame",UIBase)

function UIGuildGame:onInit()
	self.csbPath = "res/ccs/UIGuildGame.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Text_challenge_reward")
	g_seekWidgetByName(self._root,"Button_back",handler(self,self.close))
	g_seekWidgetByName(self._root,"Button_explain",handler(self,self.openWenhao))
	g_seekWidgetByName(self._root,"Button_get",handler(self,self.getReward))
	g_seekWidgetByName(self._root,"Button_begin_find",handler(self,self.beginFind))
	g_seekWidgetByName(self._root,"Text_title")
	g_seekWidgetByName(self._root,"Text_find1")
	self.Text_find_num = g_seekWidgetByName(self._root,"Text_find_num")
	g_seekWidgetByName(self._root,"Text_find2")
	g_seekWidgetByName(self._root,"Text_find3")
	g_seekWidgetByName(self._root,"Text_find4")
	g_seekWidgetByName(self._root,"Text_now_reward")

	self.Image_find_over = g_seekWidgetByName(self._root,"Image_find_over"):hide()
	g_seekWidgetByName(self._root,"Button_reward",handler(self,self.showRewardInfo))

	g_seekWidgetByName(self._root,"Text_begin_find")
	g_seekWidgetByName(self._root,"Text_refurbish")
	g_seekWidgetByName(self._root,"Text_get")
	g_seekWidgetByName(self._root,"Text_search")
	g_seekWidgetByName(self._root,"Text_free_refurbish")
	g_seekWidgetByName(self._root,"Text_refurbish1")

	self.Panel_item = g_seekWidgetByName(self._root,"Panel_item")
	self.Panel_have_freecount = g_seekWidgetByName(self._root,"Panel_have_freecount")

	self.Panel_effect_decorate = g_seekWidgetByName(self._root,"Panel_effect_decorate")
	local effect = g_playUIeffect(1169)
	effect:setPosition(self.Panel_effect_decorate:getContentSize().width/2,self.Panel_effect_decorate:getContentSize().height/2)
	self.Panel_effect_decorate:addChild(effect)
	self.Image_gem = g_seekWidgetByName(self._root,"Image_gem")
	self.Text_money = g_seekWidgetByName(self._root,"Text_money")

	self.Text_refurbish_num1 = g_seekWidgetByName(self._root,"Text_refurbish_num1")
	self.ListView_rewards = g_seekWidgetByName(self._root,"ListView_rewards")

	self.Panel_find = g_seekWidgetByName(self._root,"Panel_find"):hide()
	self.Panel_change = g_seekWidgetByName(self._root,"Panel_change"):hide()

	self.Button_refurbish = g_seekWidgetByName(self._root,"Button_refurbish",handler(self,self.reBrush))

	self.Text_search_num = g_seekWidgetByName(self._root,"Text_search_num")
	self.Text_refurbish_num = g_seekWidgetByName(self._root,"Text_refurbish_num")
	self.Panel_opens = {}
	for i = 1,6 do
		self.Panel_opens[i] = g_seekWidgetByName(self._root,"Panel_open"..i)
	end
	self.Text_gem = g_seekWidgetByName(self._root, "Text_gem")
	self.Button_add_gem = g_seekWidgetByName(self._root,"Button_add_gem",handler(self,self.addGem))

	self:updateNetInfo()
	self:updateGem()
	NetWorkManager.sendMsg(msg_pb.MSGID_PIKACHU_INFO_REQ)
end

-- TAB_GlobleValue[179] = {30, '寻找皮卡丘购买钻石刷新基础值'}
-- TAB_GlobleValue[180] = {20, '寻找皮卡丘购买钻石刷新成长值'}
-- TAB_GlobleValue[181] = {5, '寻找皮卡丘购买钻石刷新系数'}
-- TAB_GlobleValue[182] = {3, '寻找皮卡丘的寻找次数'}
-- TAB_GlobleValue[183] = {3, '寻找皮卡丘的免费刷新次数'}
-- TAB_GlobleValue[184] = {500, '皮卡丘出现的权重，需要除以10000使用'}
-- TAB_GlobleValue[185] = {100, '皮卡丘出现增长概率'}
function UIGuildGame:updateGem()
	g_setString(self.Text_gem, g_player.diamond)
end

function UIGuildGame:getReward()
	NetWorkManager.sendMsg(msg_pb.MSGID_PIKACHU_AWARD_REQ)
end

function UIGuildGame:reBrush()
	if self.leaveBrushNum == 0 and PikaqiuCache.info.refresh_cost > ItemCache.getItemCount(GameConst.IT_DIAMOND) then
		g_showTipsById(128)
		return
	end
	self.lastFlag = PikaqiuCache.info.pikachu_flag
	self:resetInfo()
	NetWorkManager.sendMsg(msg_pb.MSGID_PIKACHU_REFRESH_REQ)
end

function UIGuildGame:openWenhao()
	g_openDlgWithName("UIGuildRule", nil, {10})
end

function UIGuildGame:beginFind()
	if self.leaveFindNum == 0 and g_player.vipLv < 18 then
		-- g_showTipsById(1249)
		g_openDlgWithName("UISureAgainCommon"):setData(g_getStrById(1917),function ( ... )
			g_openDlgWithName("UIVip")
			self:close()
		end)
		return
	elseif self.leaveFindNum == 0 and g_player.vipLv >=18 then
		g_showTipsById(1249)
		return
	end
	NetWorkManager.sendMsg(msg_pb.MSGID_PIKACHU_FIND_REQ)
end

function UIGuildGame:checkIsFind()
	for i=1,6 do
		if g_isFinishByIndex(PikaqiuCache.info.pikachu_flag,i) then
			return true
		end
	end

	return false
end

function UIGuildGame:resetInfo()
	for i,item in ipairs(self.Panel_opens) do
		if g_isFinishByIndex(self.lastFlag,i) then
		else
			local Image_monster_open = g_seekWidgetByName(item,"Image_monster_open"):hide()
			local Panel_effect_open = g_seekWidgetByName(item,"Panel_effect_open")
			local Image_open = g_seekWidgetByName(item,"Image_open"):hide()
			local Image_close = g_seekWidgetByName(item,"Image_close"):show()
			Panel_effect_open:removeAllChildren()
		end
	end
end

function UIGuildGame:updateNetInfo(_type)
	local pkaqiuNum = 0
	for i,item in ipairs(self.Panel_opens) do
		local Image_monster_open = g_seekWidgetByName(item,"Image_monster_open"):hide()
		local Panel_effect_open = g_seekWidgetByName(item,"Panel_effect_open")
		local Image_open = g_seekWidgetByName(item,"Image_open"):hide()
		local Image_close = g_seekWidgetByName(item,"Image_close"):show()
		
		Panel_effect_open:removeAllChildren()
		if self:checkIsFind() then
			Image_monster_open:show()
			Image_open:show()
			Image_close:hide()
			if _type == 2  then
				local effect = g_playUIeffect(1168)
				effect:getAnimation():playWithIndex(0,-1,0)
				effect:setPosition(Panel_effect_open:getContentSize().width/2,Panel_effect_open:getContentSize().height/2)
				Panel_effect_open:addChild(effect)

				effect:getAnimation():setMovementEventCallFunc(function (frame,event)
					if event == 1 then
						effect:removeFromParent()
						if g_isFinishByIndex(PikaqiuCache.info.pikachu_flag,i) then
							local effect2 = g_playUIeffect(1069)
							effect2:setPosition(Panel_effect_open:getContentSize().width/2,Panel_effect_open:getContentSize().height/2)
							Panel_effect_open:addChild(effect2)
						end
					end
				end)
			elseif _type == 3 then
				if g_isFinishByIndex(self.lastFlag,i) then
					local effect2 = g_playUIeffect(1069)
					effect2:setPosition(Panel_effect_open:getContentSize().width/2,Panel_effect_open:getContentSize().height/2)
					Panel_effect_open:addChild(effect2)
				else
					local effect = g_playUIeffect(1168)
					effect:getAnimation():playWithIndex(0,-1,0)
					effect:setPosition(Panel_effect_open:getContentSize().width/2,Panel_effect_open:getContentSize().height/2)
					Panel_effect_open:addChild(effect)

					effect:getAnimation():setMovementEventCallFunc(function (frame,event)
						if event == 1 then
							effect:removeFromParent()
							if g_isFinishByIndex(PikaqiuCache.info.pikachu_flag,i) then
								local effect2 = g_playUIeffect(1069)
								effect2:setPosition(Panel_effect_open:getContentSize().width/2,Panel_effect_open:getContentSize().height/2)
								Panel_effect_open:addChild(effect2)
							end
						end
					end)
				end
			end
			if g_isFinishByIndex(PikaqiuCache.info.pikachu_flag,i) then
				Image_monster_open:loadTexture("ui_guildgame_7.png",1)
				pkaqiuNum = pkaqiuNum + 1
			else
				local index = math.random(8,12)
				Image_monster_open:loadTexture("ui_guildgame_"..index..".png",1)
			end
		end
	end
	local maxNum = g_getVipData(17).configure_2
	local maxFreeNum = g_tab("TAB_GlobleValue",183,"Value")

	self.leaveFindNum = maxNum - PikaqiuCache.info.find_count
	self.leaveBrushNum = maxFreeNum - PikaqiuCache.info.free_count

	self.Text_search_num:setString((maxNum - PikaqiuCache.info.find_count).."/" .. maxNum)
	self.Text_refurbish_num:setString((maxFreeNum - PikaqiuCache.info.free_count) .. "/" .. maxFreeNum)
	self.Text_refurbish_num1:setString((maxFreeNum - PikaqiuCache.info.free_count) .. "/" .. maxFreeNum)

	if maxNum - PikaqiuCache.info.find_count > 0 then
		self.Text_search_num:setColor(cc.c3b(49,218,104))
	else
		self.Text_search_num:setColor(cc.c3b(255,43,54))
	end

	if maxFreeNum - PikaqiuCache.info.free_count > 0 then 
		self.Text_refurbish_num:setColor(cc.c3b(49,218,104))
	else
		self.Text_refurbish_num:setColor(cc.c3b(255,43,54))
	end

	if maxFreeNum - PikaqiuCache.info.free_count > 0 then 
		self.Text_refurbish_num1:setColor(cc.c3b(49,218,104))
	else
		self.Text_refurbish_num1:setColor(cc.c3b(255,43,54))
	end

	self.Text_money:setString(PikaqiuCache.info.refresh_cost)

	if maxFreeNum - PikaqiuCache.info.free_count == 0 then
		self.Panel_have_freecount:hide()
		self.Image_gem:show()
	else
		self.Panel_have_freecount:show()
		self.Image_gem:hide()
	end
	self.ListView_rewards:removeAllItems()
	if pkaqiuNum > 0 then
		local rewardId = g_tab("TAB_GuildPikaReward",pkaqiuNum,"Reward")
		local rewardData = g_getRewardByDropId(rewardId)
		local rewardDataNum = #rewardData
		local num = 5
		local needCenter = false
		if rewardDataNum < num then
			needCenter = true
		end
		local layout = nil
		local boder = 0 
		local margin = self.ListView_rewards:getItemsMargin()
		local allMargin = (rewardDataNum - 1)*margin
		local boder = (self.ListView_rewards:getContentSize().width - allMargin - self.Panel_item:getContentSize().width*rewardDataNum)/2
		for i,v in ipairs(rewardData) do
			local cell = self.Panel_item:clone():show()
			local Text_num = g_seekWidgetByName(cell,"Text_num")
			g_creatItem(nil,cell,v.itemId)
			Text_num:setString(v.itemNum)
			if needCenter then
				if not layout then
					layout = ccui.Layout:create()
					layout:setContentSize(self.ListView_rewards:getContentSize().width,cell:getContentSize().height)
	  				self.ListView_rewards:addChild(layout)
				end
				local x = (i-1)*(cell:getContentSize().width + margin) + boder
	  			cell:setPosition(cc.p(x,0))
	  			layout:addChild(cell)
	  		else
	  			self.ListView_rewards:pushBackCustomItem(cell)
	  		end
		end
		if num == 6 then
			g_gray(self.Button_refurbish)
		else
			g_disGray(self.Button_refurbish)
		end
		self.Panel_change:hide()
		self.Panel_find:show()
	else
		self.Panel_find:hide()
		self.Panel_change:show()
	end
	self.Text_find_num:setString(pkaqiuNum)
	if _type == 1 then -- 初始
		if pkaqiuNum > 0 then
			self._actions:play("head_text",false)
			self.Image_find_over:show()
		end
	elseif _type == 2 then -- 寻找
		self._actions:play("head_text",false)
		self.Image_find_over:show()
	elseif _type == 3 then -- 刷新
		self._actions:play("head_text",false)
		self.Image_find_over:show()
	elseif _type == 4 then -- 奖励
		self.Image_find_over:hide()
	end
end

function UIGuildGame:showRewardInfo()
	g_openDlgWithName("UIGuildGameReward")
end

function UIGuildGame:addGem()
	if not g_checkFuncOpen(70) then
		return
	end
	g_openDlgWithName("UIActivityRecharge")
	self:close()
end


function UIGuildGame:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_PIKACHU_INFO_RESP then
		-- PikaqiuCache.info.refresh_cost = 0
		-- PikaqiuCache.info.free_count = 0
		-- PikaqiuCache.info.find_count = 0
		-- PikaqiuCache.info.pikachu_flag = 0
		-- dump(PikaqiuCache.info)
		self:updateNetInfo(1)
	elseif msgId == msg_pb.MSGID_PIKACHU_REFRESH_RESP then
		-- PikaqiuCache.info.pikachu_flag = 3
		-- dump(PikaqiuCache.info)
		self:updateNetInfo(3)
	elseif msgId == msg_pb.MSGID_PIKACHU_FIND_RESP then
		-- PikaqiuCache.info.pikachu_flag = 1
		-- dump(PikaqiuCache.info)
		self:updateNetInfo(2)
	elseif msgId == msg_pb.MSGID_PIKACHU_AWARD_RESP then
		-- dump(PikaqiuCache.info)
		-- PikaqiuCache.info.pikachu_flag = 0
		self:updateNetInfo(4)
		if reader.award and #reader.award >0 then
			HistoryCache.checkAward(reader.award)
		end
	elseif msgId == msg_pb.MSGID_PLAYER_UPDATE_RESP then
		self:updateGem()
	end
end

return UIGuildGame