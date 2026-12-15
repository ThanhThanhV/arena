local UIAdventureRebirthFight = class("UIAdventureRebirthFight",UIBase)

function UIAdventureRebirthFight:onInit( ... )
	self.csbPath = 'res/ccs/UIAdventureRebirthFight.csb'
	self:createNode()
	g_seekWidgetByName(self._root,"Button_back",handler(self,self.close))
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.boss = self._args.boss
	self.data = self._args.data
	self.upStr = g_getStrById(4041)
	self.Button_challenge = g_seekWidgetByName(self._root,"Button_challenge",handler(self,self.changeType))
	self.Button_rank = g_seekWidgetByName(self._root,"Button_rank",handler(self,self.changeType))
    self.Button_fight = g_seekWidgetByName(self._root,"Button_fight",handler(self,self.fight))
	self.Image_no_list = g_seekWidgetByName(self._root,"Image_no_list")
	self.Text_wait = g_seekWidgetByName(self._root,"Text_wait"):setString(g_getStrById(4521)):hide()
	self.times = g_tab("TAB_GlobleValue",10360,"Value")
	self.rankDaat = {}
	for i,v in ipairs(g_tabSrc("TAB_RebornBossRank")) do
		if self.boss.RankAwardID == v.RankID then
			table.insert(self.rankDaat,v)
		end	
	end
	self.Text_fight = self.nodes.Text_fight
	self.nodes.Text_hero_tips:setString(self.boss.s_Des)
	self:changeType(self.Button_challenge)
	-- dump(self.rankDaat)
end

function UIAdventureRebirthFight:changeType( sender )
	if sender == self.Button_challenge then
		self.Button_challenge:setBright(false)
		self.Button_rank:setBright(true)
		self.nodes.Panel_challenge:show()
		self.nodes.Panel_rank_list:hide()
		self.nodes.Text_challenge:setColor(g_convertColor('#71310b'))
		self.nodes.Text_rank:setColor(g_convertColor('#f2e2b0'))
		self:drawChangeUI()
	else
		self.Button_rank:setBright(false)
		self.Button_challenge:setBright(true)
		self.nodes.Panel_challenge:hide()
		self.nodes.Panel_rank_list:show()
		-- self.nodes.Text_rank:setColor(cc.c3b(255,255,255))
		-- self.nodes.Text_challenge:setColor(cc.c3b(255,232,115))
		self.nodes.Text_rank:setColor(g_convertColor('#71310b'))
		self.nodes.Text_challenge:setColor(g_convertColor('#f2e2b0'))
		local reader = rebornboss_pb.MSG_REBORNBOSS_RANK_REQ()
		reader.playerid							= g_player.id
		reader.boss_id							= self.data.boss_id
		reader.server_id						= g_player.serverid
		NetWorkManager.sendMsg(msg_pb.MSGID_REBORNBOSS_RANK_REQ,reader)
	end	
end

function UIAdventureRebirthFight:onMessage(msgid,reader)
	if msgid == msg_pb.MSGID_REBORNBOSS_RANK_RESP  and reader.returncode == 0 then
		self:drawRank()
		print("11111111111111")
	end	
end

