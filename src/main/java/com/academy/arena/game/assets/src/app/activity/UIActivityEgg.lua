local UIActivityEgg = class("UIActivityEgg", ActBase)

function UIActivityEgg:uiInit()
	-- if g_main_home_title then
	-- 	g_main_home_title:hide()
	-- end
	self.csbPath = "res/ccs/UIActivityEgg.csb"
	self:createNode()

	self.EggData = ActivityCache.EggData
	g_seekWidgetByName(self._root,"Button_close",handler(self,self.closeUI))

	self.ListView_activitycost = g_seekWidgetByName(self._root,"ListView_activitycost")
	self.Panel_activitycost = g_seekWidgetByName(self._root,"Panel_activitycost")

	self.Panel_boss = g_seekWidgetByName(self._root,"Panel_boss") -- boss
	self.Text_sprite_name = g_seekWidgetByName(self._root,"Text_sprite_name")
	self.Text_sprite_lv = g_seekWidgetByName(self._root,"Text_sprite_lv")
	self.Panel_effect_action = g_seekWidgetByName(self._root,"Panel_effect_action")

   	self.Text_race_num = g_seekWidgetByName(self._root, "Text_race_num")
   	self.ListView_reward = g_seekWidgetByName(self.Panel_boss,"ListView_reward_10")
   	self.Panel_goods_item = g_seekWidgetByName(self._root,"Panel_goods_item")
   	self.Text_remain = g_seekWidgetByName(self._root,"Text_remain")
   	self.Image_add = g_seekWidgetByName(self._root,"Image_add")
   	self.Button_one = g_seekWidgetByName(self._root,"Button_one",handler(self,self.openLineup))
   	self.Panel_effect_foot = g_seekWidgetByName(self._root,"Panel_effect_foot")
   	self.Boss_Text_times = g_seekWidgetByName(self.Panel_boss,"Text_times")
   	self.Text_number = g_seekWidgetByName(self.Panel_boss,"Text_number")
   	self.Button_question_0 = g_seekWidgetByName(self.Panel_boss,"Button_question_0",handler(self,self.openrule))
   	g_seekWidgetByName(self._root,"Text_reward")
   	g_seekWidgetByName(self._root,"Text_race")
   	g_seekWidgetByName(self._root,"Text_one")

   	self.Panel_draw = g_seekWidgetByName(self._root,"Panel_draw")  -- egg
   	self.ListView_draw = g_seekWidgetByName(self._root,"ListView_draw")
   	self.Text_rebate_price = g_seekWidgetByName(self._root,"Text_rebate_price")
   	self.Button_preview = g_seekWidgetByName(self._root,"Button_preview")
   	self.Button_question = g_seekWidgetByName(self._root,"Button_question",handler(self,self.rule))
   	self.Button_propadd = g_seekWidgetByName(self._root,"Button_propadd",handler(self,self.getAway))
   	self.Text_propnum = g_seekWidgetByName(self._root,"Text_propnum")
   	self.Text_turn = g_seekWidgetByName(self._root,"Text_turn")
   	self.Panel_rebate_item = g_seekWidgetByName(self._root,"Panel_rebate_item")
   	-- self.Panel_rebate_item_0 = g_seekWidgetByName(self._root,"Panel_rebate_item_0")
   	self.Panel_cards = g_seekWidgetByName(self._root,"Panel_cards")
   	-- self.Image_cover = g_seekWidgetByName(self._root,"Image_cover",handler(self,self.getrewardFunc))
   	self.Panel_choose = g_seekWidgetByName(self._root,"Panel_choose",handler(self,self.choose_BigReward))
   	self.Panel_choose._type = 1
	self.Panel_big_item = g_seekWidgetByName(self._root,"Panel_big_item",handler(self,self.choose_BigReward))
	self.Image_use = g_seekWidgetByName(self._root,"Image_use"):hide()
   	self.Image_prop = g_seekWidgetByName(self._root,"Image_prop")
   	g_seekWidgetByName(self._root,"Text_4")

   	self.ListView_rewards = g_seekWidgetByName(self._root,"ListView_rewards")  -- shop
   	self.Panel_rewards_buy = g_seekWidgetByName(self._root,"Panel_rewards_buy")
   	g_seekWidgetByName(self._root,"Button_probability",handler(self,self.openProbability))
	g_loadTextureByCode(self.nodes.Image_1, 'res/icon/UIActivityEgg/activityegg_sbg_'..self.EggData.sinfo.picture..'.png', self)
	g_loadTextureByCode(self.nodes.Image_big_bg, 'res/images/UIActivityEgg/activityegg_bg_'..self.EggData.sinfo.picture..'.png', self)
	g_loadTextureByCode(g_seekWidgetByName(self.nodes.Panel_cards, 'Image_cover'), 'res/icon/UIActivityEgg/activityegg_lid_'..self.EggData.sinfo.picture..'.png', self)
	g_loadTextureByCode(g_seekWidgetByName(self.nodes.Panel_aciton1, 'Image_4'), 'res/icon/UIActivityEgg/activityegg_frame_'..self.EggData.sinfo.picture..'.png', self)
	g_loadTextureByCode(g_seekWidgetByName(self.nodes.Panel_aciton1, 'Image_2'), 'res/icon/UIActivityEgg/activityegg_bg_'..self.EggData.sinfo.picture..'.png', self)

	self.nodes.Button_look:hide()
	if self.EggData.sinfo.effectid and self.EggData.sinfo.effectid > 0 then
		self.nodes.Button_look:show()
		self:addTouchEventListenerWithType(self.nodes.Button_look, function()
			g_playLocalReport(self.EggData.sinfo.effectid)
		end)
	end
