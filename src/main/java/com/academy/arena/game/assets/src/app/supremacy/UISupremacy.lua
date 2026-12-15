local UISupremacy = class("UISupremacy",UIBase)
function UISupremacy:onInit()
	self.csbPath = "res/ccs/UISupremacy.csb"
	self:createNode()
	CrosspvpCache.lastRank = CrosspvpCache.rank
	g_seekWidgetByName(self._root, "Button_back", handler(self, self.close))
	self.Button_challenge = g_seekWidgetByName(self._root,"Button_challenge",handler(self,self.changePage))
	self.Button_Season = g_seekWidgetByName(self._root,"Button_Season",handler(self,self.changePage))
	self.Button_rank = g_seekWidgetByName(self._root,"Button_rank",handler(self,self.changePage))
	self.Button_reward = g_seekWidgetByName(self._root,"Button_reward",handler(self,self.changePage))
	self.Text_time = g_seekWidgetByName(self._root,"Text_time")
	self.Panel_rank_show = g_seekWidgetByName(self._root,"Panel_rank_show")
	self.Panel_get_item = g_seekWidgetByName(self._root,"Panel_get_item")
	self.Panel_goods = g_seekWidgetByName(self._root,"Panel_goods")
	self.Panel_state_fight = g_seekWidgetByName(self._root,"Panel_state_fight")
	self.Text_time = g_seekWidgetByName(self._root,"Text_time")
	self.Text_recovery_time = g_seekWidgetByName(self._root,"Text_recovery_time")
	self.Button_apply = g_seekWidgetByName(self.nodes.Panel_challenge,"Button_apply",handler(self,self.sureApply))
	self.Text_refresh = g_seekWidgetByName(self.nodes.Panel_challenge,"Text_refresh")
	self.Text_recovery_time_0 = g_seekWidgetByName(self._root,"Text_recovery_time_0")
	self.panels = {self.nodes.Panel_challenge,self.nodes.Panel_Season,self.nodes.Panel_rank,self.nodes.Panel_reward}
	for i,v in ipairs(self.panels) do
		v:hide()
	end
	self.btns = {self.Button_challenge,self.Button_Season,self.Button_rank,self.Button_reward }
	self.Button_world_lv = g_seekWidgetByName(self._root,"Button_world_lv",handler(self,self.showWordlLv))
	self.Button_tips = g_seekWidgetByName(self._root,"Button_tips",function ( ... )
		g_openDlgWithName("UIRule",nil,{107})
	end)
	self.Image_challenge = g_seekWidgetByName(self.nodes.Panel_challenge,"Image_challenge"):hide()
	self.Button_report =  g_seekWidgetByName(self.nodes.Panel_challenge,"Button_report",handler(self,self.openReport))
	self.nodes.Button_refresh:hide()
	self.RichTexts = {}
	self.Text_clickit = {}
	self.Button_tips:hide()
	for i,v in ipairs(self.btns) do
		v.index = i
	end
	NetWorkManager.sendMsg(msg_pb.MSGID_CROSSPVP_INFO_REQ)
end

function UISupremacy:showWordlLv( ... )
    g_openDlgWithName("UIWorldLv",DlgManager._border,{ischange = true})
end

function UISupremacy:changeStatus()
	self.week = tonumber( os.date("%w",g_server_time))
	-- if self.week == 2 or self.week == 4 or self.week == 6 then
	self.openFight = g_tab("TAB_GlobleValue",10373,"Value")
	self.fightDay = {
		math.floor(246 / 100),
		math.floor(246 % 100 / 10),
		math.floor(246 % 10),
	}
	
	if self.week == self.fightDay[1] or self.week == self.fightDay[2] or self.week == self.fightDay[3] then
		self.isnotOpen = false
	else
		self.isnotOpen = true
	-- 	self.Text_time:hide()
	-- 	self.Text_recovery_time:hide()
	-- else
	-- 	self.Text_time:show()
	-- 	self.Text_recovery_time:show()
	end
	dump(self.week)
end

function UISupremacy:changePage(sender)
	for i,v in ipairs(self.panels ) do
		if i == sender.index then
			self.btns[i]:setEnabled(false)
			v:show()
		else
			self.btns[i]:setEnabled(true)
			v:hide()
		end
	end
	if self.boxeffect then
		for i,v in ipairs(self.boxeffect) do
			v:removeAllChildren()
		end
	end
	self.selectPage = sender.index
	if sender.index == 1 then
		self:drawChallenge(self.panels[sender.index])
	elseif sender.index == 2 then
		NetWorkManager.sendMsg(msg_pb.MSGID_CROSSPVP_LIST_REQ)
	elseif sender.index == 3 then
		NetWorkManager.sendMsg(msg_pb.MSGID_CROSSPVP_LIST_REQ)
	elseif sender.index == 4 then
		self:drawReward(self.panels[sender.index])
	end

