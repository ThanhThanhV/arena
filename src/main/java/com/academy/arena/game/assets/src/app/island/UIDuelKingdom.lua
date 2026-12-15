local UIDuelKingdom = class("UIDuelKingdom",UIBase) 

function UIDuelKingdom:onInit()
	self.csbPath = "res/ccs/UIDuelKingdom.csb"
    self:createNode()
    g_seekWidgetByName(self._root, 'Button_back', handler(self, self.close))
    self.Button_ques = g_seekWidgetByName(self._root,"Button_ques",handler(self,self.openRule)):hide()
    self.Button_left = g_seekWidgetByName(self._root,"Button_left",handler(self,self.changeLevel)):hide()
    self.Button_right = g_seekWidgetByName(self._root,"Button_right",handler(self,self.changeLevel)):hide()
    self.Button_help = g_seekWidgetByName(self._root,"Button_help",handler(self,self.openHelp)):hide()
	self.Button_fight = g_seekWidgetByName(self._root,"Button_fight",handler(self,self.fight)):hide()
    self.Button_rank = g_seekWidgetByName(self._root,"Button_rank",handler(self,self.openRank)):hide()
    self.Button_preview = g_seekWidgetByName(self._root,"Button_preview",handler(self,self.openpreview)):hide()
    self.Button_reward = g_seekWidgetByName(self._root,"Button_reward",handler(self,self.openreward)):hide()
    self.Button_fund = g_seekWidgetByName(self._root,"Button_fund",handler(self,self.openfund)):hide()
    self.Button_look = g_seekWidgetByName(self._root,"Button_look",handler(self,self.look)):hide()
    self.Text_fight = g_seekWidgetByName(self.Button_fight,"Text_fight")
    self.Text_rank_num = g_seekWidgetByName(self._root,"Text_rank_num")
    self.Text_now_num = g_seekWidgetByName(self._root,"Text_now_num")
    self.Text_history_num = g_seekWidgetByName(self._root,"Text_history_num")
    self.Text_level = g_seekWidgetByName(self._root,"Text_level")
    self.Panel_map = g_seekWidgetByName(self._root,"Panel_map")
    self.Panel_item = g_seekWidgetByName(self._root,"Panel_item")
    self.Panel_left_btn = g_seekWidgetByName(self._root,"Panel_left_btn")
    self.Text_rank = g_seekWidgetByName(self._root,"Text_rank")
    self.Panel_down = g_seekWidgetByName(self._root,"Panel_down")
    self.Text_tips_1 = g_seekWidgetByName(self.Panel_down,"Text_tips_1")
    self.Image_down_bg = g_seekWidgetByName(self.Panel_down,"Image_down_bg")
    self.Image_levels = {}
    self.Button_map = {}
    self.Image_wins = {}
    self.Panel_duels = {}
    self:showReddot()
    PushManager.push()
    for i = 1,5 do
    	local map = g_seekWidgetByName(self.Panel_map,"Button_map_"..i)
    	map.index = i
    	map.Panel_win_effect = g_seekWidgetByName(map,"Panel_win_effect")
    	local Panel_click = g_seekWidgetByName(map,"Panel_click",handler(self,self.onBtnMap),nil,1)
    	Panel_click.index = i
    	Panel_click.isaitouch = false
    	local Panel_click_0 = g_seekWidgetByName(map,"Panel_click_0",handler(self,self.onBtnMap),nil,1)
    	if Panel_click_0 then
    		Panel_click_0.index = i
    		Panel_click_0.isaitouch = false
    	end
    	local Image_level = g_seekWidgetByName(self.Panel_map,"Image_level_"..i,handler(self,self.onBtnMap),nil,1)
    	Image_level.index = i
    	Image_level.isaitouch = false
    	local Image_win = g_seekWidgetByName(self.Panel_map,"Image_win_"..i):hide()
    	table.insert(self.Image_wins,Image_win)
    	table.insert(self.Image_levels,Image_level)
    	table.insert(self.Button_map,map)
    end
    self.Text_now = g_seekWidgetByName(self.nodes.Panel_left_btn,"Text_now")
    g_createRichLabelByCopy(self.Text_now,g_getStrById(3506),OUTLINE_FLAG)
    self.Text_history = g_seekWidgetByName(self.nodes.Panel_left_btn,"Text_history")
    g_createRichLabelByCopy(self.Text_history,g_getStrById(3507),OUTLINE_FLAG)

    self.selectimag = {
    	"ui_duelkingdom_3.png",
    	"ui_duelkingdom_6.png",
    	"ui_duelkingdom_9.png",
    	"ui_duelkingdom_12.png",
    	"ui_duelkingdom_15.png"
    }
    self.nomalimag = {
    	"ui_duelkingdom_2.png",
    	"ui_duelkingdom_5.png",
    	"ui_duelkingdom_8.png",
    	"ui_duelkingdom_11.png",
    	"ui_duelkingdom_14.png"
    }
    self:addReddot(self.__cname, self.Button_fund, -16, -24, ActivityCache.reddotKingDomFund, 1)
    self:addReddot(self.__cname, self.nodes.Button_reward, -16, -16, DuelkingCache.shopReddot, 3)
    self:showReddot()
    self.canAutolevel =tonumber(g_tab("TAB_GlobleValue",10414,"Value"))
    self.lastLevel = tonumber(g_tab("TAB_GlobleValue",10415,"Value"))
    if  not next(ActivityCache.gethandbookData()) then
        local reader = activity_pb.MSG_ACTIVITY_GETDATA_REQ()
        for i,v in ipairs(ActivityCache.actlist) do
            if v.activityid == 1059 then
                reader.gmid:append(v.gmid)
            end
        end
        NetWorkManager.sendMsg(ActivityCache.MsgidFromActid[1001], reader)
    end
    NetWorkManager.sendMsg(msg_pb.MSGID_DUELKING_LIST_REQ)