end

function UIActivityEgg:openProbability()
	g_openDlgWithName("UIProbability",nil,{chooseType = 6004 })
end

function UIActivityEgg:drawUI( ... )
	if not self.drawed then
		self.drawed = true
		self:drawBtns()
	end
end

function UIActivityEgg:drawBtns( ... )
	-- self.ListView_activitycost:removeAllItems()

	-- for i=1,3 do
	-- 	local item = self.Panel_activitycost:clone()
	-- 	self:addTouchEventListenerWithType(item,handler(self,self.choose))
	-- 	-- item.Image_activityadd = g_seekWidgetByName(item, "Image_activityadd")
	-- 	item.Text_1 = g_seekWidgetByName(item,"Text_1")
	-- 	item.Image_activityimage = g_seekWidgetByName(item,"Image_activityimage")
	-- 	-- g_loadTextureByCode(item.Image_activityadd,string.format("res/icon/UIActivity/addbutton_light_%s.png", i))
	-- 	item.Text_1:setString(g_getStrById(2021 + i))
	-- 	item.index = i
	-- 	item.Text_times = g_seekWidgetByName(item, "Text_times"):hide()

	-- 	item.Panel_effect = g_seekWidgetByName(item, "Panel_effect")
	-- 	local lightEffect = g_playUIeffect(1104+i, nil, nil, true, 1)
	-- 	lightEffect:getAnimation():play("act", -1, 1)
	-- 	local _size = item.Panel_effect:getContentSize()
	-- 	lightEffect:setPosition(_size.width/2, _size.height/2)
	-- 	lightEffect:addTo(item.Panel_effect)

	-- 	self.ListView_activitycost:pushBackCustomItem(item)
	-- end
	if #self.EggData.jackpot == 35 then
		self:choose({index = 1,ischoose = 1})
	else
		self:choose({index = 1,ischoose = 0})
	end
end

function UIActivityEgg:choose( sender )
	self:updateTitle(sender)
	if sender.index == 1 then
		-- self.Panel_draw:show()
		-- self.Panel_boss:hide()
		-- self.ListView_rewards:hide()
		if #self.EggData.jackpot == 35 then
			self:Jackpot({ischoose = 1})
		else
			self:Jackpot({ischoose = 0})
		end
	-- elseif sender.index == 2 then
	-- 	self.Panel_draw:hide()
	-- 	self.Panel_boss:show()
	-- 	self.ListView_rewards:hide()
	-- 	self:bossTrainning()
	-- elseif sender.index == 3 then
	-- 	self.Panel_draw:hide()
	-- 	self.Panel_boss:hide()
	-- 	self.ListView_rewards:show()
	-- 	self:eggShop()
	end
end

function UIActivityEgg:updateTitle( sender )
	-- for i,v in ipairs(self.ListView_activitycost:getItems()) do
	-- 	if sender.index == v.index then
	-- 		v.Text_1:setColor(cc.c3b(255,144,0))
	-- 		v.Image_activityimage:loadTexture("ui_activityegg_6.png",1)
	-- 	else
	-- 		v.Text_1:setColor(cc.c3b(255,255,255))
	-- 		v.Image_activityimage:loadTexture("ui_activityegg_5.png",1)
	-- 	end
	-- end