end
--挑战
function UISupremacy:drawChallenge(node)
	self.Button_tips:show()
	self.Text_complete = g_seekWidgetByName(node,"Text_complete")
	self.LoadingBar_miss = g_seekWidgetByName(node,"LoadingBar_miss")
	self.Panel_floor = g_seekWidgetByName(node,"Panel_floor"):show()
	self.Panel_floor:removeAllChildren()
	self.Image_challenge = g_seekWidgetByName(node,"Image_challenge")
	local Text_rank = g_seekWidgetByName(node,"Text_rank")
	local Text_num = g_seekWidgetByName(self.Image_challenge,"Text_num")
	self.Text_fight = g_seekWidgetByName(self.Image_challenge,"Text_fight"):show()
	self.Text_item = g_seekWidgetByName(node,"Text_item")
	self.Image_277 = g_seekWidgetByName(node,"Image_277")
	self.Text_func_time = g_seekWidgetByName(node,"Text_func_time")
	self.Button_item = g_seekWidgetByName(node,"Button_item")

	UIBase:addTouchEventListenerWithType(self.Button_item,function()
		g_openDlgWithName("UIArenaBuy", nil, {buyid = CrosspvpCache.cost[1][1]})
	end,nil,1)
	g_loadTextureByCode(self.Image_277,"res/icon/Item/item_"..CrosspvpCache.cost[1][1]..".png")
	g_showItemTips(self.Image_277,{configid = CrosspvpCache.cost[1][1]})
	self.Text_item:setString(ItemCache.getItemCount(CrosspvpCache.cost[1][1]))
	self:calTime()
	self:showLastDayTips()
	if not self.Text_rank then
		self.Text_rank = g_createRichLabelByCopy(Text_rank,"")
	end
	if CrosspvpCache.rank > 0 then
		self.Text_rank:setString(string.format(g_getStrById(4218),CrosspvpCache.rank))
	else
		self.Text_rank:setString(string.format(g_getStrById(4218),g_getStrById(624)))
	end
	if not self.Text_num then
		self.Text_num = g_createRichLabelByCopy(Text_num,string.format( g_getStrById(4219),CrosspvpCache.score))
	else
		self.Text_num:setString(string.format( g_getStrById(4219),CrosspvpCache.score))
	end
	
	self.Text_fight:setString(g_getBigNumString( CrosspvpCache.fightpower))
	self.Button_refresh = g_seekWidgetByName(node,"Button_refresh",handler(self,self.refresh))
	g_seekWidgetByName(node,"Button_shop",handler(self,self.openShop))
	self:addReddot(self.__cname, self.nodes.Button_shop, -16, -16, CrosspvpCache.shopReddot, 3)
	g_seekWidgetByName(node,"Button_array",handler(self,self.openLine))
	
	self:updateBoxBar()
	self:sortRivallist(node)
end

function UISupremacy:sortRivallist(node)
	local data = table.clone(CrosspvpCache.rival_list)
	table.sort(data , function(a,b)
		return a.fightpower > b.fightpower
	end )
	self:drawHero(node,CrosspvpCache.rival_list)

end


function UISupremacy:calTime()
	if CrosspvpCache.start_time == 0 then
		self.Text_func_time:hide()
		self.nodes.Text_count_down:hide()
	else
		self.Text_func_time:show()
		self.nodes.Text_count_down:show()
	end
	local str = g_FormatUnixTime2Date(CrosspvpCache.start_time).month..g_getStrById(1041) .. g_FormatUnixTime2Date(CrosspvpCache.start_time).day .. g_getStrById(1042)
	self.endTime = CrosspvpCache.start_time + tonumber(g_tab("TAB_GlobleValue",10375,"Value")) + tonumber(g_tab("TAB_GlobleValue",10374,"Value") - 1) * 24 * 3600
	local endstr = g_FormatUnixTime2Date(self.endTime).month..g_getStrById(1041) .. g_FormatUnixTime2Date(self.endTime).day .. g_getStrById(1042)
	self.Text_func_time:setString(str.."-"..endstr)
end


function UISupremacy:showLastDayTips()
	local openTime = GameUserDefault.getString("supremacy_showLastDayTips_"..g_player.id)
	local isShow = false
	if openTime == '' or tonumber(openTime) ~= CrosspvpCache.start_time then
		isShow = true
	end
	if isShow and self.endTime - g_server_time <= 23 * 3600 and self.week ~= 0 then
		g_openDlgWithName("UISureAgain"):setData(g_getStrById(4588), function()
			GameUserDefault.setString("supremacy_showLastDayTips_"..g_player.id,CrosspvpCache.start_time)
		end,nil,nil,nil,nil,nil,true)
	end
end

