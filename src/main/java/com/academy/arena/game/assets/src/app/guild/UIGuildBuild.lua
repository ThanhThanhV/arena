local UIGuildBuild = class("UIGuildBuild",UIBase)

function UIGuildBuild:onInit()
	self.csbPath = "res/ccs/UIGuildBuild.csb"
	self:createNode()
	self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.guildBuildData = g_tabSrc("TAB_GuildBuild")
	g_loadTextureByCode(self.nodes.Image_8,"res/icon/UITitle/title_36.png",self)
	self.Panel_builds = {}	
	for i=1,3 do
		self.Panel_builds[i] = g_seekWidgetByName(self._root,"Panel_build_"..i)
		self.Panel_builds[i].index = i
	end
	
	
	self.Text_totle_des = g_seekWidgetByName(self._root,"Text_totle_des")
	self.Panel_exp_lv = g_seekWidgetByName(self._root,"Panel_exp_lv")
	self.Panel_box_reward = g_seekWidgetByName(self._root,"Panel_box_reward")


	self.Text_lev_num = g_seekWidgetByName(self._root,"Text_lev_num")
	self.Text_rest_num = g_seekWidgetByName(self._root,"Text_rest_num")
	
	self.Button_help = g_seekWidgetByName(self._root,"Button_help",handler(self,self.openHelp))
	self.Image_hero = g_seekWidgetByName(self._root,"Image_hero")
	-- g_loadTextureByCode(self.Image_hero,"res/icon/UIGuild/guild_head_icon_".. GuildCache.myGuildData.icon .. ".png")
	g_seekWidgetByName(self._root,"Text_rest")
	g_seekWidgetByName(self._root,"Text_title")
	g_seekWidgetByName(self._root,"Text_lev")
	g_seekWidgetByName(self._root,"Text_close")
	self.Text_lev_num_0 = g_seekWidgetByName(self._root,"Text_lev_num_0")
	self.Panel_exp_lv = g_seekWidgetByName(self._root,"Panel_exp_lv")

	self.Text_exp = g_seekWidgetByName(self._root,"Text_exp")
	self.Image_exp_bg = g_seekWidgetByName(self._root,"Image_exp_bg")
	self.LoadingBar_exp = g_seekWidgetByName(self._root,"LoadingBar_exp")
	self.Text_totle_num = g_seekWidgetByName(self._root,"Text_totle_num"):setString(GuildCache.myGuildData.donate)
	self:updateDonate()
	self:updateLevel()
	self:updateDraw()
	
end

function UIGuildBuild:openHelp( ... )
	g_openDlgWithName("UIRule",nil,{3})
end

function UIGuildBuild:setBox()
	self.posX =self.LoadingBar_exp:getContentSize().width
	self.LoadingBar_exp:removeAllChildren()
	for i,v in ipairs(g_tabSrc("TAB_GuildContribute")) do
		local item = self.Panel_box_reward:clone()
		local Text_box_reward = g_seekWidgetByName(item,"Text_box_reward")
		local Image_box = g_seekWidgetByName(item,"Image_box"):show()--:loadTexture("ui_guildbuild_"..9+i-1 ..".png",1)
		local Panel_box_reward_effect = g_seekWidgetByName(item,'Panel_box_reward_effect')

		if GuildCache.myGuildData.donate < v.TotalExp then --不可领
			g_loadTextureByCode(Image_box, "res/icon/Box/box_"..i..".png",self)
			Panel_box_reward_effect:removeAllChildren()
		else --可领取
			if g_isFinishByIndex(GuildCache.myGuildData.boxreward, i) then
				g_loadTextureByCode(Image_box, "res/icon/Box/box_open_"..i..".png",self)
				Panel_box_reward_effect:removeAllChildren()
			else
				Image_box:hide()
				g_loadTextureByCode(Image_box, "res/icon/Box/box_"..i..".png",self)
				local effect = GameEffect.createEffect(self,4,94, nil, nil, false, false)
			    effect:setPosition(cc.p(Panel_box_reward_effect:getContentSize().width / 2,0))
			    effect:setScale(0.75)
			    effect:setAnimation(0,"box_"..i,true)
			    effect:addTo(Panel_box_reward_effect)
			end
		end

		item:setPosition((self.posX -item:getContentSize().width/2) * v.TotalExp/3000 ,-item:getContentSize().height/2)
		item.index = i
		item.data = v
		Text_box_reward:setString(v.TotalExp)
		item.isReward = g_isFinishByIndex(GuildCache.myGuildData.boxreward, i)
		self.LoadingBar_exp:addChild(item)
		
		UIBase:addTouchEventListenerWithType(item,handler(self,self.getreward))
	end