function UIAdventureRebirthFight:drawChangeUI( ... )
	if not self.ListView_first_reward then
		self.Text_hero_name = g_seekWidgetByName(self._root,"Text_hero_name")
		self.Text_hero_level = g_seekWidgetByName(self._root,"Text_hero_level")
		self.LoadingBar_blood = g_seekWidgetByName(self._root,"LoadingBar_blood")
		self.Text_blood = g_seekWidgetByName(self._root,"Text_blood")
		self.ListView_first_reward = g_seekWidgetByName(self._root,"ListView_first_reward")
		self.Panel_109 = g_seekWidgetByName(self._root,"Panel_109")
		self.Panel_hero_effect = g_seekWidgetByName(self._root,"Panel_hero_effect")
		self.myRank = self.nodes.Panel_rank
		
		local Image_rank_num = g_seekWidgetByName(self.myRank,"Image_rank_num")
		local Text_rank_num = g_seekWidgetByName(self.myRank,"Text_rank_num")
		local Text_player_name = g_seekWidgetByName(self.myRank,"Text_player_name")
		Text_player_name:setString(g_player.name)		
		local Text_186 = g_seekWidgetByName(self.myRank,"Text_186")
		local ListView_reward = g_seekWidgetByName(self.myRank,"ListView_reward")
		local Panel_head = g_seekWidgetByName(self.myRank,"Panel_head")
	   	local Image_head = g_seekWidgetByName(Panel_head, 'Image_head')
	   	local Image_rank_bg = g_seekWidgetByName(self.myRank,"Image_rank_bg")
	   	Text_186:setString(self.data.total_hurt)
		g_setPlayerIcon(self,Image_head, g_player.configid, g_player.head_frame, nil, g_player.lv)
		local rank = self.data.rank
		if not rank or rank == 0 then
			Image_rank_num:hide()
			Text_rank_num:setString(g_getStrById(624))
			g_loadTextureByCode(Image_rank_bg,"res/icon/UIRank/rank_black_".. 4 ..".png",self)
		else	
			if rank < 4 then
				Image_rank_num:show()
				Text_rank_num:hide()
				Image_rank_num:loadTexture("number_"..rank..".png",1)
				g_loadTextureByCode(Image_rank_bg,"res/icon/UIRank/rank_black_"..rank..".png",self)
			else
				Image_rank_num:hide()
				Text_rank_num:show()
				-- g_loadTextureByCode(Image_rank_bg,"res/icon/UIRank/rank_black_".. 4 ..".png",self)
				Text_rank_num:setString(rank)
			end	
			local dropId = 0
			for i,v in ipairs(self.rankDaat) do
				if v.u_Rank[1]>= rank and v.u_Rank[2] <= rank then
					dropId = v.Drop
					break
				end	
			end
			print("11111111111111",dropId)
			local changeAward = g_getRewardByDropId(dropId)
			dump(changeAward)
			for i,v in ipairs(changeAward) do
				local Panel_item = self.nodes.Panel_item:clone()
				v.count = v.itemNum
		        g_showItemTips(Panel_item, {configid = v.configid, netData = v})
		        local nitem = G_ItemAll:icon({configid = v.configid, netData = v})
		        Panel_item:addChild(nitem)
		       	ListView_reward:addChild(Panel_item)
			end
		end	
		-- dump(self._args.index)
		-- dump(self.boss)
		-- self.Panel_109:addChild(self.myRank)
		self:drawBoss()
		local KillDrop = self.boss.KillDrop
		local award = g_getRewardByDropId(KillDrop)
		dump(award)
		local rewardDataNum = #award
	    local margin = self.ListView_first_reward:getItemsMargin()
	    local allMargin = (rewardDataNum - 1)*margin
	    local boder = (self.ListView_first_reward:getContentSize().width - allMargin - self.nodes.Panel_item:getContentSize().width*rewardDataNum)/2
	    local layout = nil
	    self.ListView_first_reward:removeAllChildren()
	    for i,v in ipairs(award) do
	        local Panel_item = self.nodes.Panel_item:clone()
	        v.count = v.itemNum
	        g_showItemTips(Panel_item, {configid = v.configid, netData = v})
	        local nitem = G_ItemAll:icon({configid = v.configid, netData = v})
	        Panel_item:addChild(nitem)
	        local Panel_root = g_seekWidgetByName(nitem,"Panel_root")
	        if not layout then
	            layout = ccui.Layout:create()
	            layout:setContentSize(self.ListView_first_reward:getContentSize().width,self.nodes.Panel_item:getContentSize().height)
	            self.ListView_first_reward:addChild(layout)
	        end
	        local x = (i-1)*(Panel_root:getContentSize().width + margin) + boder
	        Panel_item:setPosition(cc.p(x,0))
	        layout:addChild(Panel_item)
	    end


	    self.Text_last_time_num = g_seekWidgetByName(self._root,"Text_last_time_num")
	    self.Text_last_time_num:hide()
	    self.nodes.Text_all_num:hide()
	    self.Text_last_time_num:setString(g_manager:find("UIAdventureRebirth").times - RebirthCache.challenge_num)
	    self.Text_fight:setString(g_getStrById(98).."("..g_manager:find("UIAdventureRebirth").times - RebirthCache.challenge_num..")")
	    self.Text_last_time_tips = g_seekWidgetByName(self._root,"Text_last_time_tips")
	    self.nodes.Text_last_time:hide()

	    if RebirthCache.recovery_time and RebirthCache.recovery_time ~= 0 then
			self.nodes.Text_last_time_tips:hide()
		else
			self.nodes.Text_last_time_tips:hide()	
		end	
	end	