function UISupremacy:updateBoxBar()
	self.winBoxinfo = g_tabSrc("TAB_CrossPvpWinReward")
	local maxnum = self:getMaxBoxNum()
	local  num = CrosspvpCache.victory_count or 0
	self.Panel_mission_show = g_seekWidgetByName(self.nodes.Panel_challenge,"Panel_mission_show")
	local Text_complete = g_seekWidgetByName(self.nodes.Panel_challenge,"Text_complete")
	Text_complete:setString(string.format( g_getStrById(4171),num,maxnum))
	local LoadingBar_miss = g_seekWidgetByName(self.nodes.Panel_challenge,"LoadingBar_miss")
	if num == 0 then
		LoadingBar_miss:setPercent(0)
	else
		LoadingBar_miss:setPercent(100 / maxnum * (num + 1) * 0.5)
		LoadingBar_miss:setPercent(100 * num / self:getMaxBoxNum() )
	end
	self.boxeffect = {}
	for i,v in ipairs(self.winBoxinfo) do
		local box = self.Panel_mission_show:clone()
		local Panel_items_effect = g_seekWidgetByName(box,"Panel_items_effect")
		local Image_item_bg = g_seekWidgetByName(box,"Image_item_bg")
		-- local 
		local dropdatas = {}
		for _i,_v in ipairs(g_tabSrc("TAB_Drop")) do
			if v.Drop == _v.DropID then
				local data = {}
				data.configid = _v.DropItemID
				data.count = _v.MaxDropNum
				data.netData = {}
				data.netData.configid = _v.DropItemID
				data.netData.count = _v.MaxDropNum
				table.insert(dropdatas, data)
			end
		end
		box.dropdatas = dropdatas
		box.isGetward = false
		Panel_items_effect:removeAllChildren()
		local effectIndex = 1
		if i <= 2 then
			effectIndex = 1
			g_loadTextureByCode(Image_item_bg,"res/icon/Box/box_1.png",self)
		elseif i == 3 then
			effectIndex = 2
			g_loadTextureByCode(Image_item_bg,"res/icon/Box/box_2.png",self)
		elseif i == 4 then
			effectIndex = 3
			g_loadTextureByCode(Image_item_bg,"res/icon/Box/box_3.png",self)
		end
		if v.WinTimes <= num then
			box.isGetward = true
			if CrosspvpCache.box_win >= v.WinTimes then
				box.isGetward = false
				Image_item_bg:show()
				g_loadTextureByCode(Image_item_bg,"res/icon/Box/box_open_"..effectIndex..".png",self)
			else
				Image_item_bg:hide()
				local effect = GameEffect.createEffect(self,4,94,nil,nil,false,true)
				effect:setScale(0.8)
			    effect:setPosition(cc.p(Panel_items_effect:getContentSize().width / 2, Panel_items_effect:getContentSize().height / 5))
			    effect:setAnimation(0,"box_1",true)
			    effect:addTo(Panel_items_effect)
			    table.insert(self.boxeffect,Panel_items_effect)
			end
		end
		self:addTouchEventListenerWithType(box,function (sender)
			if box.isGetward then
				if self:getcurboxaward() ~=  v.WinTimes then
					g_showTipsById(741)
					return
				end
				NetWorkManager.sendMsg(msg_pb.MSGID_CROSSPVP_VICTORY_AWARD_REQ)
			else
				g_openDlgWithName("UIRewardBox",nil,{dropdatas,g_getStrById(4172)})
			end
		end)
		local Text_mission_name = g_seekWidgetByName(box,"Text_mission_name")
		Text_mission_name:setString(v.WinTimes)
		local x = self.Panel_floor:getContentSize().width / maxnum
		box:setPosition(x * v.WinTimes + 4,0)
		box:setAnchorPoint(0.5,0.5)
		box:addTo(self.Panel_floor)
	end
end

function UISupremacy:getcurboxaward()
	for i,v in ipairs(self.winBoxinfo) do
		if CrosspvpCache.box_win < v.WinTimes then
			return v.WinTimes
		end
	end
end