end

function UIActivityEgg:Jackpot( data )
	if #self.EggData.jackpot == 0 then
		return
	end
	local layout = nil
	self.chooseitem = ActivityCache.EggData.chooseitem
	self.Text_turn:setString(string.format(g_getStrById(2115),self.EggData.rounds))
	-- self.Image_prop:loadTexture("item_"..g_tab("TAB_Item",self.EggData.costitemid,"Icon")..".png",1)
	g_loadTextureByCode(self.Image_prop,"res/icon/Item/item_"..g_tab("TAB_Item",self.EggData.costitemid,"Icon")..".png",self)
	self.Text_propnum:setString(ItemCache.getItemCount(self.EggData.costitemid))

    local str = self:getLeaveTime(self.EggData.endtime + g_init_zone_time - g_server_time)
	self.Text_rebate_price:setString(str)
	
	self.Panel_big_item:removeAllChildren()
	self.Image_use:hide()
	g_seekWidgetByName(self.Panel_choose,"Text_num"):hide()
	if self.EggData.chooseitem then
		for i,v in ipairs(self.EggData.bigreward) do
			if self.EggData.chooseitem == v.id then
				-- g_creatItem(nil,self.Panel_choose,v.itemid)
				local nitem = G_ItemAll:icon({configid = v.itemid,netData = {count = v.itemnum}})
				self.Panel_big_item:addChild(nitem)
				self.Panel_big_item.endFunc = function()
					self:choose_BigReward({_type = 1})
				end
				g_seekWidgetByName(self.Panel_choose,"Text_num"):setString(v.itemnum)
			end
		end
	end

	self.ListView_draw:removeAllItems()
	local _size = self.Panel_cards:getContentSize()
	local left = {}
	local right = {}
	for i,v in ipairs(self.EggData.jackpot) do
		if i >= 17 then
			table.insert(left,v)
		else
			table.insert(right,v)
		end
	end

	--奖池
	dump(data.ischoose)
	for i=1,35 do
		if data.ischoose == 1 then --已选大奖
			if i%7 == 1 then
				layout = ccui.Layout:create()
				layout:setContentSize(self.ListView_draw:getContentSize().width, _size.height)
				self.ListView_draw:pushBackCustomItem(layout)
			print("-=-=-=-=-=-=-",i)
			end
			local item = self.Panel_cards:clone()
			local Image_cover = g_seekWidgetByName(item,"Image_cover")
			local Panel_item_show = g_seekWidgetByName(item,"Panel_item_show")
			local Image_cover_over = g_seekWidgetByName(item,"Image_cover_over")

			Image_cover:show()
			Panel_item_show:hide()
			Image_cover_over:hide()
			item.pos = i
			item.isBig = false
			for k,m in ipairs(self.EggData.gridlist) do
				if m.pos == i then
					Image_cover:hide()
					Panel_item_show:show()
					if self:isBigAward(m) then
						local effect = GameEffect.createEffect(self,4,66, nil, nil, false, false)
						effect:setPosition(cc.p(Panel_item_show:getContentSize().width / 2,0))
						effect:setAnimation(0,"animation",true)
						effect:addTo(Panel_item_show)
						effect:setScale(0.4)
						item.isBig = true
						Image_cover_over:show()
						self.Image_use:show()
						-- if data.ischoose == 1 then
							self.Panel_choose:setEnabled(false)
							self.Panel_big_item:setEnabled(false)
						-- else
						-- 	self.Panel_choose:setEnabled(true)	
						-- 	self.Panel_big_item:setEnabled(true)
						-- end
					else
						local nitem = G_ItemAll:icon({configid = m.itemid,netData = {count = m.itemnum}})
						Panel_item_show:addChild(nitem)
						g_showItemTips(Panel_item_show,{configid = m.itemid})	
					end
				else
				end
			end
			UIBase:addTouchEventListenerWithType(item,handler(self,self.getrewardFunc))

			item:setAnchorPoint(0, 0)
			item:setPosition((_size.width+6)*((i-1)%7), 0)
			layout:addChild(item)
		else           --未选
			self.Panel_choose:setEnabled(true)
			self.Panel_big_item:setEnabled(true)
			if i%7 == 1 then
				layout = ccui.Layout:create()
				layout:setContentSize(self.ListView_draw:getContentSize().width, _size.height)
				self.ListView_draw:pushBackCustomItem(layout)
			end
			local item = self.Panel_cards:clone()
			local Text_num = g_seekWidgetByName(item,"Text_num")
			local Image_cover = g_seekWidgetByName(item,"Image_cover")
			local Panel_item_show = g_seekWidgetByName(item,"Panel_item_show")
			local Image_cover_over = g_seekWidgetByName(item,"Image_cover_over")
			if i < 18 then
				for k,m in ipairs(left) do
					if i == k then
						-- g_creatItem(false, Panel_item_show, m.itemid)
						-- Text_num:setString(m.itemnum)
						local nitem = G_ItemAll:icon({configid = m.itemid,netData = {count = m.itemnum}})
						Panel_item_show:addChild(nitem)
					end
				end
			elseif i == 18 then
				Image_cover:show()
				Panel_item_show:hide()
				Image_cover_over:hide()
			elseif i > 18 then
				for k,m in ipairs(left) do
					if (i - 18) == k then
						-- g_creatItem(false, Panel_item_show, m.itemid)
						-- Text_num:setString(m.itemnum)
						local nitem = G_ItemAll:icon({configid = m.itemid,netData = {count = m.itemnum}})
						Panel_item_show:addChild(nitem)
					end
				end
			end
		
			item:setAnchorPoint(0, 0)

			-- print(_size.width)
			item:setPosition((_size.width+6)*((i-1)%7), 0)
			layout:addChild(item)
			UIBase:addTouchEventListenerWithType(item,handler(self,self.getrewardFunc))

		end
	end