end

function UIDuelKingdom:openDuelKingdomTips()
	if g_manager:find("UIDuelKingdomTips") or self.isshowTips then
		return
	else
		if self.lastLevel and self.canAutolevel and CrosspvpCache.autolevel and #DuelkingCache.duelking < (CrosspvpCache.autolevel - self.canAutolevel) and CrosspvpCache.autolevel >= self.lastLevel then
			self.isshowTips = true
			g_openDlgWithName("UIDuelKingdomTips")
		end
	end
end

function UIDuelKingdom:drawUI()
	self.data = DuelkingCache.duelking[self.curLevel]
	self.Duelgrade = table.clone(g_tab("TAB_DuelgradeFloor",self.curLevel))
	self.grade = self.Duelgrade.u_Grade[self.data.grade + 1]
	self.alllevel = {}
	for i,v in ipairs(g_tab("TAB_DuelGrade",self.grade,"u_Level")) do
		local u_Level = g_tab("TAB_DuelLevel",v)
		table.insert(self.alllevel,u_Level)
	end
	DuelkingCache.alllevel = self.alllevel
	-- if DuelkingCache.duelking[self.curLevel].rollskill and #DuelkingCache.duelking[self.curLevel].rollskill > 0 and not g_manager:find("UIDuelKingWin") and not g_manager:find("UILine") then
	-- 	g_openDlgWithName("UIDuelKingdomChoose",nil,{isSelect = false,curLevel = self.curLevel})
	-- end
end

function UIDuelKingdom:initUI()
	self.Button_ques:show()
	self.Button_left:show()
	self.Button_right:show()
	self.Button_help:show()
	self.Button_fight:show()
	self.Button_rank:show()
	self.Button_preview:show()
	self.Button_reward:show()
	self.Button_fund:show()
	self.Button_look:show()
end


