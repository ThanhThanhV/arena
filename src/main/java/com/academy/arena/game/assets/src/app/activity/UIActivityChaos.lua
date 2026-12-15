local UIActivityChaos = class("UIActivityChaos",ActBase)

function UIActivityChaos:uiInit()
	self.csbPath = "res/ccs/UIActivityChaos.csb"
	self:createNode()
	self.Panel_hero_effect = g_seekWidgetByName(self._root,"Panel_hero_effect")
	self.Text_last_time = g_seekWidgetByName(self._root,"Text_last_time")
	g_seekWidgetByName(self._root,"Button_ques",handler(self,self.showrule))
	g_seekWidgetByName(self._root,"Button_reward",handler(self,self.openRank))
	self.Image_camp = g_seekWidgetByName(self._root,"Image_camp")
	self.Text_hero_name = g_seekWidgetByName(self._root,"Text_hero_name")
	self.Image_feature = g_seekWidgetByName(self._root,"Image_feature")
	self.Text_feature = g_seekWidgetByName(self._root,"Text_feature")
	self.Image_att = g_seekWidgetByName(self._root,"Image_att")
	self.Text_att = g_seekWidgetByName(self._root,"Text_att")
	self.Panel_rank = g_seekWidgetByName(self._root,"Panel_rank")
	self.Text_my_rank = g_seekWidgetByName(self._root,"Text_my_rank")
	self.Text_my_score = g_seekWidgetByName(self._root,"Text_my_score")
	self.Panel_box = g_seekWidgetByName(self._root,"Panel_box",handler(self,self.getBoxAward))
	self.Button_record = g_seekWidgetByName(self._root,"Button_record",handler(self,self.openVideo)):hide()
	self.LoadingBar_score = g_seekWidgetByName(self._root,"LoadingBar_score")
	self.Text_preview = g_seekWidgetByName(self._root,"Text_preview",handler(self,self.showAward))
	g_seekWidgetByName(self.Text_preview,"Button_preview",handler(self,self.showAward))
	self.ListView_box = g_seekWidgetByName(self._root,"ListView_box"):hide()
	self.Text_heroshards_num = g_seekWidgetByName(self._root,"Text_heroshards_num")
	self.LoadingBar_num = g_seekWidgetByName(self._root,"LoadingBar_num")
	--单抽
	self.Button_1 = g_seekWidgetByName(self._root,"Button_1",handler(self,self.callOne))
	self.Image_item_1 = g_seekWidgetByName(self.Button_1,"Image_item")
	self.Text_item_num_1 = g_seekWidgetByName(self.Button_1,"Text_item_num")
	self.Text_refresh_1 = g_seekWidgetByName(self.Button_1,"Text_refresh")
	self.Text_free_1 = g_seekWidgetByName(self.Button_1,"Text_free")
	--十连抽
	self.Button_10 = g_seekWidgetByName(self._root,"Button_10",handler(self,self.callTen))
	self.Image_item_10 = g_seekWidgetByName(self.Button_10,"Image_item")
	self.Text_item_num_10 = g_seekWidgetByName(self.Button_10,"Text_item_num")
	self.Text_refresh_10 = g_seekWidgetByName(self.Button_10,"Text_refresh")
	--消耗
	self.Panel_cost = g_seekWidgetByName(self._root,"Panel_cost")
	g_seekWidgetByName(self._root,"Button_buy",handler(self,self.onBtnAdd))
	self.Text_frequency = g_seekWidgetByName(self._root,"Text_frequency")
	self.Image_item_buy = g_seekWidgetByName(self._root,"Image_item_buy")
	self.Panel_rank_effect = g_seekWidgetByName(self._root,"Panel_rank_effect")
	self.skills = {}
	for i=1,4 do
		local skill = g_seekWidgetByName(self._root,"Image_skill_bg_"..i)
		table.insert(self.skills,skill)
	end
	NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_CROSSLIMITPET_REQ)
	-- self:updateBoxBar()
end

function UIActivityChaos:openVideo()
	g_playLocalReport(self.configid)
end

function UIActivityChaos:onBtnAdd()
	g_showItemNotEnough(self.data.costitemid)
end
function UIActivityChaos:update()
	if  self.data and self.data.sinfo then
		if  g_server_time >= self.data.sinfo.endimte then
			self.Text_last_time:setString(string.format(g_getStrById(1405),g_getStrById(1841)))
		else
		  	local str,senconds = g_getTimeLoadString(self.data.sinfo.endimte)
		    self.Text_last_time:setString(string.format(g_getStrById(1405),str))
		end
	end
