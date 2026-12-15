--公会Boss
local UIGuildBoss = class("UIGuildBoss", UIBase)

function UIGuildBoss:onInit()
	self.csbPath = 'res/ccs/UIGuildBoss.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Button_ques, function()
		g_openDlgWithName("UIRule",nil,{98})
	end)
	self:addTouchEventListenerWithType(self.nodes.Button_rank, function()
		g_openDlgWithName('UIGuildBossRank', DlgManager._ui)
	end)
	self:addTouchEventListenerWithType(self.nodes.Button_auction, function()
		g_openDlgWithName('UIGuildAuction', DlgManager._ui)
	end)
	self:addTouchEventListenerWithType(self.nodes.Button_rank_reward, function()
		g_openDlgWithName('UIGuildBossReward', DlgManager._ui)
	end)
	self:addTouchEventListenerWithType(self.nodes.Button_back, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_reward, handler(self, self.clickHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_skill, handler(self, self.clickHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_fight, handler(self, self.clickHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_sweep, handler(self, self.clickHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_book,handler(self,self.clickHandler))
	for i=1,7 do
		local Panel_hero = self.nodes['Panel_hero_'..i]
		Panel_hero.initpos = cc.p(Panel_hero:getPositionX(), Panel_hero:getPositionY())
		Panel_hero:setZOrder(999)
	end
	self.nodes.Text_booked:hide()
	if GuildCache.wboosState == 3  then
		self.nodes.Button_book:hide()
	end	
	self.nodes.Text_book_num:setString(g_tab('TAB_GlobleValue', 10341, 'Value'))
	NetWorkManager.sendMsg(msg_pb.MSGID_GUILDWORLDBOSS_PLAYER_INFO_REQ)
	NetWorkManager.sendMsg(msg_pb.MSGID_GUILDWORLDBOSS_GUILD_PlAYER_LIST_REQ)
end
function UIGuildBoss:midnightRefresh()
	print('00:00刷新')
	-- NetWorkManager.sendMsg(msg_pb.MSGID_GUILDWORLDBOSS_GET_STATUS_REQ)
	-- self:drawUI()
end	
function UIGuildBoss:drawUI(reader)
	for i,v in ipairs(g_tabSrc('TAB_GuildBossLevel')) do
		if v.u_Level[1] <= GuildCache.wboosinfo.world_level and GuildCache.wboosinfo.world_level <= v.u_Level[2] then
			self.demagecf = v
		end
	end
	if not self.boss then
		self.boss = self.nodes.Panel_boss:clone()
		self.boss:setPositionX(self.nodes.Panel_hero_boss:getContentSize().width/2)
		self.boss:setPositionY(0)
		self.nodes.Panel_hero_boss:addChild(self.boss)
		self.nodes.Text_boss = g_seekWidgetByName(self.boss, 'Text_boss')
		local Panel_boss_effect = g_seekWidgetByName(self.boss, 'Panel_boss_effect')
		local effect  = GameEffect.createEffect(self,3,self.demagecf.u_Modeid[1],nil,nil,false,false)
	    effect:addTo(Panel_boss_effect)
	    effect:setScale(0.4)
	    effect:setScaleX(-0.4)
		effect:setPosition(Panel_boss_effect:getContentSize().width/2,Panel_boss_effect:getContentSize().height/2)
		effect:setAnimation(0,"holdon",true)
	end
	if GuildCache.wboosinfo.challenge_count > 0 then
		g_disGray(self.nodes.Button_sweep)
	else
		g_gray(self.nodes.Button_sweep)
	end
	self.starttime = g_getAppointTimestamp(0, 0, 0) + g_tab('TAB_GlobleValue', 10328, 'Value')
	self.endtime = g_getAppointTimestamp(0, 0, 0) + g_tab('TAB_GlobleValue', 10329, 'Value')
	-- g_disGray(self.nodes.Button_book)
	if GuildCache.wboosState == 1 then
		self.nodes.Text_booked:show()
	end	
	if GuildCache.wboosState == 0 and  g_server_time >= self.starttime then
		self.nodes.Button_book:hide()
	end
	if GuildCache.wboosState == 2  then
		self:addReddot(self.__cname, self.nodes.Button_book, -10, -6, handler(self,self.reawardRed), 1, nil)
	end	
	self:addReddot(self.__cname, self.nodes.Button_auction, -10, -6, GuildCache.reddotBossShop, 3, nil)
	-- self:showReddot()
	-- if GameUserDefault.getDayCache(g_player.id.."worldBossAward").value[1] == "1" then
	-- 	self.nodes.Button_book:hide()
	-- end	
	GuildCache.wbooscurdemage = 0
	GuildCache.wboostoldemage = GuildCache.wboosinfo.total_damage
	self.nodes.Text_boss:setString(g_getStrById(3758))
	
	self.nodes.Text_last_num:setString(g_tab("TAB_GlobleValue", 10330, 'Value') - GuildCache.wboosinfo.challenge_count)
	self.nodes.Text_all_num:setString('x'..math.floor(GuildCache.wboosinfo.guild_total_damage / self.demagecf.DemageCoefficient))
	self.nodes.Text_blood_num:setString((GuildCache.wboosinfo.guild_total_damage % self.demagecf.DemageCoefficient..'/'..self.demagecf.DemageCoefficient))
	self.nodes.LoadingBar_blood_1:setPercent(math.min(100, GuildCache.wboosinfo.guild_total_damage % self.demagecf.DemageCoefficient / self.demagecf.DemageCoefficient * 100))
	if not reader then
		self:clickHandler(self.nodes.Button_reward)
	end
	if reader == 'AUTO' then
	else
		self:playerList()
	end
end

function UIGuildBoss:playerList()
	if self.somebodyatt then
		return
	end
	table.sort(GuildCache.wboosplayer, function(a, b)
		if a.total_damage ~= b.total_damage then
			return a.total_damage > b.total_damage
		end
	end)
	local wboosplayer = {}
	table.insert(wboosplayer, GuildCache.wboosme)
	dump(#GuildCache.wboosplayer)
	for i,v in ipairs(GuildCache.wboosplayer) do
		if #wboosplayer < 7 and v.id ~= GuildCache.wboosme.id then
			table.insert(wboosplayer, v)
		end
	end
	for i=1,7 do
		self.nodes['Panel_hero_'..i]:removeAllChildren()
		self.nodes['Panel_hero_'..i].data = nil
	end
	for i,v in ipairs(wboosplayer) do
		if v.modelid and v.modelid > 0 then
			local Panel_hero = self.nodes.Panel_hero:clone()
			local Panel_hero_effect = g_seekWidgetByName(Panel_hero, 'Panel_hero_effect')
			local effect  = GameEffect.createEffect(self,3,g_Modelid(v.modelid),nil,nil,false,false)
		    effect:addTo(Panel_hero_effect)
			effect:setPosition(Panel_hero_effect:getContentSize().width/2,Panel_hero_effect:getContentSize().height/2)
			effect:setAnimation(0,"holdon",true)
			effect:setScale(0.4)
			local Text_player = g_seekWidgetByName(Panel_hero, 'Text_player')
			if v.id == g_player.id then
				Text_player:setColor(cc.c3b(0, 255, 0))
			else
				Text_player:setColor(cc.c3b(255, 255, 255))
			end
			Text_player:setString(v.name)
			self.nodes['Panel_hero_'..i].data = v
			self.nodes['Panel_hero_'..i].hero = effect
			self.nodes['Panel_hero_'..i]:addChild(Panel_hero)
			Panel_hero:setPosition(cc.p(self.nodes['Panel_hero_'..i]:getContentSize().width/2,-self.nodes['Panel_hero_'..i]:getContentSize().height))
		end
	end
end

function UIGuildBoss:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_GUILDWORLDBOSS_PLAYER_CHALLENGE_RESP and reader.returncode == 0 then
		dump(reader)
		self:changePlayer(reader)
	elseif msgid == msg_pb.MSGID_GUILDWORLDBOSS_CHALLENGE_RESP and reader.returncode == 0 then
		self:drawUI(reader)
	elseif msgid == msg_pb.MSGID_GUILDWORLDBOSS_AUTO_CHALLENGE_RESP and reader.returncode == 0 then
		self:drawUI('AUTO')
		g_openDlgWithName('UIGuildBossWin', nil, {award = reader.award, sweep = true, facbosshurt = 0})
		NetWorkManager.sendMsg(msg_pb.MSGID_GUILDWORLDBOSS_PLAYER_INFO_REQ)
		NetWorkManager.sendMsg(msg_pb.MSGID_GUILDWORLDBOSS_GUILD_PlAYER_LIST_REQ)
	elseif msgid == msg_pb.MSGID_GUILDWORLDBOSS_SAVE_DAMAGE_RESP and reader.returncode == 0 then
		self:drawUI('AUTO')
	elseif msgid == msg_pb.MSGID_GUILDWORLDBOSS_GUILD_PlAYER_LIST_RESP and reader.returncode == 0 then
		if not self.somebodyatt then
			self:playerList()
		end
	elseif msgid == msg_pb.MSGID_GUILDWORLDBOSS_PLAYER_INFO_RESP and reader.returncode == 0 then
		self:drawUI()
	elseif msgid == msg_pb.MSGID_GUILDWORLDBOSS_RESERVE_RESP and reader.returncode == 0 then
		self.nodes.Text_booked:show()
		g_openDlgWithName("UISureAgain"):setData( g_getStrById(3884),function()

		end,nil,0,nil,nil,nil,true)	
	elseif msgid == msg_pb.MSGID_GUILDWORLDBOSS_GET_REWARD_RESP and reader.returncode == 0 then
		g_award(reader)
		self:remReddot(self.nodes.Button_book)
		self.nodes.Button_book:hide()
		NetWorkManager.sendMsg(msg_pb.MSGID_GUILDWORLDBOSS_GET_STATUS_REQ)
	elseif 	msgid == msg_pb.MSGID_GUILDWORLDBOSS_GET_STATUS_RESP and reader.returncode == 0 then
		self:drawUI('AUTO')
	end
end

function UIGuildBoss:changePlayer(reader)
	if self.somebodyatt then
		return
	end
	for i=1,7 do
		local Panel_hero = self.nodes['Panel_hero_'..i]
		if Panel_hero.data and Panel_hero.data.id == reader.playerid then
			self.somebodyatt = true
			local hero = Panel_hero.hero
			hero:setAnimation(0,"move",true)
			local delay = cc.DelayTime:create(0.01)
			local move = cc.MoveTo:create(0.2,cc.p(self.nodes.Panel_hero_boss:getPositionX(), self.nodes.Panel_hero_boss:getPositionY()))
			local attckFunc = cc.CallFunc:create(function ()
				hero:setAnimation(0,"att",true)
			end)
			local deatt = cc.DelayTime:create(0.4)
			local attckcall = cc.CallFunc:create(function ()
				hero:setAnimation(0,"move",true)
				hero:setScaleX(-1)
			end)
			local back = cc.MoveTo:create(0.2,Panel_hero.initpos)
			local backcall = cc.CallFunc:create(function ()
				hero:setAnimation(0,"holdon",true)
				hero:setScaleX(1)
				self.somebodyatt = nil
				self:playerList()
			end)
			local seq = cc.Sequence:create(delay,move,attckFunc,deatt,attckcall,back,backcall)
			Panel_hero:runAction(seq)
			break
		end
	end
end

function UIGuildBoss:update()
	if self.starttime then
		if g_server_time <= self.starttime then
			self.nodes.Text_last_time:setString(g_getStrById(3707))
			self.nodes.Text_time:setString(g_getTimeLoadString(self.starttime - g_init_zone_time, nil, true))
		elseif g_server_time <= self.endtime then
			self.nodes.Text_last_time:setString(g_getStrById(3708))
			self.nodes.Text_time:setString(g_getTimeLoadString(self.endtime  - g_init_zone_time, nil, true))
		else
			self.nodes.Text_last_time:setString(g_getStrById(1841))
			self.nodes.Text_time:setString('')
		end
	end
	if g_guildboss_win_args and not g_manager:find('UIGuildBossWin') and not g_manager:find('UIFightData') and not g_manager:find('UIFight') then
		g_openDlgWithName("UIGuildBossWin",DlgManager._tips,g_guildboss_win_args)
	end
end

function UIGuildBoss:clickHandler(sender)
	if sender == self.nodes.Button_reward then
		for i,v in ipairs({self.nodes.Button_reward, self.nodes.Button_skill}) do
			if v == sender then
				v:setBright(false)
				v:getChildren()[1]:setColor(cc.c3b(113,49,11 ))
			else
				v:setBright(true)
				v:getChildren()[1]:setColor(cc.c3b(242,226,176))
			end
		end
		self.nodes.ListView_skill:hide()
		self.nodes.ListView_reward:show()
		self.nodes.ListView_reward:removeAllChildren()
		for i,v in ipairs(self.demagecf.u_Rewards) do
			local item = self.nodes.Panel_item:clone()
			item:addChild(G_ItemAll:icon({configid = v}))
			g_showItemTips(item, {configid = v})
			self.nodes.ListView_reward:pushBackCustomItem(item)
		end

	elseif sender == self.nodes.Button_skill then
		for i,v in ipairs({self.nodes.Button_reward, self.nodes.Button_skill}) do
			if v == sender then
				v:setBright(false)
				v:getChildren()[1]:setColor(cc.c3b(113,49,11 ))
			else
				v:setBright(true)
				v:getChildren()[1]:setColor(cc.c3b(242,226,176))
			end
		end
		self.nodes.ListView_skill:show()
		self.nodes.ListView_skill:removeAllChildren()
		self.nodes.ListView_reward:hide()
		for i,v in ipairs(self.demagecf.u_Skill) do
			local item = self.nodes.Panel_item:clone()
			local localskill = g_tab("TAB_Skill",v)
			item:addChild(Skill:create({skillId = localskill.GroupID,lv = 1,isHide = true,isLock = 0}))
			self:addTouchEventListenerWithType(item,function()
				g_openDlgWithName("UITipsSkill",nil,{localskill.GroupID,1,0})
			end)
			self.nodes.ListView_skill:pushBackCustomItem(item)
		end

	elseif sender == self.nodes.Button_fight then
		if g_server_time <= self.starttime then
			return g_showTipsById(2221)
		end
		if g_tab("TAB_GlobleValue", 10330, 'Value') - GuildCache.wboosinfo.challenge_count <= 0 then
			return g_showTipsById(1991)
		end
		if g_server_time >= self.endtime then
			return g_showTipsById(1841)
		end
		g_openDlgWithNameMore("UILine",DlgManager._ui,{
			line_type = 1,
			_type = GameConst.FIGHT_TYPE_4003,
			rightname = g_getStrById(3758),
		})

	elseif sender == self.nodes.Button_sweep then
		if g_server_time <= self.starttime then
			return g_showTipsById(2221)
		end
		if g_tab("TAB_GlobleValue", 10330, 'Value') - GuildCache.wboosinfo.challenge_count <= 0 then
			return g_showTipsById(1991)
		end
		if g_server_time >= self.endtime then
			return g_showTipsById(1841)
		end
		g_openDlgWithName("UISureAgain"):setData(string.format(g_getStrById(542), GuildCache.wboosinfo.max_damage), function()
			if g_server_time >= self.endtime then
				g_closeDlgWithName('UISureAgain')
				return g_showTipsById(1841)
			end
			NetWorkManager.sendMsg(msg_pb.MSGID_GUILDWORLDBOSS_AUTO_CHALLENGE_REQ)
			g_showTipsById(3820)
		end, nil, 1)
	elseif sender == self.nodes.Button_book then
		-- if GuildCache.wboosState == 1 then
		-- 	return 
		-- end	
		print(GuildCache.wboosme.max_damage,GuildCache.wboosState)
		if GuildCache.wboosme.max_damage <=0 and GuildCache.wboosState == 1 then 
			return g_openTips(g_getStrById(3883))
		end	
		if g_server_time < self.starttime and GuildCache.wboosState == 0 then
			NetWorkManager.sendMsg(msg_pb.MSGID_GUILDWORLDBOSS_RESERVE_REQ)
		end	
		if  g_server_time >= self.starttime and GuildCache.wboosState == 2 then
			NetWorkManager.sendMsg(msg_pb.MSGID_GUILDWORLDBOSS_GET_REWARD_REQ)
		end
	end
end

function UIGuildBoss:reawardRed( ... )
	if   GuildCache.wboosState == 2 then
		return true
	end
end

return UIGuildBoss