end

function UIActivityEgg:isBigAward(m)
	local big = {}
	for i,v in ipairs(ActivityCache.EggData.bigreward) do
		if v.id == ActivityCache.EggData.chooseitem then
			big = v
			break
		end
	end
	
	
		if big.itemid == m.itemid and big.itemnum == m.itemnum then
			return true
		end
end

function UIActivityEgg:selectAward()
	if self.selectItem then
		local item = self.selectItem
		local Image_cover = g_seekWidgetByName(item,"Image_cover")
		local Panel_item_show = g_seekWidgetByName(item,"Panel_item_show")
		local Image_cover_over = g_seekWidgetByName(item,"Image_cover_over")
		Image_cover:show()
		Panel_item_show:hide()
		Image_cover_over:hide()
		for k,m in ipairs(self.EggData.gridlist) do
			if m.pos == item.pos then
				Image_cover:hide()
				Panel_item_show:show()
				
				
				
				if self:isBigAward(m) then
					local effect = GameEffect.createEffect(self,4,66, nil, nil, false, false)
					effect:setPosition(cc.p(Panel_item_show:getContentSize().width / 2,0))
					effect:setAnimation(0,"animation",true)
					effect:addTo(Panel_item_show)
					effect:setScale(0.4)
					item.isBig = true
					Image_cover_over:show()
					UIBase:addTouchEventListenerWithType(item,handler(self,self.getrewardFunc))
				else
					local nitem = G_ItemAll:icon({configid = m.itemid,netData = {count = m.itemnum}})
					Panel_item_show:addChild(nitem)
					g_showItemTips(Panel_item_show,{configid = m.itemid})
				end
			else
			end
		end
	end
end

function UIActivityEgg:getLeaveTime(leaveSecond)
    -- print(os.date("%Y/%m/%d-%H-%M-%S",endTime))
    -- print(os.date("%Y/%m/%d-%H-%M-%S",os.time()))
    local str = ""
    local senconds = leaveSecond
    local day = math.floor(senconds/(24*60*60))
    local hour = math.floor((senconds - day*24*60*60)/(60*60))
    local min = math.floor((senconds - day*24*60*60 - hour*60*60)/60)
    senconds = math.floor(senconds - day*24*60*60 - hour*60*60 - min*60)
    if day > 0 then
        str = string.format(g_getStrById(2126), day, hour, min)  --"%s天%s小时%s分"
    elseif day == 0 and hour>0 then
        str = string.format(g_getStrById(2128), hour, min)  --"%s小时%s分"
    elseif day == 0 and hour ==0 and min > 0 then
        str = string.format(g_getStrById(2127), min, senconds)  --"%s分%s秒"
    elseif day == 0 and hour ==0 and min == 0 and senconds>0 then
        str = string.format(g_getStrById(2129), senconds)  --"%s秒"
    else
        str = ""
    end

    return str