function UIDuelKingdom:onBtnMap(sender)
	if not sender.isaitouch and DuelkingCache.duelking[self.curLevel].rollskill and #DuelkingCache.duelking[self.curLevel].rollskill > 0 and not g_manager:find("UIDuelKingWin") and not g_manager:find("UILine") then
		DuelkingCache.curLevel = self.curLevel
		g_openDlgWithName("UIDuelKingdomChoose",nil,{isSelect = false,curLevel = self.curLevel,iscall = true})
		return
	end
	if g_isFinishByIndex(self.data.levelid,sender.index) then
		g_showTipsById(3609)
		return
	end
	if self.selectPage and self.selectPage ~= sender.index then
		-- self.Button_map[self.selectPage]:show()
		-- self.Button_map[self.selectPage]:setEnabled(true)
		self.Button_map[self.selectPage]:loadTextureNormal(self.nomalimag[self.selectPage],1)
		-- self.Button_map[self.selectPage]:getVirtualRenderer():setState(0)
		if sender.isaitouch then
		else
			self.Button_map[self.selectPage].Panel_win_effect:removeAllChildren()
		end
	end
	-- loadTexturePressed(name, type)
	self.selectPage = sender.index
	-- self.Button_map[sender.index]:hide()
	-- self.Button_map[sender.index]:setEnabled(false)
	self.Button_map[self.selectPage]:loadTextureNormal(self.selectimag[self.selectPage],1)
	-- self.Button_map[self.selectPage]:getVirtualRenderer():setState(1)
	self.Text_tips_1:setFontSize(25)
	if self.data.rollskill and #self.data.rollskill > 0 then
		if not GameUserDefault.getString('kingdomwin_card'..g_player.id.."_"..self.curLevel) or GameUserDefault.getString('kingdomwin_card'..g_player.id.."_"..self.curLevel) == "" then
			local index = 2
			for i,v in ipairs(self.data.rollskill) do
				local quality = g_tab("TAB_Item",v,"Quality")
				if quality >= index then
					index = quality
				end
			end
			dump(index)
			-- local result = GameUserDefault.getString('kingdomwin_card',DuelkingCache.curLevel..'_'..reader.result).split("_")
			self.Button_map[sender.index].Panel_win_effect:removeAllChildren()
			local Effect = GameEffect.createEffect(self,4,196,nil,nil,false,true)
		    Effect:addTo(self.Button_map[sender.index].Panel_win_effect)
		    Effect:setPosition(self.Button_map[sender.index].Panel_win_effect:getContentSize().width/2,self.Button_map[sender.index].Panel_win_effect:getContentSize().height/2)
		    Effect:setScale(0.5)
		    Effect:setAnimation(0,"animation_"..index,true)
		end
	    self.Button_fight:hide()
	    self.Button_look:hide()
	    self.Button_help:hide()
	    self.Text_tips_1:hide()
	    self.Image_down_bg:hide()
	else
		self.ishascard = false
		self.Button_fight:show()
	    self.Button_look:show()
	    self.Button_help:show()
	    self.Text_tips_1:show()
	    self.Image_down_bg:show()
	end
end

function UIDuelKingdom:drawcrad()
	for i=1,4 do
		local Panel_duel = g_seekWidgetByName(self.nodes.Panel_my_duel, 'Panel_duel_'..i)
		local Image_black = g_seekWidgetByName(Panel_duel, 'Image_black')
		local Text_last_num = g_seekWidgetByName(Panel_duel, 'Text_last_num')
		local Image_duel_skill = g_seekWidgetByName(Panel_duel, 'Image_duel_skill')
		local Image_duel_bg = g_seekWidgetByName(Panel_duel, 'Image_duel_bg')
		local Image_class = g_seekWidgetByName(Panel_duel, 'Image_class'):hide()
		local Text_class_num = g_seekWidgetByName(Panel_duel, 'Text_class_num')
		Text_last_num:setString('')
		Panel_duel:setTouchEnabled(false)
		if #DuelkingCache.duelking[self.curLevel].hole > 0 and #DuelkingCache.duelking[self.curLevel].hole >= i  then
			local cardid = g_tab("TAB_Item",DuelkingCache.duelking[self.curLevel].hole[i],"CardId")
			Panel_duel.configid = cardid
			for j,v in ipairs(g_tab('TAB_DuelCard',cardid, 'u_Skill')) do
				if v[1] == 1 then
					g_loadTextureByCode(Image_duel_skill, 'res/icon/Skill/skill_'..g_tab("TAB_Skill", v[2], 'Icon')..'.png', self)
					Text_class_num:setString(g_tab("TAB_Skill", v[2], 'Level'))
					Image_class:show()
					Image_duel_bg:loadTexture("quality_bg_" .. g_tab("TAB_Skill", v[2], 'Quality') .. ".png",1)					
				end
			end
			Image_duel_skill:show()
			Image_black:hide()
			UIBase:addTouchEventListenerWithType(Panel_duel, function(sender)
			if sender.configid then
				g_openDlgWithName('UIDuelCard', nil, {data = sender})
			end
		end)
		else
			Image_duel_bg:loadTexture("quality_bg_0.png",1)
			Image_duel_skill:hide()
			Image_black:show()
		end
		
		table.insert(self.Panel_duels,Panel_duel)
	end
