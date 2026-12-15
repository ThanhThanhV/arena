--公会Boss
local UIGuildBossWin = class("UIGuildBossWin", UIBase)

function UIGuildBossWin:onInit()
	self.csbPath = 'res/ccs/UIGuildBossWin.csb'
	self:createNode()
	-- self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))

	local effect = GameEffect.createEffect(self,4,7,nil,nil,false)
    effect:setPosition(self.nodes.Panel_win_effect:getContentSize().width/2,self.nodes.Panel_win_effect:getContentSize().height/2)
    effect:setAnimation(0,"animation_2",false)
    effect:addTo(self.nodes.Panel_win_effect)

    self.nodes.Text_devotion_num:setString(self._args.facbosshurt)
    self.nodes.Text_hurt_num:setString(GuildCache.wboosinfo.total_damage)
    self.nodes.Text_fight_fun:setString(string.format(g_getStrById(179), g_getStrById(3758)))

    self:addTouchEventListenerWithType(self.nodes.Button_back, handler(self, self.replay))
    self:addTouchEventListenerWithType(self.nodes.Button_sure, handler(self, self.nowsave))
    self:addTouchEventListenerWithType(self.nodes.Button_data, handler(self, self.notes))
    self.nodes.Text_no_list_des:hide()
    self.nodes.Text_no_list_des:setString(g_getStrById(3501))
    if self._args.sweep then
    	self.nodes.Button_data:hide()
    	self.nodes.Text_devotion_num:setString(GuildCache.wboosinfo.max_damage)
    	self.nodes.Text_back:setString(g_getStrById(190))
    	self.nodes.Text_sure:setString(g_getStrById(3859))
    	self.nodes.Text_gold:setString(g_getStrById(3858))
    	self.nodes.Text_reward_tips:setString(g_getStrById(181))
    else
    	local nowdamage = GuildCache.wboosinfo.total_damage + self._args.facbosshurt
    	self._args.award = {}
    	local rewards = {}
    	self.nodes.Text_hurt_num:setString(nowdamage)
    	dump(GuildCache.wboosinfo.award_ids.list)
    	dump(GuildCache.wboosinfo.total_damage)
    	dump(nowdamage)
    	for i,v in ipairs(g_tabSrc('TAB_GuildBossReward')) do
    		if v.u_Damage <= nowdamage and not table.indexOf(GuildCache.wboosinfo.award_ids.list, v.DamageDrop) then
    			local drop = g_getRewardByDropId(v.DamageDrop)
    			for i_,v_ in ipairs(drop) do
    				if not rewards[v_.itemId] then
    					rewards[v_.itemId] = 0
    				end
    				rewards[v_.itemId] = rewards[v_.itemId] + v_.itemNum
    			end
    		end
    	end
    	dump(rewards)
    	for k,v in pairs(rewards) do
    		table.insert(self._args.award, {configid = k, count = v})
    	end
    	self.nodes.Button_data:show()
    	self.nodes.Text_back:setString(g_getStrById(2047))
    	self.nodes.Text_sure:setString(g_getStrById(380))
    	self.nodes.Text_gold:setString(string.format(g_getStrById(1283), ''))
    	self.nodes.Text_reward_tips:setString(g_getStrById(3856))
   		g_guildboss_win_args = self._args
   	end
   	if self._args.award then
   		local aaa = {}
   		for i,v in ipairs(self._args.award) do
   			if not aaa[v.configid] then
   				aaa[v.configid] = 0
   			end
   			aaa[v.configid] = aaa[v.configid] + v.count
   		end
   		local bbb = {}
   		for k,v in pairs(aaa) do
   			table.insert(bbb, {configid = k, count = v})
   		end
   		g_centerDrawAward(bbb,self.nodes.ListView_reward,self.nodes.Panel_item)
   	end
   	if not self._args.award or #self._args.award <= 0 then
   		self.nodes.Text_no_list_des:show()
   		self.nodes.ListView_reward:hide()
   	end
end

function UIGuildBossWin:notes()
	g_openDlgWithName("UIFightData",DlgManager._tips,{notes = self._args.notes,leftName = self._args.leftName,rightName = self._args.rightName,battledata = self._args.battledata})
	-- self:close()
end

function UIGuildBossWin:replay()
	if self._args.sweep then
	else
		if g_server_time >= g_getAppointTimestamp(0, 0, 0) + g_tab('TAB_GlobleValue', 10329, 'Value') then
			g_guildboss_win_args = nil
			self:close()
			return g_showTipsById(1841)
		end
		g_guildboss_win_args = nil
		GuildCache.wbooscurdemage = 0
		GuildCache.wboostoldemage = GuildCache.wboosinfo.total_damage
		g_openDlgWithNameMore("UILine",DlgManager._ui,{
			line_type = 1,
			_type = GameConst.FIGHT_TYPE_4003,
			rightname = g_getStrById(3758),
		})
	end
	self:close()
end

function UIGuildBossWin:nowsave()
	if g_server_time >= g_getAppointTimestamp(0, 0, 0) + g_tab('TAB_GlobleValue', 10329, 'Value') then
		g_guildboss_win_args = nil
		self:close()
		return g_showTipsById(1841)
	end
	if self._args.sweep then
		if g_tab("TAB_GlobleValue", 10330, 'Value') - GuildCache.wboosinfo.challenge_count <= 0 then
			return g_showTipsById(1991)
		end
		g_openDlgWithName("UISureAgain"):setData(string.format(g_getStrById(542), GuildCache.wboosinfo.max_damage), function()
			NetWorkManager.sendMsg(msg_pb.MSGID_GUILDWORLDBOSS_AUTO_CHALLENGE_REQ)
			g_showTipsById(3820)
			self:close()
		end, nil, 1)
	else
		g_guildboss_win_args = nil
		NetWorkManager.sendMsg(msg_pb.MSGID_GUILDWORLDBOSS_SAVE_DAMAGE_REQ)
		g_showTipsById(3819)
		self:close()
	end
end

function UIGuildBossWin:onExit()
	if g_tab("TAB_GlobleValue", 10330, 'Value') - GuildCache.wboosinfo.challenge_count <= 0 then
		g_openDlgWithName("UISureAgain"):setData(g_getStrById(4626),function()

		end,nil,nil,nil,nil,nil,true)
	end
end

return UIGuildBossWin