end

function UIActivityEgg:getAway( ... )
	-- if g_main_home_title then
	-- 	g_main_home_title:show()
	-- end
	-- g_openDlgWithName("UIGetAway", DlgManager._border, {self.EggData.costitemid})
	-- self:choose({index = 3})
	g_showItemNotEnough(self.EggData.costitemid)
end

function UIActivityEgg:choose_BigReward( sender_choose )
	print("===+++=",self.chooseitem)
	g_openDlgWithName("UIActivityEggReward")
end

function UIActivityEgg:getrewardFunc( sender )
	print("++",self.EggData.costitemid,self.EggData.costitemnum,self.EggData.costdiamod,g_player.diamond,self.EggData.rounds,self.EggData.getbigreward)
	-- dump(self.EggData.getbigrewardid)
	if sender.isBig then
		g_openDlgWithName("UISureAgain"):setData(string.format( g_getStrById(2172) ) , function( ... )
			-- dump("mmp")
			NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_TWISTEDEGGNEXT_REQ)
		end,nil,2)
		return 
	end
	if #self.EggData.jackpot < 35 then
		g_openTips(g_getStrById(2122))
		return
	end

	if ItemCache.getItemCount(self.EggData.costitemid) < self.EggData.costitemnum and g_player.diamond < self.EggData.costdiamod then
		-- g_openTips(g_getStrById(272))
		g_showItemNotEnough(self.EggData.costitemid)
		return
	end
	self.selectItem = sender
	if ItemCache.getItemCount(self.EggData.costitemid) < self.EggData.costitemnum and g_player.diamond >= self.EggData.costdiamod then
		if self.EggData.costdiamod > 0 then
			g_openDlgWithName("UISureAgain"):setData(string.format( g_getStrById(2123),8002,self.EggData.costdiamod ) , function( ... )
				local reader = activity_pb.MSG_ACTIVITY_TWISTEDEGGREWARD_REQ()
				reader.pos = sender.pos
				NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_TWISTEDEGGREWARD_REQ, reader)
			end,nil,1)
		else
			g_showItemNotEnough(self.EggData.costitemid)
		end
	else
		local reader = activity_pb.MSG_ACTIVITY_TWISTEDEGGREWARD_REQ()
		reader.pos = sender.pos
		NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_TWISTEDEGGREWARD_REQ, reader)
	end
end

-- function UIActivityEgg:up( ... )
-- 	-- Text_rebate_price
-- end

function UIActivityEgg:bossTrainning( ... )
	local heroData = g_tab("TAB_Monster",self.EggData.bossid)
	self.Text_sprite_name:setString(g_tab("TAB_Hero",heroData.RoleShapesID,"s_Name"))
	self.Panel_effect_action:removeAllChildren()
	local size = self.Panel_effect_action:getContentSize()
	self.Panel_effect_action.bodyEffect = g_playBodyAni(heroData.RoleShapesID)
	self.Panel_effect_action.bodyEffect:setAnchorPoint(0.5,0.5)
	self.Panel_effect_action.bodyEffect:setPosition(cc.p(size.width/2,0))
	self.Panel_effect_action:addChild(self.Panel_effect_action.bodyEffect)
	-- g_setHeroSpecailLv(self.Image_base_quality, heroData)

	self.Text_number:setString(self.EggData.fightcount)

	local str = self:getLeaveTime(self.EggData.endtime - g_server_time)
	self.Boss_Text_times:setString(g_getStrById(991)..str)

	local ef1 = g_playUIeffect(1146)
	ef1:setPosition(self.Panel_effect_foot:getContentSize().width/2,self.Panel_effect_foot:getContentSize().height/2)
	ef1:addTo(self.Panel_effect_foot)

	--技能
	self.Panel_goods_up_needs = {
		g_seekWidgetByName(self._root, "Panel_skill_1"),
		g_seekWidgetByName(self._root, "Panel_skill_2"),
		g_seekWidgetByName(self._root, "Panel_skill_3"),
		g_seekWidgetByName(self._root, "Panel_skill_4"),
	}
	local skillList = {}
	for i,v in ipairs(heroData.u_SkillID) do
		table.insert(skillList,v)
	end

	for k,v in ipairs(self.Panel_goods_up_needs) do
		local skillId = skillList[k]
		if skillId then
			local skillData = g_tab("TAB_Skill",skillId)
			if skillData then
				-- local Text_name = g_seekWidgetByName(v,"Text_name")
				local Image_skill = g_seekWidgetByName(v, "Image_skill")
		    	-- Text_name:setString(skillData.s_Name)
		    	-- Text_name:setColor(g_getColor(skillData.Quality))
		    	Image_skill:loadTexture("skill_"..skillData.Icon..".png",1)
				v:show()
				v.skillId = skillId
				g_addShowSkillInfoTouch(v,skillId,true)
			end
		else
			v:hide()
		end
	end

	self.ListView_reward:removeAllItems()
	for i,v in ipairs(self.EggData.rewardlist) do
		local Panel_goods_item = self.Panel_goods_item:clone()
		local Text_num = g_seekWidgetByName(Panel_goods_item,"Text_num"):hide()
		-- Text_num:setString(v.count)
		g_creatItem(nil,Panel_goods_item,v.configid)
		self.ListView_reward:pushBackCustomItem(Panel_goods_item)
	end