end

function UIAdventureRebirthFight:drawBoss( ... )
	self.Panel_hero_effect:removeAllChildren()
	g_disGray(self.nodes.Button_fight)
	if self.times - RebirthCache.challenge_num <= 0 then
		g_gray(self.nodes.Button_fight)
	end	
	self.nodes.Text_fight_time:hide()
	self.nodes.Text_last_time_tips:hide()
	if self.data.current_hp <= 0 then
		local effect = GameEffect.createEffect(self,4,251,nil,function (  )
			local effect = GameEffect.createEffect(self,4,251,nil,function (  )
				
			end,false)
			effect:setScale(0.7)
			effect:addTo(self.Panel_hero_effect)
			effect:setPosition(self.Panel_hero_effect:getContentSize().width/2,0)
			effect:setAnimation(0,"animation_hold_"..self._args.index ,true)
		end,true)
		effect:addTo(self.Panel_hero_effect)
		effect:setPosition(self.Panel_hero_effect:getContentSize().width/2,0)
		effect:setAnimation(0,"animation_up_"..self._args.index,false)
		effect:setScale(0.7)
		self.isDie = true
		self.nodes.Image_name_bg:hide()
		-- self.nodes.Button_fight:hide()
		g_gray(self.nodes.Button_fight)
		self.nodes.Image_blood:hide()
	else	
		if self.data.last_challenge_time and self.data.last_challenge_time ~= 0   then
			local time = self.boss.ChallengeCD + self.data.last_challenge_time + g_init_zone_time
			
			if time > g_server_time   then
				self.isRef = true 
				g_gray(self.nodes.Button_fight)
				
			end	
		end	
		self.isDie = false
		self.nodes.Image_blood:show()
		self.nodes.Image_name_bg:show()
		-- self.nodes.Button_fight:show()

		local monsterId =self.boss.u_Monster[1][1]
		local monsterTabData = g_tab("TAB_Monster",monsterId)
		local animation = GameEffect.createEffect(self,0,monsterTabData.RoleShapesID,nil,nil,false)
		animation:addTo(self.Panel_hero_effect)
		animation:setScale(0.3)
		animation:setPosition(self.Panel_hero_effect:getContentSize().width/2,0)
		animation:setAnimation(0,"holdon",true)
		self.Text_hero_level:setString("Lv "..monsterTabData.Level)
		self.bosslv = monsterTabData.Level
		self.Text_hero_name:setString(monsterTabData.s_Name)
		self.bossName = monsterTabData.s_Name
		-- self.Text_blood:setString(string.format("%.2f",(self.data.current_hp/self.data.hp)*100).."%")
		self.Text_blood:setString(g_getBigNumString(self.data.current_hp))
		self.LoadingBar_blood:setPercent(self.data.current_hp/self.data.hp * 100)
	end	
	
end