end

function UIActivityChaos:updateBtns()
	if self.data.isfree == 1 then
		self.Image_item_1:hide()
		self.Text_item_num_1:hide()
		self.Text_refresh_1:hide()
		self.Text_free_1:show()
	else
		self.Image_item_1:show()
		self.Text_item_num_1:show()
		self.Text_refresh_1:show()
		self.Text_free_1:hide()
	end
end

function UIActivityChaos:drawHreoInfo()
	self.Button_record:show()
	-- local configid = g_tab("TAB_Item",1652511,"u_ComposeID")[1]
	local configid = g_tab("TAB_Item",self.data.reward[1].award[1].configid,"u_ComposeID")[1]
	local maxnum = g_tab("TAB_Item",self.data.reward[1].award[1].configid,"u_ComposeID")[2]
	local heroData = g_tab("TAB_Hero",configid)
	self.configid = configid
	if heroData.HeroRace == 7 then
		g_loadTextureByCode(self.Image_camp,"res/icon/Race/race_27.png",self)
	else
		g_loadTextureByCode(self.Image_camp,"res/icon/Race/race_"..heroData.HeroRace..".png",self)
	end
	self.Text_hero_name:setString(heroData.s_Name)
	self.Image_feature:loadTexture("common_"..27 + heroData.HeroType..".png",1)
	self.Text_feature:setString(heroData.s_HeroTypeInfo)
	if self.myrank then
		self.Text_my_rank:setString(string.format(g_getStrById(640),self.myrank))
	else
		self.Text_my_rank:setString(string.format(g_getStrById(640),g_getStrById(1139)))
	end
	self.Text_my_score:setString(string.format(g_getStrById(863),self.data.score))
	if heroData.IsCoreHero == 1 then
		g_loadTextureByCode(self.Image_att,"res/icon/UIAttribute/attribute_1001.png",self)
	else
		g_loadTextureByCode(self.Image_att,"res/icon/UIAttribute/attribute_1000.png",self)
	end
	self.Text_att:setString(g_getStrById(2918)..heroData.s_ShowQuality)
	g_loadTextureByCode(self.Image_item_1,"res/icon/Item/item_"..self.data.costitemid..".png",self)
	g_loadTextureByCode(self.Image_item_10,"res/icon/Item/item_"..self.data.costitemid..".png",self)
	self.Text_item_num_1:setString(self.data.oneprice)
	self.Text_item_num_10:setString(self.data.tenprice)
	self.Text_heroshards_num:setString(ItemCache.getItemCount(self.data.reward[1].award[1].configid).."/"..maxnum)
	self.LoadingBar_num:setPercent(ItemCache.getItemCount(self.data.reward[1].award[1].configid) * 100 / maxnum)
	if  g_server_time >= self.data.sinfo.endimte then
		self.Text_last_time:setString(string.format(g_getStrById(1405),g_getStrById(1841)))
	else
	  	local str,senconds = g_getTimeLoadString(self.data.sinfo.endimte)
	    self.Text_last_time:setString(string.format(g_getStrById(1405),str))
	end
	 -- 道具图标
    g_showItemTips(self.Image_item_buy,{configid = self.data.costitemid})
	self.Text_frequency:setString(g_getBigNumString(ItemCache.getItemCount(self.data.costitemid)))
	g_loadTextureByCode(self.Image_item_buy,"res/icon/Item/item_"..self.data.costitemid..".png",self)
	local modelid
	-- if heroData.skinid ~= 0 then
	-- 	local skinid = g_tab("TAB_Skin",heroData.SkinId,"s_ModelId")
	--     modelid = LocalData.getHeroBaseInfo(configid, heroData.InitialStar).RoleShapesID
	--     for i,v in pairs(SkinCache.skinList) do
	--         if g_tab("TAB_Skin",v.configid,"HeroId") == configid then
	--             modelid = modelid..g_tab("TAB_Skin",v.configid,"s_ModelId")
	--         end     g_getBigNumString
	--     end
	-- else
	local RoleShapesID = LocalData.getHeroBaseInfo(configid, g_tab("TAB_Hero",configid, 'InitialStar')).RoleShapesID
	modelid = RoleShapesID
    -- end
	self.Panel_hero_effect:removeAllChildren()
	self.Panel_hero_effect:stopAllActions()
	local effect = GameEffect.createEffect(self,0,modelid, nil, nil, false, true)
    effect:setScale(0.5)
    effect:setPosition(cc.p(self.Panel_hero_effect:getContentSize().width / 2, 0))
    effect:setAnimation(0,"holdon",true)
    effect:addTo(self.Panel_hero_effect)

	for i,v in ipairs(self.skills) do
		local skillid = heroData.u_SkillID[i]
		local Image_skill = g_seekWidgetByName(v,"Image_skill")
		if skillid then
			local skillInfo = LocalData.skillModel[skillid][1]
	        local icon = skillInfo.Icon
	        local Quality = skillInfo.Quality
	        g_loadTextureByCode(Image_skill,"res/icon/Skill/skill_"..icon ..".png",self)
			UIBase:addTouchEventListenerWithType(v,function()
				g_openDlgWithName("UITipsSkill",DlgManager._border,{skillid,3,1})
			end)
			v:show()
		else
			v:hide()
		end
	end
	self.Panel_rank_effect:removeAllChildren()
	local rankeffect = GameEffect.createEffect(self,4,13, nil, nil, false, true)
    rankeffect:setScale(0.5)
    rankeffect:setPosition(cc.p(self.Panel_rank_effect:getContentSize().width / 2, self.Panel_rank_effect:getContentSize().height / 2))
    rankeffect:setAnimation(0,"animation",true)
    rankeffect:addTo(self.Panel_rank_effect)