end

function UIActivityEgg:rule( ... )
	g_openDlgWithName("UIActivityEggShow")
end

function UIActivityEgg:openrule( ... )
	local startYear = os.date("%y", self.EggData.starttime)
	local startMonth = os.date("%m", self.EggData.starttime)
	local startday = os.date("%d", self.EggData.starttime)
    local endYear = os.date("%y", self.EggData.endtime)
	local endMonth = os.date("%m", self.EggData.endtime)
	local endday = os.date("%d", self.EggData.endtime)
	local str = string.format(g_getStrById(2015),startMonth,startday,endMonth,endday)
	g_openDlgWithName("UIGuildRule", nil, {29,str})
end

function UIActivityEgg:openLineup()
	if self.EggData.fightcount > 0 then
		g_openDlgWithName("UILineup",nil,{20})
	end
end

function UIActivityEgg:showKezhi()
	-- g_openDlgWithName("UISpriteAttribute", nil, {{configid = self.EggData.bossid}})
end


function UIActivityEgg:itemAction(node)
    node:setScaleX(0)
    local delay = cc.DelayTime:create(0.5)
    local action2 = cc.ScaleTo:create(0.3,1.0)
    local seq = cc.Sequence:create(action2)
    node:runAction(seq)
end

function UIActivityEgg:eggShop( ... )
	if not ActivityCache.getInfoByTypeId(7147) then
		return
	end
	self.ListView_rewards:removeAllItems()
	local newData = ActivityCache.getInfoByTypeId(7147)
	for i,v in ipairs(newData.rule) do
		local item = self.Panel_rewards_buy:clone()
		local ListView_reward = g_seekWidgetByName(item, "ListView_reward")
		local Image_Purchased = g_seekWidgetByName(item,"Image_Purchased")
		local Text_completion = g_seekWidgetByName(item, "Text_completion")
		Text_completion:setString(string.format("%s/%s", v.progress, v.condition[1]))
		local Button_getreward = g_seekWidgetByName(item, "Button_getreward",handler(self,self.buy))
		local data = rechargeCache.getDataById(v.condition[2])
		Button_getreward.data = data
		local Text_getreward = g_seekWidgetByName(item,"Text_getreward")
		local Image_rewardBg = g_seekWidgetByName(item,"Image_rewardBg")
		local Image_rewardMask = g_seekWidgetByName(item,"Image_rewardMask")

		-- Text_getreward:setString(g_getCoinCharacterByCoin(data.currency)..string.format("%0.2f",v.condition[4]/100))
		if v.progress < v.condition[1] then
			-- g_disGray(Button_getreward)
			Button_getreward:show()
			Image_Purchased:hide()
			Image_rewardBg:show()
			Image_rewardMask:hide()
		else
			-- g_gray(Button_getreward)
			Button_getreward:hide()
			Image_Purchased:show()
			Image_rewardBg:hide()
			Image_rewardMask:show()
		end

		for _,_v in ipairs(v.award) do
			local Panel_item = self.Panel_rebate_item:clone()
			-- g_creatItem(nil, Panel_item, _v.configid)
			local nitem = G_ItemAll:icon({configid = _v.configid,netData = _v})
			Panel_item:addChild(nitem)
			g_showItemTips(Panel_item,{configid = _v.configid})
			g_seekWidgetByName(Panel_item, "Text_num"):setString(_v.count)
			ListView_reward:pushBackCustomItem(Panel_item)
		end
		self.ListView_rewards:pushBackCustomItem(item)
	end