end

function UIGuildBuild:getreward(sender)
	local data = sender.data
	local isReward = sender.isReward
	local pos = sender.index
	if GuildCache.myGuildData.donate < data.TotalExp or isReward then
		local boxReward = {}
		for i,v in ipairs(g_tabSrc("TAB_GuildContribute")) do
			if v.id == sender.index then
				for k,m in ipairs(g_tabSrc("TAB_Drop")) do
					local box = {}
					if v.Dropid == m.DropID then
						box.configid = m.DropItemID
						box.count = m.MinDropNum
						table.insert(boxReward,box)
					end
				end
			end
		end
			dump(boxReward)
		g_openDlgWithName("UIRewardBox",nil,{boxReward})
	else --可领取
		local reader = faction_pb.MSG_FACTION_DONATEBOX_REQ()
		reader.boxindex = pos
		NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_DONATEBOX_REQ,reader)
	end
end

function UIGuildBuild:sendBuild(sender)
	if g_player.buildcount == 0 then
		print("建设次数没了")
		-- g_showTipsById(560)
		return
	end
	local data = self.Panel_builds[sender.index].data
	local costId = data.u_NeedItem[1]
	local costNum = data.u_NeedItem[2]

	if ItemCache.getItemCount(costId) < costNum then
		g_showItemNotEnough(costId)
		return
	end
	GameUserDefault.setInteger(g_player.id .. "buildType",sender.index)

	local reader = faction_pb.MSG_FACTION_BUILD_REQ()
	reader.build = sender.index
	NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_BUILD_REQ,reader)
	-- self:playEffect()
end

function UIGuildBuild:updateLevel()
	if FAXINGNAME == 'moya' or string.find(FAXINGNAME,"moya") then
		self.Text_lev_num:setString(g_getStrById(53) .. GuildCache.myGuildData.lv)
	elseif FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" then
		self.Text_lev_num:setString(g_getStrById(53) .. GuildCache.myGuildData.lv)
	else
		self.Text_lev_num:setString(GuildCache.myGuildData.lv .. g_getStrById(53))
	end
	local maxExp = g_tab("TAB_Guild",GuildCache.myGuildData.lv,"Exp")
	if GuildCache.myGuildData.lv + 1 > #g_tab("TAB_Guild") then
		self.Text_lev_num_0:hide()
		self.nodes.Text_lev_0:hide()
	else
		self.Text_lev_num_0:show()
		self.nodes.Text_lev_0:show()
		self.Text_lev_num_0:setString(string.format(g_getStrById(910),g_tab("TAB_Guild",GuildCache.myGuildData.lv + 1,"MemberLimit")))
	end
	-- self.Text_exp:setString(GuildCache.myGuildData.exp.."/"..maxExp)
	-- self.LoadingBar_exp:setPercent(GuildCache.myGuildData.exp*100/maxExp)
end

function UIGuildBuild:updateDonate()
	local maxCount = g_tab("TAB_GlobleValue",106,"Value")
	-- self.Text_totle_num:setString(string.format(g_getStrById(),g_tab("TAB_Guild",GuildCache.myGuildData.donate,"MemberLimit")))
	self.LoadingBar_exp:setPercent(GuildCache.myGuildData.donate/3000*100)
	self.Text_totle_num:setString(GuildCache.myGuildData.donate)
	self:setBox()
end