end

function UIDuelKingdom:updateMap()
	self:getRankinfo()
	self:drawcrad()
	self.Text_now_num:setString(DuelkingCache.getlevelscore(self.curLevel))
	-- if not self.richtext then
	-- 	self.richtext,calWidth = g_createRichLabelByCopy(self.Text_tips_1):hide()
	-- end
	-- g_createRichLabelByCopy(self.Text_now_num,DuelkingCache.getlevelscore(self.curLevel)..'')
	self.Text_level:setString(g_getStrById(3515)..self.curLevel)
	self.Text_history_num:setString(self.data.maxscore)
	if self.data.complete ~= 1 then
		self.nodes.Panel_left_btn:hide()
		self.nodes.Panel_left_btn_1:show()
	else
		self.nodes.Panel_left_btn:show()
		self.nodes.Panel_left_btn_1:hide()
	end
	self.isFrist = false
	self.nodes.ListView_first_reward:stopAllActions()
	self.nodes.ListView_first_reward:removeAllChildren()
	local data = {}
	for i,v in ipairs(g_tabSrc("TAB_Drop")) do
		if v.DropID == self.Duelgrade.FirstDrop then
			table.insert(data,v)
		end
	end
   local args = {
		parentUI = self, -- 父节点
		listView = self.nodes.ListView_first_reward, -- 列表
		num = 3, --每行多少列
		datas = data, --所有数据
		item = self.Panel_item, -- 需要多次创建的控件
		updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
		itemAction = nil, -- 控件效果 有默认的
		parentLayer = nil, -- 默认参数 可以不传
		boder = nil, -- 默认参数 可以不传 会自动计算
		index = nil, -- 默认参数 可以不传 默认从1 开始
		haveAction = nil, -- 是否要动画
		showNum = 5 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args)
	self.ispass = 0
	for i,v in ipairs(self.alllevel) do
		local Image_camp = g_seekWidgetByName(self.Image_levels[i],"Image_camp")
		local Text_level_name = g_seekWidgetByName(self.Image_levels[i],"Text_level_name")
		self.Image_wins[i]:hide()
		Text_level_name:setString(v.s_Name)
		self.Button_map[i].Panel_win_effect:removeAllChildren()
		Image_camp:loadTexture('common_'..32 + v.HeroRace..'.png',1)
		if g_isFinishByIndex(self.data.levelid,i) then
			self.Image_wins[i]:show()
			-- self.Button_map[i]:show()
			local Effect = GameEffect.createEffect(self,4,121,nil,nil,false,true)
		    Effect:addTo(self.Button_map[i].Panel_win_effect)
		    Effect:setPosition(self.Button_map[i].Panel_win_effect:getContentSize().width/2,self.Button_map[i].Panel_win_effect:getContentSize().height/2)
		    Effect:setAnimation(0,"animation",true)
		    local result = nil
		    if GameUserDefault.getString('kingdomwin_card'..g_player.id.."_"..self.curLevel) ~= "" and GameUserDefault.getString('kingdomwin_card'..g_player.id.."_"..self.curLevel) then
		    	result = string.split(GameUserDefault.getString('kingdomwin_card'..g_player.id.."_"..self.curLevel),"_")
		    end
			if result and tonumber(result[1]) == self.curLevel and tonumber(result[2]) == i and tonumber(result[3]) == 1 then
				local index = 2
				for i,v in ipairs(self.data.rollskill) do
					local quality = g_tab("TAB_Item",v,"Quality")
					if quality >= index then
						index = quality
					end
				end
				local Effect = GameEffect.createEffect(self,4,196,nil,nil,false,true)
			    Effect:addTo(self.Button_map[i].Panel_win_effect)
			    Effect:setScale(0.5)
			    Effect:setPosition(self.Button_map[i].Panel_win_effect:getContentSize().width/2,self.Button_map[i].Panel_win_effect:getContentSize().height/2)
			    Effect:setAnimation(0,"animation_"..index,true)
			    self.ishascard = true
			end
			self.Image_levels[i]:hide()
			-- self.Button_map[i]:setEnabled(true)
			self.Button_map[i]:loadTextureNormal(self.nomalimag[i],1)
			-- self.Button_map[i]:getVirtualRenderer():setState(0)
			self.ispass = self.ispass + 1
		else
			if not self.isFrist then
				self.isFrist = true
				self:onBtnMap({index = i,isaitouch = true})
			end
			self.Image_levels[i]:show()
		end
	end
	if self.losePage then
		self:onBtnMap({index = self.losePage,isaitouch = true})
	end
	if self.curLevel >= #g_tabSrc("TAB_DuelgradeFloor") and self.data.levelid == 31 then
		self.Text_fight:setString(g_getStrById(2212))
		GameUserDefault.setString('dueIkingAddR'..g_serverid.."_"..g_player.id,"1")
		g_gray(self.Button_fight)
	else
		if self.ispass == 5 then
		GameUserDefault.setString('dueIkingAddR'..g_serverid.."_"..g_player.id,"1")
			self.Text_fight:setString(g_getStrById(189))
		else
			self.Text_fight:setString(g_getStrById(3513))
		end
		g_disGray(self.Button_fight)
	end
	if self.curLevel == 1 then
		self.Button_left:hide()
	end
	if self.curLevel == #DuelkingCache.duelking then
		self.Button_right:hide()
	end