end

function UIActivityChaos:showAward()
	g_openDlgWithName("UIActivityDivineReward",nil,{rewardpool = self.data.pool})

end


function UIActivityChaos:updateItem()
	local count = 1
	self.nodes.ListView_rank:removeAllChildren()
	for i,v in ipairs(self.scoreRange) do
		for _i = 1,v.rankmax - v.rankmin + 1 do
			if count <= 100 then
				local item = self.Panel_rank:clone()
				local Image_rank_bg = g_seekWidgetByName(item,"Image_rank_bg")
				local Image_num = g_seekWidgetByName(item,"Image_num")
				local Text_player_rank = g_seekWidgetByName(item,"Text_player_rank")
				local Text_player_name = g_seekWidgetByName(item,"Text_player_name")
				local Text_player_score = g_seekWidgetByName(item,"Text_player_score")
				local Text_player_down = g_seekWidgetByName(item,"Text_player_down")
				if self.ranking[v.rankmax] and self.ranking[v.rankmax][_i] then
					Text_player_name:setColor(g_getColorOfRGB("2D2D2B"))
					if self.ranking[v.rankmax][_i].servertitle and self.ranking[v.rankmax][_i].servertitle ~= "" then
						Text_player_name:setString("("..self.ranking[v.rankmax][_i].servertitle..")"..self.ranking[v.rankmax][_i].playername)
					else
						Text_player_name:setString(string.format(g_getStrById(1164),self.ranking[v.rankmax][_i].serverid)..self.ranking[v.rankmax][_i].playername)
					end
					Text_player_down:setString(self:getMinScore(count))
					Text_player_score:setColor(g_getColorOfRGB("2D2D2B"))
					Text_player_down:setColor(g_getColorOfRGB("2D2D2B"))
					Text_player_score:setString(self.ranking[v.rankmax][_i].value)
					if self.ranking[v.rankmax][_i].playerid == g_player.id then
						self.myrank = count
						Text_player_score:setColor(g_getColorOfRGB("008000"))
						Text_player_down:setColor(g_getColorOfRGB("008000"))
						Text_player_name:setColor(g_getColorOfRGB("008000"))
					end
				else
					Text_player_down:setString(self:getMinScore(count))
					Text_player_name:setColor(g_getColorOfRGB("989898"))
					Text_player_down:setColor(g_getColorOfRGB("989898"))
					Text_player_name:setString(g_getStrById(620))	
					Text_player_score:setColor(g_getColorOfRGB("989898"))				
					Text_player_score:setString(g_getStrById(620))
				end
				if count <= 3 then
					Image_num:loadTexture('number_'..count..'.png', 1)
					Image_rank_bg:loadTexture("ui_activitychaos_"..count..".png",1)
					Text_player_rank:hide()
				else
					Image_rank_bg:loadTexture("ui_activitychaos_4.png",1)
					Image_num:hide()
					Text_player_rank:show()
					Text_player_rank:setString(count)
				end
				-- Text_player_down:setString(self:getMinScore(count))
				self.nodes.ListView_rank:pushBackCustomItem(item)
				count = count + 1
			else
				return
			end
		end
	end
end