function UIAdventureRebirthFight:update()
	if RebirthCache.recovery_time and RebirthCache.recovery_time ~= 0 and g_manager:find("UIAdventureRebirth").currTime  then
		local time = g_getTimeLoadString(g_manager:find("UIAdventureRebirth").currTime)
		self.nodes.Text_last_time_tips:setString(string.format(self.upStr,time))
		-- self.nodes.Text_last_time_tips:setString(g_getTimeLoadString(g_manager:find("UIAdventureRebirth").currTime ,nil,true))
		if g_manager:find("UIAdventureRebirth").currTime - g_server_time <= 0 then 
			self.Text_last_time_num:setString(g_manager:find("UIAdventureRebirth").times - RebirthCache.challenge_num)
			self.Text_fight:setString(g_getStrById(98).."("..g_manager:find("UIAdventureRebirth").times - RebirthCache.challenge_num..")")
		end	 
	end	
	if RebirthCache.challenge_num == 0 then
		self.nodes.Text_last_time_tips:hide()
	else
		self.nodes.Text_last_time_tips:hide()
	end	
	if self.data and self.data.die_time and self.data.die_time ~= 0 and self.isDie  then
		local time = self.boss.ShowRebornCD + self.data.die_time
		self.nodes.Text_fight_time:setString(g_getTimeLoadString(time ,1,true))
		self.nodes.Text_fight_time:show()
		self.Text_wait:show()
		self.nodes.Text_fight:hide()
		-- v.Text_no_hero:show()
		if time + g_init_zone_time <= g_server_time then
			self.isDie = false
			self.nodes.Text_fight_time:hide()
			self.nodes.Text_fight:show()
			-- self.nodes.Text_last_time_tips:show()
			self.data = RebirthCache.getBossDatabyBossid(self._args.boss_id)
			self.drawBoss()
		end	
	end	
	if self.data.last_challenge_time and self.data.last_challenge_time ~= 0 and self.isRef   then
		local time = self.boss.ChallengeCD + self.data.last_challenge_time
		self.nodes.Text_fight_time:setString(g_getTimeLoadString(time ,1,true))
		-- self.nodes.Text_last_time_tips:show()
		self.nodes.Text_fight_time:hide()
		if time + g_init_zone_time <= g_server_time and  self.isRef  then
			self.isRef = false 
			self.nodes.Text_fight_time:hide()
			-- self.nodes.Text_last_time_tips:show()
			self:drawBoss(v)
		end	
	end	
end

function UIAdventureRebirthFight:setTimes(times)
	-- self.nodes.Text_last_time_tips:hide()
	self.Text_last_time_num:setString(times)
	self.Text_fight:setString(g_getStrById(98).."("..times..")")
	if RebirthCache.challenge_num == 0 then
		self.nodes.Text_last_time_tips:hide()
	else
		self.nodes.Text_last_time_tips:hide()
	end	
end

-- function UIAdventureRebirthFight:onMessage()
	
-- end

function UIAdventureRebirthFight:fight()
	if self.times - RebirthCache.challenge_num <= 0 then
		return g_showTipsById(4303)
	end	
	local update = g_manager:find("UIAdventureRebirth").updateTime

	if next(update) then
		for i,v in ipairs(update) do
			if   v.data.boss_id == self.data.boss_id then
				if v.data.current_hp < 0 then
					return g_showTipsById(2)
				end	
				if v.isDie then
					return g_showTipsById(2)
				end	
				if v.isRef then
					return g_showTipsById(2)
				end	
			end	
		end
	end	
	local bossData = table.clone(self.data)
	bossData.bosslv = self.bosslv 
	g_openDlgWithNameMore("UILine",DlgManager._ui,{
		line_type = 30,
		_type = GameConst.FIGHT_TYPE_3004,
		rightname = self.bossName,
		bossData = bossData
	})

	self:delayFunc(function (  )
		self:close()
	end)
end