end

function UIDuelKingdom:updateItem(item)
	local goods = item
	local Item = G_ItemAll:icon({configid = item.data.DropItemID, netData = {count = item.data.MaxDropNum}})
	Item:setScale(1)
	goods:addChild(Item)
	g_showItemTips(goods, {configid = item.data.DropItemID, netData = {count = item.data.MaxDropNum}})
end


function UIDuelKingdom:openRank()
	self.isrank = 1
	NetWorkManager.sendMsg(msg_pb.MSGID_WORLDRANK_DUELKING_LIST_REQ)

end

function UIDuelKingdom:openpreview()
	self.isrank = 2
	NetWorkManager.sendMsg(msg_pb.MSGID_WORLDRANK_DUELKING_LIST_REQ)
end

function UIDuelKingdom:openreward()
	-- g_openDlgWithName("UIDuelKingdomShop",nil)
	-- self:showReddot()
	PushManager.push()
	g_openDlgWithName("UIIslandShop",nil,{shopId = 38})
end

function UIDuelKingdom:openfund()
	g_openDlgWithName("UIWelfareTitle",DlgManager._ui,{guide = true, activityid = 1060,picture = 25, nolimit= {activityid = 1060,picture = 25}},9999)
end

function UIDuelKingdom:look()
	g_openDlgWithName("UISureAgain"):setData(g_getStrById(3602),function ()
		local reader = duelking_pb.MSG_DUELKING_RESETFLOOR_REQ()
		reader.floorid = self.curLevel
		NetWorkManager.sendMsg(msg_pb.MSGID_DUELKING_RESETFLOOR_REQ,reader)
	end)