function UIGuildBuild:updateDraw()
	for i,v in ipairs(self.Panel_builds) do
		local data = self.guildBuildData[i]
		local Panel_build = self.Panel_builds[i]
		-- Panel_build.Image_choose = g_seekWidgetByName(Panel_build,"Image_choose"):hide()
		Panel_build.data = data
		local Image_cost = g_seekWidgetByName(Panel_build,"Image_cost")
		local Text_cost_num = g_seekWidgetByName(Panel_build,"Text_cost_num")
		local Button_sure = g_seekWidgetByName(Panel_build,"Button_sure",handler(self,self.sendBuild))
		local Text_sure = g_seekWidgetByName(Panel_build,"Text_sure")
		Button_sure.index = i
		local Image_reward_over = g_seekWidgetByName(Panel_build,"Image_reward_over")

		if g_player.buildcount <= 0 then
			if i == GameUserDefault.getInteger(g_player.id .. "buildType") then
				Image_reward_over:show()
				Button_sure:hide()
			else
				Image_reward_over:hide()
				Button_sure:show()
				g_gray(Button_sure)
				Text_sure:setString(g_getStrById(410))
			end
		else
			g_disGray(Button_sure)
			Button_sure:show()
			Image_reward_over:hide()
			Button_sure:setBright(true)
			Text_sure:setString(g_getStrById(409))
		end
		
		local Image_gets={
			g_seekWidgetByName(Panel_build,"Image_get_1"),
			g_seekWidgetByName(Panel_build,"Image_get_2")
		}
		local Text_get_nums={
			g_seekWidgetByName(Panel_build,"Text_get_num_1"),
			g_seekWidgetByName(Panel_build,"Text_get_num_2")
		}
	
		local costId = data.u_NeedItem[1]
		local costNum = data.u_NeedItem[2]

		local Icon = g_tab("TAB_Item",costId,"Icon")
		-- Image_cost:loadTexture("item_"..Icon..".png",1)
		g_loadTextureByCode(Image_cost,"res/icon/Item/item_"..costId..".png",self)
		Text_cost_num:setString(costNum)

		for k,get in ipairs(data.u_Reward) do
			local id = get[1]
			local num = get[2]
			local Icon = g_tab("TAB_Item",id,"Icon")
			-- Image_gets[k]:loadTexture("item_"..Icon..".png",1)
			Text_get_nums[k]:setString(num)
		end

		g_seekWidgetByName(Panel_build,"Text_get_des")
		g_seekWidgetByName(Panel_build,"Text_cost_des")
		g_seekWidgetByName(Panel_build,"Text_build_name"):setString(data.s_Describe)
	end
	-- body
end

function UIGuildBuild:playEffect()
	-- local effect = g_playUIeffect(1070,nil,nil,true)
	-- effect:getAnimation():playWithIndex(0,-1,0)
	-- effect:setPosition(cc.p(self.Panel_exp_lv:getContentSize().width/2,self.Panel_exp_lv:getContentSize().height/2))
	-- self.Panel_exp_lv:addChild(effect)
end

function UIGuildBuild:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_PLAYER_UPDATE_RESP then
		self:updateDonate()
	elseif msgId == msg_pb.MSGID_FACTION_UPATE_BASE_RESP then
		self:updateLevel()
	elseif msgId == msg_pb.MSGID_FACTION_BUILD_RESP then
		self:updateLevel()
		self:updateDonate()
		self:updateDraw()
		-- self:showReddot()
		if reader.award and #reader.award > 0 then
			-- HistoryCache.checkAward(reader.award)
			g_openDlgWithName("UIReward",nil,reader.award)
		end
	elseif msgId == msg_pb.MSGID_FACTION_DONATEBOX_RESP then
		if reader.returncode then
			NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_LIST_REQ)
			if reader.award and #reader.award > 0 then
				g_openDlgWithName("UIReward",nil,reader.award)
			end
		end
	elseif msgId == msg_pb.MSGID_FACTION_LIST_RESP then
		self:setBox()
	end
end

return UIGuildBuild