function UIAdventureRebirthFight:drawRank(  )
	local data = {}
	for i,v in ipairs(RebirthCache.rank) do
		if #data <= self.rankDaat[#self.rankDaat-1].u_Rank[2] then
			table.insert(data,v)
		end
		-- if i>self.rankDaat[#self.rankDaat-1].u_Rank[2] and v.playerid == g_player.id then
		-- 	table.insert(data,v)
		-- end	
	end
	if #data < self.rankDaat[#self.rankDaat].u_Rank[1] then
		for i=#data+1,self.rankDaat[#self.rankDaat].u_Rank[1]do
			table.insert(data,{
				rank = i
				})
		end
	end	
	dump(data)
	if #data== 0 then
		self.nodes.Image_no_list:show()
	else	
		self.nodes.Image_no_list:hide()
		self.nodes.ListView_rank:removeAllChildren()
		local args = {
		    parentUI = self, -- 父节点
		    listView = self.nodes.ListView_rank, -- 列表
		    num = 1, --每行多少列
		    datas = data, --所有数据
		    item = self.nodes.Panel_rank_0, -- 需要多次创建的控件
		    updateFunc = handler(self,self.updateRank), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
		    maxNum = #data, --最大数据  应该跟datas 长度 一样
		    itemAction = nil, -- 控件效果 有默认的
		    parentLayer = nil, -- 默认参数 可以不传
		    boder = nil, -- 默认参数 可以不传 会自动计算
		    index = nil, -- 默认参数 可以不传 默认从1 开始
		    haveAction = nil, -- 是否要动画
		    showNum = #data -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
		}
		g_createListViewItemNew(args)



	end	
	local Image_rank_num = g_seekWidgetByName(self.nodes.Panel_guild_my,"Image_rank_all_my")
	local Text_rank_num = g_seekWidgetByName(self.nodes.Panel_guild_my,"Text_rank_all_my")
	local Text_player_name = g_seekWidgetByName(self.nodes.Panel_guild_my,"Text_rank_my_name")
	Text_player_name:setString(g_player.name)		
	local Text_186 = g_seekWidgetByName(self.nodes.Panel_guild_my,"Text_rankpower_my_num")
	Text_186:setString(self.data.total_hurt)
	local ListView_reward = g_seekWidgetByName(self.nodes.Panel_guild_my,"ListView_reward_0")
	local Panel_head = g_seekWidgetByName(self.nodes.Panel_guild_my,"Panel_head_my")
   	local Image_head = g_seekWidgetByName(Panel_head, 'Image_head')
   	local Image_rank_bg = g_seekWidgetByName(self.nodes.Panel_guild_my,"Image_rank_bg")
	g_setPlayerIcon(self,Image_head, g_player.configid, g_player.head_frame, nil, g_player.lv)
	local rank = self.data.rank
	if not rank or rank == 0 then
		Image_rank_num:hide()
		Text_rank_num:setString(g_getStrById(624))
		-- g_loadTextureByCode(Image_rank_bg,"res/icon/UIRank/rank_black_4"..".png",self)
	else	
		if rank < 4 then
			Image_rank_num:show()
			Text_rank_num:hide()
			Image_rank_num:loadTexture("number_"..rank..".png",1)
			-- g_loadTextureByCode(Image_rank_bg,"res/icon/UIRank/rank_black_"..rank..".png",self)
		else
			Image_rank_num:hide()
			Text_rank_num:show()
			Text_rank_num:setString(rank)
			-- g_loadTextureByCode(Image_rank_bg,"res/icon/UIRank/rank_black_4"..".png",self)
		end	
		local dropId = 0
		for i,v in ipairs(self.rankDaat) do
			if v.u_Rank[1]>= rank and v.u_Rank[2] <= rank then
				dropId = v.Drop
				break
			end	
		end
		print("11111111111111",dropId)
		local changeAward = g_getRewardByDropId(dropId)
		-- dump(changeAward)
		ListView_reward:removeAllItems()
		for i,v in ipairs(changeAward) do
			local Panel_item = self.nodes.Panel_item:clone()
			v.count = v.itemNum
	        g_showItemTips(Panel_item, {configid = v.configid, netData = v})
	        local nitem = G_ItemAll:icon({configid = v.configid, netData = v})
	        Panel_item:addChild(nitem)
	       	ListView_reward:pushBackCustomItem(Panel_item)
		end
	end	
end

function UIAdventureRebirthFight:updateRank(item)
	local data = item.data
	local Image_rank_num = g_seekWidgetByName(item,"Image_rank_num")
	local Text_rank_num = g_seekWidgetByName(item,"Text_rank_num")
	local Text_player_name = g_seekWidgetByName(item,"Text_player_name")
	local Text_no_player = g_seekWidgetByName(item,"Text_no_player"):hide()
	local Text_186 = g_seekWidgetByName(item,"Text_186")
	local ListView_reward = g_seekWidgetByName(item,"ListView_reward"):show()
	local Panel_head = g_seekWidgetByName(item,"Panel_head")
	local Image_head = g_seekWidgetByName(Panel_head,"Image_head")
	local Image_shanghai = g_seekWidgetByName(item,"Image_shanghai")
	local Image_rank_bg = g_seekWidgetByName(item,"Image_rank_bg")
	if data.rank < 4 then
		Image_rank_num:show()
		Text_rank_num:hide()
		Image_rank_num:loadTexture("number_"..data.rank..".png",1)
		g_loadTextureByCode(Image_rank_bg,"res/icon/UIRank/rank_black_"..data.rank..".png",self)
	else
		Image_rank_num:hide()
		Text_rank_num:show()
		Text_rank_num:setString(data.rank)
		g_loadTextureByCode(Image_rank_bg,"res/icon/UIRank/rank_black_4"..".png",self)
		if data.rank > self.rankDaat[#self.rankDaat-1].u_Rank[2] then
			Text_rank_num:setString(self.rankDaat[#self.rankDaat].u_Rank[1] .. "~"..self.rankDaat[#self.rankDaat].u_Rank[2])
		end	

	end	
	if data.name then
		Text_player_name:setString(data.name)
		g_setPlayerIcon(self,Image_head, data.configid, data.headframe, nil, data.lv)
		Text_186:setString(data.total_hurt)
	else
		Text_no_player:show()
		Text_player_name:hide()
		Panel_head:hide()
		Text_186:hide()
		Image_shanghai:hide()

		if self.data.rank  ~= 0 and self.data.rank > self.rankDaat[#self.rankDaat-1].u_Rank[2] then
			Text_player_name:setString(g_player.name)
			g_setPlayerIcon(self,Image_head, g_player.configid, g_player.headframe, nil, g_player.lv)
			Text_186:setString(self.data.total_hurt)
			Text_no_player:hide()
			Text_player_name:show()
			Panel_head:show()
			Text_186:show()
			Image_shanghai:show()
		else
			
		end	
	end	

	local dropId = 0
	for i,v in ipairs(self.rankDaat) do
		-- if v.u_Rank[1] == v.u_Rank[2] then
		-- 	if v.u_Rank[1]<= data.rank and v.u_Rank[2] >= data.rank then
		-- 		dropId = v.Drop
		-- 		break
		-- 	end	
		-- else
			if v.u_Rank[1]<= data.rank and v.u_Rank[2]  >= data.rank then
				dropId = v.Drop
				break
			end	
		-- end	
	end
	local changeAward = g_getRewardByDropId(dropId)
	-- dump(changeAward)
	for i,v in ipairs(changeAward) do
		local Panel_item = self.nodes.Panel_item:clone()
		Panel_item:show()
		v.count = v.itemNum
        g_showItemTips(Panel_item, {configid = v.configid, netData = v})
        local nitem = G_ItemAll:icon({configid = v.configid, netData = v})
        nitem:show()
        -- print(nitem)
        -- nitem:setPosition(Panel_item:getContentSize().width/2,Panel_item:getContentSize().height/2)
        Panel_item:addChild(nitem)
       	ListView_reward:addChild(Panel_item)
	end


end


return UIAdventureRebirthFight