end

function UIDuelKingdom:changeLevel(sender)
	if sender == self.Button_left then
		if self.curLevel == 2 then
			self.Button_left:hide()
			self.Button_right:show()
		else
			self.Button_left:show()
			self.Button_right:show()
		end
		self.curLevel = self.curLevel - 1
		if self.curLevel <= 0 then
			self.curLevel = 1
		end
	else
		if self.curLevel == #DuelkingCache.duelking + 1 then
			self.Button_right:hide()
			self.Button_left:show()
		else
			self.Button_right:show()
			self.Button_left:show()
		end
		self.curLevel = self.curLevel + 1
		if self.curLevel >= #DuelkingCache.duelking then
			self.curLevel = #DuelkingCache.duelking
		end
	end
	self.data = DuelkingCache.duelking[self.curLevel]
	self:drawUI()
	self:updateMap()
end

function UIDuelKingdom:lizhi( pos ,func)
	if string.find(FAXINGNAME,"moya") or string.find(FAXINGNAME,"obt") or true then
		func()
		return
	end
	local lisi = g_createLizi("res/slizhi/lianmeng_lizhi_1.plist")
	lisi:addTo(self._root)
	lisi:setGlobalZOrder(1000)
	local x = self.nodes.Panel_top:getPositionX()
	local y = self.nodes.Panel_top:getPositionY()
	local nowPos = pos
	lisi:setPosition(nowPos)
	
	local move = cc.MoveTo:create(0.4, cc.p(x,y))
	local seq = cc.Sequence:create(move,cc.CallFunc:create(function ( ... )
		lisi:removeFromParent()
		func()
	end))
	lisi:runAction(seq)
end

function UIDuelKingdom:getRankinfo()
	dump("获取层数",self.curLevel)
	local reader = worldrank_pb.MSG_WORLDRANK_DUELKING_LIST_REQ()
    reader.floorid = self.curLevel
    NetWorkManager.sendMsg(msg_pb.MSGID_WORLDRANK_DUELKING_LIST_REQ,reader)
end

function UIDuelKingdom:fight()
	if DuelkingCache.duelking[self.curLevel].rollskill and #DuelkingCache.duelking[self.curLevel].rollskill > 0 and not g_manager:find("UIDuelKingWin") and not g_manager:find("UILine") then
		DuelkingCache.curLevel = self.curLevel
		g_openDlgWithName("UIDuelKingdomChoose",nil,{isSelect = false,curLevel = self.curLevel,iscall = true})
		return
	end
	if self.ispass == 5 then
		self:changeLevel({self.Button_right})
		return
	end
	g_openDlgWithName("UIDuelKingdomFight",nil,{curLevel = self.curLevel,curIndex = self.selectPage,alllevel = self.alllevel,grade = self.grade})
end

function UIDuelKingdom:openPrafight()
	-- self:changeLevel({self.Button_right})
end

function UIDuelKingdom:openHelp(sender)
	g_openDlgWithName("UIDuelKingdomHelp",nil,{curLevel = self.curLevel,curIndex = self.selectPage})

end

function UIDuelKingdom:openRule()
	g_openDlgWithName("UIRule",nil,{93})
	dump(self:GetFutureTime(1,5))
end