function UISupremacy:getMaxBoxNum()
	return self.winBoxinfo[#self.winBoxinfo].WinTimes
end

function UISupremacy:openBox(sender)
	g_openDlgWithName("UIRewardBox",nil,{{sender.dropdatas}})
end

function UISupremacy:drawHero(parent,data)
	local data = table.clone(data)
	if parent:getName() == "Panel_challenge" then
		table.sort( data, function(a,b)
			return a.score < b.score
		end )
	end
	for i=1,3 do
		local v = data[i]
		local hero = g_seekWidgetByName(parent,"Panel_hero_"..i)
		local Panel_hero = g_seekWidgetByName(hero,"Panel_hero")
		local Text_hero_name = g_seekWidgetByName(hero,"Text_hero_name"):show()
		local Text_hero_num =g_seekWidgetByName(hero,"Text_hero_num")
		local Button_click = g_seekWidgetByName(hero,"Button_click")
		local Text_num = g_seekWidgetByName(hero,"Text_num")
		local Text_none = g_seekWidgetByName(hero,"Text_none")
		Panel_hero:stopAllActions()
	    Panel_hero:removeAllChildren()
		if v and v.playerid then
			Text_none:hide()
			if parent:getName() == "Panel_challenge" then
				Button_click:show()
				Text_hero_name:setString("["..v.server_title.."]"..v.name)
				local Image_43 = g_seekWidgetByName(hero,"Image_43")
				local Text_fight = g_seekWidgetByName(hero,"Text_fight"):show()
				Text_fight:setString(g_getBigNumString(v.fightpower))
				g_loadTextureByCode(Image_43,"res/icon/Item/item_"..CrosspvpCache.cost[1][1]..".png")
				-- Text_hero_num:setString(g_getStrById(819)..v.score)
				if self.RichTexts[i] then
					self.RichTexts[i]:show()
					self.RichTexts[i]:setString(string.format(g_getStrById(4219),v.score))
				else
					local text = g_createRichLabelByCopy(Text_hero_num,string.format(g_getStrById(4219),v.score),OUTLINE_FLAG)
					table.insert(self.RichTexts,text)
				end
				Text_num:setString(CrosspvpCache.cost[1][2])
				Button_click.rival = v
				UIBase:addTouchEventListenerWithType(Button_click,function(sender)
					if ItemCache.getItemCount(CrosspvpCache.cost[1][1]) < CrosspvpCache.cost[1][2] then
						g_showItemNotEnough(CrosspvpCache.cost[1][1])
						return
					end
					if (self.week ~= self.fightDay[1] and self.week ~= self.fightDay[2] and self.week ~= self.fightDay[3]) or g_server_time >= self.endTime then
						g_showTipsById(4217)
						return
					end
					if not CrosspvpCache.islinehasHero(32) then
						g_openDlgWithName("UILine",DlgManager._ui,{
					        _type = GameConst.FIGHT_TYPE_5004,
					        line_type = 32,
					        uifrom = 'UISupremacy',
					        page = 1,
					        uifromZOrder = DlgManager._ui,
					    })
						return
					end
					self.chanllge = sender.rival
					NetWorkManager.sendMsg(msg_pb.MSGID_LINEUP_LIST_REQ)
				end)
			else
				Button_click:show()
				local Image_hero_hand = g_seekWidgetByName(hero,"Image_hero_hand")
				local Panel_hero_hand = g_seekWidgetByName(hero,"Panel_hero_hand")
				self:addTouchEventListenerWithType(Panel_hero_hand,function ()
					g_look_other_player({playerid = v.playerid,serverinstance = v.server_instance })
				end)
				g_setPlayerIcon(self,Image_hero_hand,v.headid,v.frameid,nil,v.level)
				Text_hero_name:setString("["..v.server_title.."]"..v.name)
				local Text_click = g_seekWidgetByName(hero,"Text_click")
				Text_click:setString(v.praise)
				local isShow = false
				if g_isFinishByIndex(CrosspvpCache.praise, 4 - i) then
					Button_click:setEnabled(false)
				else
					isShow = true
					Button_click:setEnabled(true)
				end
				self:addSingleReddot( Button_click, -5, -5, function()
						return isShow
					end, 1)
				UIBase:addTouchEventListenerWithType(Button_click,function(sender)
					local  reader = crosspvp_pb.MSG_CROSSPVP_PRAISE_REQ()
					reader.playerid = v.playerid 
					reader.rank = i
					NetWorkManager.sendMsg(msg_pb.MSGID_CROSSPVP_PRAISE_REQ,reader)
				end)
			end
			Panel_hero.data = v
			self:setPanelHero(Panel_hero,i)
		else
			Text_none:show()
			Button_click:hide()
			Text_hero_name:hide()
			if parent:getName() == "Panel_challenge" then
				Text_hero_num:hide()
				if self.RichTexts[i] then
					self.RichTexts[i]:hide()
				end
				g_seekWidgetByName(hero,"Text_fight"):hide()
				g_seekWidgetByName(hero,"Image_zhanli_bg"):hide()
			else
				g_seekWidgetByName(hero,"Panel_hero_hand"):hide()
			end
		end
	end
	self:showReddot()
end

function UISupremacy:setPanelHero(node,index)
    local data = nil
    data = node.data
    node:stopAllActions()
    node:removeAllChildren()
    -- if not self.isActiveOpen or not data then
    --     data = self.randomHero[index]
        -- local heroBase = LocalData.getHeroBaseInfo(data.id, data.InitialStar).RoleShapesID
        -- local effect = GameEffect.createEffect(self,0, heroBase, nil, nil, false, true)
        -- effect:setScale(0.4)
        -- effect:setPosition(cc.p(node:getContentSize().width / 2, 0))
        -- effect:setAnimation(0,"holdon",true)
        -- effect:addTo(node)
    -- else
        if data then
            local effect = GameEffect.createEffect(self,0, g_Modelid(data.modelid), nil, nil, false, true)
            effect:setScale(0.4)
            effect:setPosition(cc.p(node:getContentSize().width / 2, 0))
            effect:setAnimation(0,"holdon",true)
            effect:addTo(node)
        end
    -- end
end

function UISupremacy:refresh()
	if self.isnotOpen then
		g_showTipsById(4217)
		return
	end
	self.reshendTime = g_server_time + 3
	NetWorkManager.sendMsg(msg_pb.MSGID_CROSSPVP_REFRESH_REQ)
end

function UISupremacy:openShop()
	-- g_openDlgWithName("UISupremacyShop",nil)
	-- self:showReddot()
	PushManager.push()
	g_openDlgWithName("UIServerShop",nil,{shopId = 41})
end

function UISupremacy:openReport()
	g_openDlgWithName("UISupremacyVideo",nil)
	GameUserDefault.setString("supremacy_chanllgeVideo_"..g_player.id,CrosspvpCache.oldvideoredid)
	self:addReddot(self.__cname, self.Button_report, -10, -10, CrosspvpCache.redpotchanllgeVideo,1)
	-- self:remReddot()
	-- NetWorkManager.sendMsg(msg_pb.MSGID_CROSSPVP_RECORD_REQ)

end

function UISupremacy:openLine()
	if self.isNotdefLine then
		g_showTipsById(4266)
		return
	end
    NetWorkManager.sendMsg(msg_pb.MSGID_LINEUP_LIST_REQ)
end

function UISupremacy:sureApply()
	if not CrosspvpCache.islinehasHero(32) then
		self:openLine()
		return
	end
	CrosspvpCache.copyLines()
	NetWorkManager.sendMsg(msg_pb.MSGID_CROSSPVP_SIGN_IN_REQ)
end

--赛季荣耀
function UISupremacy:drawReason(node)
	local Text_rank = g_seekWidgetByName(node,"Text_rank")
	local Text_rank_max = g_seekWidgetByName(node,"Text_rank_max")
	if not self.Text_rank_reason then
		self.Text_rank_reason = g_createRichLabelByCopy(Text_rank,"")
	end
	if CrosspvpCache.rank and CrosspvpCache.rank ~= 0 then
		self.Text_rank_reason:setString(string.format(g_getStrById(4221), CrosspvpCache.rank))
	else
		self.Text_rank_reason:setString(string.format(g_getStrById(4221), g_getStrById(624)))
	end
	-- Text_rank:setColor(g_getColorOfRGB("008000"))
	-- Text_rank_max:setColor(g_getColorOfRGB("008000"))
	if not self.Text_rank_max then
		self.Text_rank_max = g_createRichLabelByCopy(Text_rank_max,"")
	end
	if CrosspvpCache.max_rank and CrosspvpCache.max_rank ~= 0 then
		self.Text_rank_max:setString(string.format(g_getStrById(4222), CrosspvpCache.max_rank))
	else
		self.Text_rank_max:setString(string.format(g_getStrById(4222), g_getStrById(624)))
	end
	self:drawHero(node,CrosspvpCache.list)
end
--排行榜
function UISupremacy:drawRank(node)
	
	local Image_no_list = g_seekWidgetByName(node,"Image_no_list"):hide()
	local ListView_rank = g_seekWidgetByName(node,"ListView_rank")
	local Image_rank_all_my = g_seekWidgetByName(node,"Image_rank_all_my")
	local Text_rank_all_my = g_seekWidgetByName(node,"Text_rank_all_my")
	local Image_rankhead_my = g_seekWidgetByName(node,"Image_rankhead_my")
	local Text_rankpower_my_num = g_seekWidgetByName(node,"Text_rankpower_my_num")
	local Text_rank_my_name = g_seekWidgetByName(node,"Text_rank_my_name")
	local Button_clickit_my = g_seekWidgetByName(node,"Button_clickit_my")
	local Text_clickit_my = g_seekWidgetByName(node,"Text_clickit_my")
	local Text_no_list_des = g_seekWidgetByName(node,"Text_no_list_des")
	g_setPlayerIcon(self,Image_rankhead_my,g_player.configid,g_player.head_frame,nil,g_player.lv)
	Text_rank_my_name:setString(g_name_decode( g_player.name))
	Text_rankpower_my_num:setString(g_getBigNumString(CrosspvpCache.fightpower))
	if self.Text_clickit_my then
		self.Text_clickit_my:setString(string.format( g_getStrById(4220),CrosspvpCache.score))
	else
		self.Text_clickit_my = g_createRichLabelByCopy(Text_clickit_my,string.format( g_getStrById(4220),CrosspvpCache.score))
	end
	if CrosspvpCache.rank and CrosspvpCache.rank ~= 0 then
		if CrosspvpCache.rank <= 3 then
			Image_rank_all_my:show()
			Image_rank_all_my:loadTexture('number_'..CrosspvpCache.rank..'.png', 1)
			Text_rank_all_my:hide()
		else
			Image_rank_all_my:hide()
			Text_rank_all_my:show()
			Text_rank_all_my:setString(CrosspvpCache.rank)
		end
	else
		Image_rank_all_my:hide()
		Text_rank_all_my:setString(g_getStrById(624))
	end
	if #CrosspvpCache.list > 0 then
		ListView_rank:stopAllActions()
		ListView_rank:removeAllChildren()
		local rank = {}
		for i,v in ipairs(CrosspvpCache.list) do
			if #rank < 100 then
				table.insert(rank,v)
			end	
		end
		local args = {
				    parentUI = self, -- 父节点
				    listView = ListView_rank, -- 列表
				    num = 1, --每行多少列
				    datas = rank, --所有数据
				    item = self.Panel_rank_show, -- 需要多次创建的控件
				    updateFunc = handler(self,self.upDateList), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
				    maxNum = #rank, --最大数据  应该跟datas 长度 一样
				    itemAction = nil, -- 控件效果 有默认的
				    parentLayer = nil, -- 默认参数 可以不传
				    boder = nil, -- 默认参数 可以不传 会自动计算
				    index = nil, -- 默认参数 可以不传 默认从1 开始
				    haveAction = nil, -- 是否要动画
				    showNum = 6 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
				}
		g_createListViewItemNew(args)
	else
		Image_no_list:show()
		Text_no_list_des:setString(g_getStrById(660))
	end
	-- g_setPlayerIcon(self,Image_rankhead_my,g_player.configid,g_player.head_frame,nil,g_player.lv)
	-- Text_rank_my_name:setString(g_name_decode( g_player.name))
	-- Text_rankpower_my_num:setString(g_player.fightpower)
	-- if self.Text_clickit_my then
	-- 	self.Text_clickit_my:setString(string.format( g_getStrById(4220),CrosspvpCache.score))
	-- else
	-- 	self.Text_clickit_my = g_createRichLabelByCopy(Text_clickit_my,string.format( g_getStrById(4220),CrosspvpCache.score))
	-- end
	-- if self.playerRank and self.playerRank ~= 0 then
	-- 	if self.playerRank <= 3 then
	-- 		Image_rank_all_my:show()
	-- 		Image_rank_all_my:loadTexture('number_'..self.playerRank..'.png', 1)
	-- 		Text_rank_all_my:hide()
	-- 	else
	-- 		Image_rank_all_my:hide()
	-- 		Text_rank_all_my:show()
	-- 		Text_rank_all_my:setString(self.playerRank)
	-- 	end
	-- else
	-- 	Image_rank_all_my:hide()
	-- 	Text_rank_all_my:setString(g_getStrById(624))
	-- end
	-- ListView_rank:pushBackCustomItem(Panel_rank_show)
end

function UISupremacy:upDateList(item)
	self:addTouchEventListenerWithType(item,function ()
		g_look_other_player({playerid = item.data.playerid,serverinstance = item.data.server_instance })
	end)
	local Image_rank_all = g_seekWidgetByName(item,"Image_rank_all")
	local Text_rank_all = g_seekWidgetByName(item,"Text_rank_all")
	local Image_rankhead = g_seekWidgetByName(item,"Image_rankhead")
	local Text_rankpower_num = g_seekWidgetByName(item,"Text_rankpower_num")
	local Text_rank_name = g_seekWidgetByName(item,"Text_rank_name")
	local Text_clickit = g_seekWidgetByName(item,"Text_clickit")
	if item.index <= 3 then
		Image_rank_all:show()
		Image_rank_all:loadTexture('number_'..item.index..'.png', 1)
		Text_rank_all:hide()
	else
		Image_rank_all:hide()
		Text_rank_all:show()
		Text_rank_all:setString(item.index)
	end
	if item.data.playerid == g_player.id then
		self.playerRank = item.index
	end
	g_setPlayerIcon(self,Image_rankhead, item.data.configid or item.data.headid, item.data.headframe or item.data.frameid , nil, item.data.level)
	Text_rank_name:setString("["..item.data.server_title.."]"..g_name_decode(item.data.name))
	Text_rankpower_num:setString(g_getBigNumString(item.data.fightpower))
	if self.Text_clickit[i] then
		self.Text_clickit[i]:setString(string.format( g_getStrById(4220),item.data.score))
	else
		local text = g_createRichLabelByCopy(Text_clickit,string.format( g_getStrById(4220),item.data.score))
		table.insert(self.Text_clickit,text)
	end
end

--赛季奖励
function UISupremacy:drawReward(node)
	self.myaward = {}
	self.Panel_reward_show_my = g_seekWidgetByName(node,"Panel_reward_show_my")
	local Image_reward_all_my = g_seekWidgetByName(self.Panel_reward_show_my,"Image_reward_all_my")
	local Text_reward_all_my = g_seekWidgetByName(self.Panel_reward_show_my,"Text_reward_all_my")
	if CrosspvpCache.rank and CrosspvpCache.rank ~= 0 then
		if CrosspvpCache.rank <= 3 then
			Image_reward_all_my:show()
			Image_reward_all_my:loadTexture('number_'..CrosspvpCache.rank..'.png', 1)
			Text_reward_all_my:hide()
		else
			Image_reward_all_my:hide()
			Text_reward_all_my:show()
			Text_reward_all_my:setString(CrosspvpCache.rank)
		end
	else
		Image_reward_all_my:hide()
		Text_reward_all_my:setString(g_getStrById(624))
	end
	local award = g_tabSrc("TAB_CrossPvpRankReward")
	local ListView_reward = g_seekWidgetByName(node,"ListView_reward")
	ListView_reward:stopAllActions()
	ListView_reward:removeAllChildren()
	local args = {
			    parentUI = self, -- 父节点
			    listView = ListView_reward, -- 列表
			    num = 1, --每行多少列
			    datas = award, --所有数据
			    item = self.Panel_get_item, -- 需要多次创建的控件
			    updateFunc = handler(self,self.listAward), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
			    maxNum = #award, --最大数据  应该跟datas 长度 一样
			    itemAction = nil, -- 控件效果 有默认的
			    parentLayer = nil, -- 默认参数 可以不传
			    boder = nil, -- 默认参数 可以不传 会自动计算
			    index = nil, -- 默认参数 可以不传 默认从1 开始
			    haveAction = nil, -- 是否要动画
			    showNum = 6 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
			}
	g_createListViewItemNew(args)
end

function UISupremacy:listAward(item)
	local ListView_reward = g_seekWidgetByName(item,"ListView_reward")
	local Image_rank = g_seekWidgetByName(item,"Image_rank")
	local Text_rank = g_seekWidgetByName(item,"Text_rank")
	local myaward = {}
	
	if item.index <= 3 then
		Image_rank:show()
		Image_rank:loadTexture('number_'..item.index..'.png', 1)
		Text_rank:hide()
	else
		Image_rank:hide()
		Text_rank:show()
		Text_rank:setString(item.data.u_Rank[1] .. "~" ..item.data.u_Rank[2])
	end
	for i,v in ipairs(g_tabSrc("TAB_Drop")) do
		if item.data.Drop == v.DropID then
			local goods = self.Panel_goods:clone()
			local Item = G_ItemAll:icon({configid = v.DropItemID, netData = {count = v.MaxDropNum}})
			Item:setScale(1)
			goods:addChild(Item)
			g_showItemTips(goods, {configid = v.DropItemID, netData = {count = v.MaxDropNum}})
			ListView_reward:addChild(goods)
			if item.data.u_Rank[1] <= CrosspvpCache.rank and item.data.u_Rank[2] >= CrosspvpCache.rank then
				table.insert(myaward,v)
			end
		end
	end
	if item.data.u_Rank[1] <= CrosspvpCache.rank and item.data.u_Rank[2] >= CrosspvpCache.rank  then
		local ListView_reward = g_seekWidgetByName(self.Panel_reward_show_my,"ListView_reward")
		ListView_reward:stopAllActions()
		ListView_reward:removeAllChildren()
		for i,v in ipairs(myaward) do
			local goods = self.Panel_goods:clone()
			local Item = G_ItemAll:icon({configid = v.DropItemID, netData = {count = v.MaxDropNum}})
			goods:addChild(Item)
			g_showItemTips(goods, {configid = v.DropItemID, netData = {count = v.MaxDropNum}})
			ListView_reward:pushBackCustomItem(goods)
		end
	end
end

function UISupremacy:update()
	if self.reshendTime then
		local time = self.reshendTime - g_server_time
		if	time > 0 then
			g_gray(self.nodes.Button_refresh)
			self.Text_refresh:setString(string.format(g_getStrById(4244), time))
		else
			g_disGray(self.nodes.Button_refresh)
			self.Text_refresh:setString(g_getStrById(247))
			self.reshendTime = nil
		end
	end
	if self.isNotPlayer then
		return
	end
	if not self.isNotplay then
		if self.fightDay and self.week ~= self.fightDay[1] and self.week ~= self.fightDay[2] and self.week ~= self.fightDay[3] then
			--玩法距离开启
			if not self.Text_time:isVisible() then
				self.Text_time:show()
				self.Text_recovery_time:show()
			end
			self.Text_recovery_time:setString(g_getStrById(4017))
			if self.week == 0 then
				self.Text_time:setString(g_getLeaveTimeH(g_getAppointTimestamp(59, 59, 23) + 24 * 3600 - g_server_time))
			else
				self.Text_time:setString(g_getLeaveTimeH(g_getAppointTimestamp(59, 59, 23) - g_server_time))
			end
		else
			--玩法距离结束
			-- if self.Text_time:isVisible() then
			-- 	self.Text_time:hide()
			-- 	self.Text_recovery_time:hide()
			-- end
			self.Text_recovery_time:setString(g_getStrById(4216))
			if self.fightDay and self.week == self.fightDay[3] then
				self.Text_time:setString(g_getLeaveTimeH(g_getAppointTimestamp(59, 59, 22) - g_server_time))
			else
				self.Text_time:setString(g_getLeaveTimeH(g_getAppointTimestamp(59, 59, 23) - g_server_time))
			end
		end 
		-- print("------------------>>>>>>>",g_server_time,self.endTime)
		if self.endTime and g_server_time >= self.endTime then
			--星期六23点过后
			self.Text_recovery_time_0:show()
			self.Text_recovery_time_0:setString(g_getStrById(4207))
			self.Text_time:hide()
			self.Text_recovery_time:hide()
			self.Button_apply:hide()
			self.Image_challenge:hide()
			self.Button_refresh:hide()
			if not self.isRefresh then
				self.isRefresh = true
				NetWorkManager.sendMsg(msg_pb.MSGID_CROSSPVP_INFO_REQ)
			end
		else
			self.Text_recovery_time_0:hide()
		end
		
	else
		self.Text_recovery_time_0:show()
		self.Text_recovery_time:hide()
		self.Text_time:hide()
		self.Button_apply:hide()
		self.Text_recovery_time_0:setString(g_getStrById(4207))
	end
	-- if self.endTime then
	-- 	if not self.Text_recovery_time:isVisible() then
	-- 		self.Text_recovery_time:hide()
	-- 	end 
	-- 	self.Text_recovery_time:setString(g_getStrById(4216))
	-- 	self.Text_time:setString(g_getLeaveTimeH(self.endTime - g_server_time))
	-- 	if self.endTime - g_server_time <= 0 then
	-- 		if self.Text_recovery_time:isVisible() then
	-- 			self.Text_recovery_time:hide()
	-- 		end
	-- 		self.Text_time:setString(g_getStrById(4207))
	-- 	end
	-- end
end

--未开赛状态
function UISupremacy:closeShow()
	-- self.Button_apply:hide()
	self.Image_challenge:hide()
	self.Button_refresh:hide()
end

function UISupremacy:openShow()
	-- self.Image_challenge:show()
	-- self.Button_refresh:show()
	self.Button_apply:hide()
	-- if self.week ~= 1 then
	-- 	self.Button_apply:hide()
	-- end
end

function UISupremacy:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_CROSSPVP_INFO_RESP  then
		if #CrosspvpCache.rival_list <= 0 then
			self.nodes.Button_refresh:hide()
		end
		printLog(reader)
		self:changeStatus()
		self:changePage(self.btns[1])
		if reader.returncode == 0 then
			-- self:openShow()
			self.Button_apply:hide()
			if self.endTime and g_server_time >= self.endTime then
				self.Image_challenge:hide()
				self.Button_refresh:hide()
			else
				self.Image_challenge:show()
				self.Button_refresh:show()
			end
			self:addReddot(self.__cname, self.Button_Season, -10, -10, CrosspvpCache.supremacyredpot,1)
			self:showReddot()
			self.isNotplay = false
			self.isNotPlayer = false
		else
			if reader.returncode == 1325 then
				-- g_disGray(self.Button_apply)
				self:openShow()
				self.isNotplay = false
				self.Button_refresh:hide()
				self.Button_apply:show()
				-- if self.week == 0 then
				-- else
				-- 	self.Button_apply:show()
				-- end
				-- self.isNotPlayer = true 
				self.Text_recovery_time_0:hide()
				self.Text_recovery_time:hide()
				self.Text_time:hide()
				self.Image_challenge:hide()
			else

				self.Button_apply:hide()
				-- if self.week == 1 then
					-- self.isNotplay = false
				-- else
					self.isNotplay = true
				-- end
				self:closeShow()
				if reader.returncode == 1326 then
					self.isNotdefLine = true
				else
					self.isNotdefLine = false
				end
				self.isNotPlayer = false
				if reader.returncode == 1329 then
					self.isNotPlayer = true 
					self.Text_recovery_time_0:show()
					self.Text_recovery_time:hide()
					self.Text_time:hide()
					self.Text_recovery_time_0:setString(g_getStrById(4232))
				end
			end
		end
		NetWorkManager.sendMsg(msg_pb.MSGID_CROSSPVP_RECORD_REQ)
	elseif msgId == msg_pb.MSGID_CROSSPVP_REFRESH_RESP and reader.returncode == 0 then
		
		-- self:drawHero(self.nodes.Panel_challenge,CrosspvpCache.rival_list)
		self:sortRivallist(self.nodes.Panel_challenge)
	elseif msgId == msg_pb.MSGID_CROSSPVP_VICTORY_AWARD_RESP and reader.returncode == 0 then
		g_award(reader)
		if self.boxeffect then
			for i,v in ipairs(self.boxeffect) do
				v:removeAllChildren()
			end
		end
		self:updateBoxBar()
	elseif msgId == msg_pb.MSGID_CROSSPVP_SIGN_IN_RESP and reader.returncode == 0 then
		NetWorkManager.sendMsg(msg_pb.MSGID_CROSSPVP_INFO_REQ)
		g_gray(self.nodes.Button_apply)
		g_showTipsById(2330)
	elseif msgId == msg_pb.MSGID_CROSSPVP_LIST_RESP then
		if self.selectPage == 2 then
			self:drawReason(self.panels[2])
		elseif self.selectPage == 3 then
			self:drawRank(self.panels[3])
		end
	elseif msgId == msg_pb.MSGID_CROSSPVP_PRAISE_RESP then
		print("<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<奖励")
		for i,v in ipairs(reader.award) do
            local award = {}
            award.configid = v.configid
            award.count = v.count
            -- table.insert( data,award )
            local str = string.format( g_getStrById(1564),v.configid,v.count )
            g_showListTips(str,2)
        end
		self:drawReason(self.panels[2])
	elseif msgId == msg_pb.MSGID_CROSSPVP_RECORD_RESP and reader.returncode == 0 then
		-- g_openDlgWithName("UISupremacyVideo",nil)
		self:addReddot(self.__cname, self.Button_report, -10, -10, CrosspvpCache.redpotchanllgeVideo,1)

	elseif msgId == msg_pb.MSGID_LINEUP_LIST_RESP and reader.returncode == 0 then
		if g_manager:find("UISupremacyFightNow") then
			return
		end
		if self.chanllge then
			g_openDlgWithName("UISupremacyFightNow",nil,{heroData = self.chanllge})
			self.chanllge = false
		else
			g_openDlgWithName("UILine",DlgManager._ui,{
		        _type = GameConst.FIGHT_TYPE_5004,
		        line_type = 32,
		        uifrom = 'UISupremacy',
		        page = 1,
		        uifromZOrder = DlgManager._ui,
		    })
		end
	elseif msgId == msg_pb.MSGID_CROSSPVP_CHALLENGE_RESP and reader.returncode == 0 then
		self.isreOpen = true
	elseif msgId == msg_pb.MSGID_SHOP_SIMPLE_BUY_RESP and reader.returncode == 0 then
		self.Text_item:setString(ItemCache.getItemCount(CrosspvpCache.cost[1][1]))
	end

end

return UISupremacy