function UIActivityChaos:getMinScore(value)
	-- dump(self.data.reward)
	for i,v in ipairs(self.data.reward) do
		if value <= v.rankmax and value >= v.rankmin then
			return v.parameter
		end
	end
	return 0
end

function UIActivityChaos:setranking()
	self.scoreRange = {}
	for i,v in ipairs(self.data.reward) do
		local data = {}
		data.parameter = v.parameter
		data.rankmax = v.rankmax
		data.rankmin =  v.rankmin 
		table.insert(self.scoreRange,data)
	end
	self.ranking = {}
	-- table.sort(self.data.ranklist,function (a,b) 
	-- 	return a.value > b.value
	-- end)
	for _i,_v in ipairs(self.data.ranklist) do
		for i,v in ipairs(self.scoreRange) do
			if self.ranking[v.rankmax] and #self.ranking[v.rankmax] >= v.rankmax - v.rankmin + 1 then 

			else
				if _v.value >= v.parameter then
					if not self.ranking[v.rankmax] then
						self.ranking[v.rankmax] = {}
					end
					table.insert(self.ranking[v.rankmax],_v)
					break
				end
			end
		end
	end
end

function UIActivityChaos:updateBoxBar()
	local ratio = 100 / self:getMaxScore()
	-- dump(self:getMaxScore())
	local posratio = (self.LoadingBar_score:getContentSize().width) / 100
	self.LoadingBar_score:setPercent(ratio * self.data.score)
	self.LoadingBar_score:removeAllChildren()
	for i,v in ipairs(self.data.boxreward) do
		local boxreward = self.Panel_box:clone()
		local Text_box = g_seekWidgetByName(boxreward,"Text_box")
		local Button_box = g_seekWidgetByName(boxreward,"Button_box",handler(self,self.getBoxAward))
		local Panel_box_effect = g_seekWidgetByName(boxreward,"Panel_box_effect")
		if g_isFinishByIndex(self.data.boxmark,i) then
			-- dump("已经领取")
			Text_box:show()
			Button_box:show()
			Panel_box_effect:show()
			-- Button_box:setTouchEnabled(false)
			Button_box:setEnabled(false)
		else
			if self.data.score >= v.score then
				-- dump("可以领取")
				Panel_box_effect:show()
				Text_box:show()
				Button_box:hide()
				Panel_box_effect:removeAllChildren()
				local effect = GameEffect.createEffect(self,4,94,nil,nil,false,true)
				effect:setScale(0.8)
			    effect:setPosition(cc.p(Panel_box_effect:getContentSize().width / 2, Panel_box_effect:getContentSize().height / 3))
			    effect:setAnimation(0,"box_1",true)
			    effect:addTo(Panel_box_effect)
			else
				-- dump("未达到要求")
				Text_box:show()
				Button_box:show()
				Panel_box_effect:hide()
				Button_box:setTouchEnabled(true)
				Button_box:setEnabled(true)
			end
			
		end
		boxreward.score = v.score
		boxreward.index = i
		boxreward.reward = v.reward
		Button_box.score = v.score
		Button_box.index = i
		Button_box.reward = v.reward
		Text_box:setString(v.score)
		boxreward:addTo(self.LoadingBar_score)
		boxreward:setPosition(cc.p(v.score * ratio * posratio-boxreward:getContentSize().width / 2,-boxreward:getContentSize().height / 3))
	end
end

function UIActivityChaos:getMaxScore()
	local max = 0
	for i,v in ipairs(self.data.boxreward) do
		if max < v.score then
			max = v.score
		end
	end
	return max
end

function UIActivityChaos:callOne()
	if self.data.isfree == 1 then
		local reader = activity_pb.MSG_ACTIVITY_CROSSLIMITPET_GET_REQ()
		reader.count = 1
		NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_CROSSLIMITPET_GET_REQ,reader)
	else
		if ItemCache.getItemCount(self.data.costitemid) < self.data.oneprice then
			g_showItemNotEnough(self.data.costitemid)
			return
		else
			local reader = activity_pb.MSG_ACTIVITY_CROSSLIMITPET_GET_REQ()
			reader.count = 1
			NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_CROSSLIMITPET_GET_REQ,reader)
		end
	end
end

function UIActivityChaos:callTen()
	if ItemCache.getItemCount(self.data.costitemid) < self.data.tenprice then
		g_showItemNotEnough(self.data.costitemid)
		return
	else
		local reader = activity_pb.MSG_ACTIVITY_CROSSLIMITPET_GET_REQ()
		reader.count = 10
		NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_CROSSLIMITPET_GET_REQ,reader)
	end