function UIDuelKingdom:update()
	local week = tonumber(os.date("%w",g_now_time()))
	local hour = tonumber(os.date("%H",g_now_time()))
	-- local second = tonumber(os.date("%S",os.time()))
	local endTime = nil
	if week == 0 and hour >= 23  and not self.nowtime  then
		self.nowtime = true
	elseif week == 1 and hour < 5 and not self.nowtime then
		self.nowtime = true
	elseif week >= 1 and hour >= 5 then
		self.nowtime = false
	elseif week == 0 and hour < 23 then
		self.nowtime = false
	end
	if self.nowtime then
		if g_manager:find("UIDuelKingdomTips") then
			g_closeDlgWithName("UIDuelKingdomTips")
		end
		if week == 1 then
			endTime = self:GetFutureTime(0,5)
		else
			endTime = self:GetFutureTime(1,5)
		end
		local str = g_getLeaveTimeH(endTime - g_server_time)
		-- self.Text_tips_1:hide()
	    -- if self.richtext then
	    -- 	self.richtext:show()
	    	self.Text_tips_1:setFontSize(30)
	    	self.Text_tips_1:setString(string.format(g_getStrById(3615),str))
	    -- else
	    	-- self.Text_tips_1:setFontSize(30)
		    -- self.richtext,calWidth =  g_createRichLabelByCopy(self.Text_tips_1,string.format(g_getStrById(3615),str))
		    -- self.richtext:show()
		-- end
		self.Button_fight:hide()
	    self.Button_look:hide()
	    self.Button_help:hide()
	end
	if not self.nowtime and not self.ishascard then
		self.timestop = true
		self:openDuelKingdomTips()
		self.Button_fight:show()
	    self.Button_look:show()
	    self.Button_help:show()
	    self.Text_tips_1:show()
	    self.Text_tips_1:setFontSize(25)
	    if self.Text_tips_1 then
		    self.Text_tips_1:hide()
		    self.Image_down_bg:hide()
		end
	end
end

function UIDuelKingdom:GetFutureTime(futureDays, _hour)
    local curTimestamp = g_server_time
    local dayTimestamp = 24 * 60 * 60
    local newTime = curTimestamp + dayTimestamp * futureDays
    local newDate = os.date("*t", newTime)
    --这里返回的是你指定的时间点的时间戳
    return os.time({ year = newDate.year, month = newDate.month, day = newDate.day, hour = _hour, minute = newDate.minute, second = newDate.second })
end

function UIDuelKingdom:onMessage(msgid,reader)
	if msgid == msg_pb.MSGID_DUELKING_LIST_RESP and reader.returncode == 0 then
		-- DuelkingCache.initduelking(reader)
		self:initUI()
		if not self.curLevel or self.iscrash then
 			self.curLevel = #DuelkingCache.duelking
 			self.iscrash = false
		end
		if self.curLevel and DuelkingCache.duelking[self.curLevel] and DuelkingCache.duelking[self.curLevel].levelid == 31 then
			self:changeLevel({self.Button_right})
		else
			self:drawUI()
		    self:updateMap()
		end
	elseif msgid == msg_pb.MSGID_WORLDRANK_DUELKING_LIST_RESP and reader.returncode == 0 then
		if reader.floorid == 0 then
			if self.isrank == 1 then
				g_openDlgWithName("UIDuelKingdomRank",nil,{curLevel = self.curLevel})
				self.isrank = 0
			elseif self.isrank == 2 then
				g_openDlgWithName("UIDuelKingdomReward",nil)
				self.isrank = 0
			end
		else
			self.nodes.Text_rank_num:setString(DuelkingCache.getpalyerRank(false) or g_getStrById(624))
		end
	elseif msgid == msg_pb.MSGID_DUELKING_RESETFLOOR_RESP and reader.returncode == 0 then
		g_showTipsById(3567)
		NetWorkManager.sendMsg(msg_pb.MSGID_DUELKING_LIST_REQ)
	elseif msgid == msg_pb.MSGID_CHESSBOARD_WEEK_RESET_RESP and reader.returncode == 0 then
		self.iscrash = true
		-- if g_manager:find("UIDuelKingdomChoose") then
		-- 	g_manager:find("UIDuelKingdomChoose"):close()
			g_closeDlgWithName("UIDuelKingdomChoose")
		-- end
		NetWorkManager.sendMsg(msg_pb.MSGID_DUELKING_LIST_REQ)
	elseif msgid == msg_pb.MSGID_DUELKING_AUTO_RESP and reader.returncode == 0 then
		printLog(reader)
		g_award(reader)
		self.curLevel = nil
	end
end

return UIDuelKingdom