end

function UIActivityEgg:buy( sender )
	dump(sender.data)
	local args = {
    recharId = sender.data.product, --商品id
    productName =sender.data.title, --商品名
    productDes =sender.data.describe, --商品描述
    price = sender.data.price, -- 价格
    currency =sender.data.currency, --币种 cyn  usd
    rechargeproduct = sender.data.rechargeproduct,
	commodityid     = sender.data.commodityid,
    }
	g_payFunc(args)
end

function UIActivityEgg:onMessage(msgid,reader)
	if msgid == msg_pb.MSGID_ACTIVITY_TWISTEDEGGCHALLENGE_RESP then
		if reader.returncode == 0 then
			local args = {
				battteData = reader.data,
				parentUI = self,
				isReplay = false,
				award = reader.award,
				fightDes = self.Text_sprite_name:getString(),
			}
			g_showFightUI(args)
			self.EggData.fightcount = reader.fightcount
			self.Text_number:setString(self.EggData.fightcount)
			-- NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_EXTREMETRAINING_REQ)
		end
	elseif msgid == msg_pb.MSGID_ACTIVITY_TWISTEDEGGCHOOSE_RESP then
		if reader.returncode == 0 then
			ActivityCache.EggData.chooseitem = reader.chooseitem
			ActivityCache.EggData.rounds = reader.rounds
			ActivityCache.EggData.gridlist = {}
			ActivityCache.EggData.jackpot = {}
			for i,v in ipairs(reader.gridlist) do
				local data = {}
				data.pos = v.pos
				data.itemid = v.itemid
				data.itemnum = v.itemnum

				table.insert(ActivityCache.EggData.gridlist,data)
			end

			for i,v in ipairs(reader.jackpot) do
				local data = {}
				data.rtype = v.rtype
				data.id = v.id
				data.itemid = v.itemid
				data.itemnum = v.itemnum
				data.rounds = v.rounds

				table.insert(ActivityCache.EggData.jackpot,data)
			end
			self.EggData = ActivityCache.EggData
			self:choose({index = 1,ischoose = 1})
		end
	elseif msgid == msg_pb.MSGID_ACTIVITY_TWISTEDEGGREWARD_RESP then
		if reader.returncode == 0 then
			-- HistoryCache.checkAward(reader.award)
			
			ActivityCache.EggData.gridlist = {}
			ActivityCache.EggData.jackpot = {}
			ActivityCache.EggData.costdiamod = reader.costdiamod
			ActivityCache.EggData.getbigreward = reader.getbigreward
			for i,v in ipairs(reader.gridlist) do
				local data = {}
				data.pos = v.pos
				data.itemid = v.itemid
				data.itemnum = v.itemnum

				table.insert(ActivityCache.EggData.gridlist,data)
			end

			for i,v in ipairs(reader.jackpot) do
				local data = {}
				data.rtype = v.rtype
				data.id = v.id
				data.itemid = v.itemid
				data.itemnum = v.itemnum
				data.rounds = v.rounds

				table.insert(ActivityCache.EggData.jackpot,data)
			end

			for i,v in ipairs(reader.getbigrewardid) do
				table.insert(ActivityCache.EggData.getbigrewardid,v)
			end
			self.EggData = ActivityCache.EggData
			-- self:choose({index = 1,ischoose = 1})
			-- self.selectItem.data = ActivityCache.EggData[]
			self.Text_propnum:setString(ItemCache.getItemCount(self.EggData.costitemid))

			self:selectAward()
			g_award(reader)
		else
			g_openTips(g_tab("TAB_Error",reader.returncode,"s_ErrorInformation"))
		end
	elseif msgid == msg_pb.MSGID_ACTIVITY_TWISTEDEGGNEXT_RESP then
		ActivityCache.EggData.getbigreward = 0
		self:choose({index = 1,ischoose = 1})
	elseif msgid == msg_pb.MSGID_ACTIVITY_UPDATE_RESP then
		self:eggShop()
	end
end

function UIActivityEgg:closeUI( ... )
	self:close()
	g_main_home_title:show()
end

return UIActivityEgg