end

function UIActivityChaos:getBoxAward(sender)
	-- dump(self.data.score)
	-- dump(sender.score)
	-- dump(g_getFinishByIndex(self.data.boxmark,sender.index))
	if g_isFinishByIndex(self.data.boxmark,sender.index) then
		g_openDlgWithName("UIRewardBox",nil,{sender.reward})
		return
	end
	if self.data.score ~= 0 and sender.score <= self.data.score then
		local reader = activity_pb.MSG_ACTIVITY_CROSSLIMITPET_BOX_REQ()
		reader.pos = sender.index
		NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_CROSSLIMITPET_BOX_REQ, reader)
	else
		g_openDlgWithName("UIRewardBox",nil,{sender.reward})
	end
end

function UIActivityChaos:openRank()
	g_openDlgWithName("UIActivityChaosRank",nil,{rankdata = self.data.reward})
end

function UIActivityChaos:showrule()
	g_openDlgWithName("UIRule",nil,{nil,self.des})
end



function UIActivityChaos:onMessage(msgid,reader)
	if msgid == msg_pb.MSGID_ACTIVITY_CROSSLIMITPET_RESP and reader.returncode == 0 then
		local data = {}
		data.status = reader.status
		data.rank = reader.rank
		data.score = reader.score
		data.boxmark = reader.boxmark
		data.des = reader.des
		data.petid = reader.petid
		data.limit = reader.limitlv
		data.oneprice = reader.oneprice
		data.tenprice = reader.tenprice
		data.isfree = reader.isfree
		data.ranklist = {}
		data.sinfo = reader.sinfo
			for i,v in ipairs(reader.ranklist) do
				local heroData = {}
				heroData.headframe = v.head_frame
				heroData.modelid = v.modelid
				heroData.playername = v.playername
				heroData.serverid = v.serverid
				heroData.servername = v.servername
				heroData.servertitle = v.servertitle
				heroData.playerid = v.playerid
				heroData.headid = v.headid
				heroData.ranktype = v.ranktype
				heroData.value = v.value
				heroData.lv = v.lv
				table.insert(data.ranklist,heroData)
			end
		data.boxreward = {}
		for i,v in ipairs(reader.boxreward) do
			table.insert(data.boxreward,v)
		end
		data.reward = {}
		for i,v in ipairs(reader.reward) do
			local info = {}
			info.award = {}
			info.id = v.id
			info.rankmax = v.rankmax
			info.rankmin = v.rankmin
			info.parameter = v.parameter
			for _i,_v in ipairs(v.award) do
				local award = {}
				award.configid = _v.configid
				award.count = _v.count
				award.sort = _i
				table.insert(info.award,award)
			end
			table.sort(info.award,function (a,b)
				return a.sort > b.sort
			end)
			table.insert(data.reward,info)
		end
		data.pool = {}
		local count = 1
		for i,v in ipairs(reader.pool) do
			
			if i%2 == 0 then
				data.pool[count].num = v
				count = count + 1
			else
				if not data.pool[count] then
					data.pool[count] = {}
				end
				data.pool[count].configid = v
			end
			
		end
		self.data = data
			-- dump(self.data.ranklist)
		self.data.costitemid = reader.costitemid
		self.des = reader.sinfo.des

		if g_server_time >= self.data.sinfo.endimte then
			self.Button_10:hide()
			self.Button_1:hide()
		end
		if self.data.sinfo.status == 1 then
			self:setranking()
			self:updateItem()
			self:updateBtns()
			self:updateBoxBar()
			self:drawHreoInfo()
		else
			g_city_activity:drawEventsAct()
    		g_closeActivityView()
		end
	elseif msgid == msg_pb.MSGID_ACTIVITY_CROSSLIMITPET_BOX_RESP and reader.returncode == 0 then
		-- dump("+++++++++++++++++++++++++++++++++++++++++++++++++")
		-- printLog(reader)
		g_award(reader)
		NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_CROSSLIMITPET_REQ)
	elseif msgid == msg_pb.MSGID_ACTIVITY_CROSSLIMITPET_GET_RESP and reader.returncode == 0 then
		-- dump("+++++++++++++++++++++++++++++++++++++++++++++++++")
		-- printLog(reader)
		g_award(reader)

		NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_CROSSLIMITPET_REQ)
		
		-- self:updateBoxBar()

	end
end




return UIActivityChaos