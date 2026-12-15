--据点挑战详情
local UIGuildWarChallenge = class('UIGuildWarChallenge', UIBase)

function UIGuildWarChallenge:onInit()
	self.csbPath = 'res/ccs/UIGuildWarChallenge.csb'
	self:createNode()
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_73.png",self)
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_lookfor, handler(self, self.touchHandler))
	self.nodes.Text_def:setString(string.format(g_getStrById(1167), self._args.data.defsussnum))
	self.nodes.BitmapFontLabel_fight_num:setString(self._args.data.power)
	if self._args.canChallenge then --没有据点的，无挑战次数
		self.nodes.Text_challenge:setString(string.format(g_getStrById(1198), g_tab('TAB_GlobleValue', 10064, 'Value') - self._args.fightcount, g_tab('TAB_GlobleValue', 10064, 'Value')))
	else
		self.nodes.Text_challenge:setString(string.format(g_getStrById(1198), 0, 0))
	end
	for i=1,3 do
		self.nodes['Image_star_'..i]:hide()
		if i <= self._args.data.star then
			self.nodes['Image_star_'..i]:show()
		end
	end
	--废墟(3星)还是据点
	if self._args.data.star >= 3 then
		self.nodes.Panel_select:hide()
		self.nodes.Panel_challenge:show()
		self.nodes.Text_lv:setString(string.format(g_getStrById(1108), self._args.bufflevel, g_tab('TAB_GlobleValue', 10070, 'Value')))
		self.nodes.LoadingBar_lv:setPercent(2/self._args.bufflevel)
		self:addTouchEventListenerWithType(self.nodes.Button_go, handler(self, self.touchHandler))
		if self._args.switchstr == g_getStrById(1197) then
			g_gray(self.nodes.Button_go)
		end
		self.nodes.Text_challenge_hold:setString(string.format(g_getStrById(1221), self._args.data.ruinsnum, g_tab('TAB_GlobleValue', 10068, 'Value')))
		local ExtraAtt = g_tab('TAB_ExtraAttributes', 3, 'u_AddAtt')
		g_createListViewItem(self, self.nodes.ListView_att, 2, ExtraAtt, self.nodes.Panel_lv, handler(self, self.drawItem), #ExtraAtt)
	else
		self.nodes.Panel_select:show()
		self.nodes.Panel_challenge:hide()
		local TabR = g_tab('TAB_GuildWarAtk', self._args.index, 'u_WinRecord')
		for i=1,3 do
			local Panel_difficulty = self.nodes['Panel_difficulty_'..i]
			local Text_difficulty = g_seekWidgetByName(Panel_difficulty, 'Text_difficulty')
			Text_difficulty:setString(string.format(g_getStrById(1169), g_tab('TAB_GlobleValue', (10064 + i), 'Value'), '%'))
			local Text_record = g_seekWidgetByName(Panel_difficulty, 'Text_record')
			Text_record:setString(string.format(g_getStrById(1170), TabR[i]))
			self:addTouchEventListenerWithType(self.nodes['Button_fight'..i], handler(self, self.touchHandler))
			if self._args.switchstr == g_getStrById(1197) then
				g_gray(self.nodes['Button_fight'..i])
			else
				if i + self._args.data.star <= 3 then
					g_disGray(self.nodes['Button_fight'..i])
				else
					g_gray(self.nodes['Button_fight'..i])
				end
			end
		end
	end
	--对方阵容
	self.nodes.ListView_hero:removeAllChildren()
	for i,v in ipairs(self._args.data.heros) do
		local Panel_hero = self.nodes.Panel_hero:clone()
		Panel_hero:addChild(G_ItemAll:icon({configid = v.configid, netData = v}))
		self.nodes.ListView_hero:addChild(Panel_hero)
	end
	if self._args.data.reliefer and self._args.data.reliefer.configid > 0 then
		local Panel_hero = self.nodes.Panel_hero:clone()
		Panel_hero:addChild(G_ItemAll:icon({configid = self._args.data.reliefer.configid, netData = self._args.data.reliefer, reliefer = true}))
		self.nodes.ListView_hero:addChild(Panel_hero)
	end
	--胜利奖励
	if self._args.data.star == 0 then
		self.winrewardid = g_tab('TAB_GuildWarAtk', self._args.index, 'AbWinDorpid')
	else
		self.winrewardid = g_tab('TAB_GuildWarAtk', self._args.index, 'u_WinDorpid')[self._args.data.star]
	end
	self.nodes.ListView_item:removeAllChildren()
	self.award = g_getRewardByDropId(self.winrewardid)
	self:drawReward()
end

function UIGuildWarChallenge:updateItem(item)
    local Panel_item = g_seekWidgetByName(item,"Panel_item")
    local nitem = G_ItemAll:icon({configid = item.data.configid,netData = {count = item.data.itemNum},nogetway = true})
    g_showItemTips(item,{configid = item.data.configid,netData = {count = item.data.count},nogetway = true})
    Panel_item:addChild(nitem)
end

function UIGuildWarChallenge:drawReward()
    local rewardData = self.award
    local layout = nil
    local num = 5
    local boder = 0 
    
    local rewardDataNum = #rewardData
    local needCenter = false
    if rewardDataNum < num then
        needCenter = true
    end
    local margin = self.nodes.ListView_item:getItemsMargin()
    local allMargin = (rewardDataNum - 1)*margin
    boder = (self.nodes.ListView_item:getContentSize().width - allMargin - self.nodes.Panel_item:getContentSize().width*rewardDataNum)/2
    
        
    if needCenter then
        for i,v in ipairs(rewardData) do
            local cell = self.nodes.Panel_item:clone()
            local itemData = {}
            itemData.count = v.itemNum
            local nitem = G_ItemAll:icon({configid = v.configid,netData = itemData,nogetway = true})
            g_showItemTips(cell,{configid = v.configid,nogetway = true})
            local Panel_root = g_seekWidgetByName(nitem,"Panel_root")
            if not layout then
                layout = ccui.Layout:create()
                layout:setContentSize(self.nodes.ListView_item:getContentSize().width,self.nodes.Panel_item:getContentSize().height)
                self.nodes.ListView_item:addChild(layout)
            end
            cell:addChild(nitem)
            local x = (i-1)*(Panel_root:getContentSize().width + margin +20) + boder
            cell:setPosition(cc.p(x,0))
            layout:addChild(cell)
        end 
    else
        g_createListViewItem(self,self.nodes.ListView_item,5,self.award,self.nodes.Panel_item,handler(self,self.updateItem),#self.award)
    end
end

function UIGuildWarChallenge:drawItem(sender)
   	local Attri = g_tab('TAB_Attribute', sender.data[1])
	local Text_att_name = g_seekWidgetByName(sender, 'Text_att_name')
	Text_att_name:setString(Attri.s_Describe)
	local Text_att_now = g_seekWidgetByName(sender, 'Text_att_now')
	Text_att_now:setString(self._args.bufflevel * sender.data[2])
	if Attri.Percent == 2 then
		Text_att_now:setString(self._args.bufflevel * sender.data[2] / 100 .. '%')
	end
	local Text_att_next = g_seekWidgetByName(sender, 'Text_att_next')
	if self._args.bufflevel == g_tab('TAB_GlobleValue', 10070, 'Value') then
		Text_att_next:setString(g_getStrById(1230))
	else
		Text_att_next:setString((self._args.bufflevel + 1) * sender.data[2])
		if Attri.Percent == 2 then
			Text_att_next:setString((self._args.bufflevel + 1) * sender.data[2] / 100 .. '%')
		end
	end
end

function UIGuildWarChallenge:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_FACTIONWAR_CHANGELL_RESP and reader.returncode == 0 then
		local battleData = UILine:getBattleData(reader)
        FightCache.calFightTimes(battleData, GameConst.FIGHT_TYPE_4002, battleData.def.name, g_player.name, battleData.def.name, reader.award, {})
        FightCache.setBattleData(battleData,1,1)
		g_openDlgWithNameMore("UILine",DlgManager._ui,{
			_type = GameConst.FIGHT_TYPE_4002, 
			line_type = 1,
			rightname = self._args.data.name
		})
		-- self:showReddot()
		self:close()
	end
end

function UIGuildWarChallenge:touchHandler(sender)
	if sender == self.nodes.Button_lookfor then
		g_openDlgWithName('UIGuildWarDef', nil, {tserverid = self._args.tserverid, tfactionid = self._args.tfactionid, hold = self._args.data})
	else
		if self._args.switchstr == g_getStrById(1197) then
			return
		end
		if g_tab('TAB_GlobleValue', 10064, 'Value') == self._args.fightcount then
			return g_showTipsById(1772)
		end
		if not self._args.canChallenge then
			return g_showTipsById(1910)
		end
		if sender == self.nodes.Button_go then
			if self._args.data.ruinsnum == g_tab('TAB_GlobleValue', 10068, 'Value') then
				g_showTipsById(2342)
			else
				g_openDlgWithName("UISureAgain"):setData(g_getStrById(1200), function()
					local reader = factionwar_pb.MSG_FACTIONWAR_CHANGELL_REQ()
					reader.factionid = self._args.tfactionid
					reader.id = self._args.data.id
					reader.formationid = g_player.lineups[1][1].formationid
					reader.difficulty = 0
					NetWorkManager.sendMsg(msg_pb.MSGID_FACTIONWAR_CHANGELL_REQ, reader)
				end)
			end
		else
			local difficulty = 1
			if sender == self.nodes.Button_fight2 then
				difficulty = 2
			elseif sender == self.nodes.Button_fight3 then
				difficulty = 3
			end
			local reader = factionwar_pb.MSG_FACTIONWAR_CHANGELL_REQ()
			reader.factionid = self._args.tfactionid
			reader.id = self._args.data.id
			reader.formationid = g_player.lineups[1][1].formationid
			reader.difficulty = difficulty
			NetWorkManager.sendMsg(msg_pb.MSGID_FACTIONWAR_CHANGELL_REQ, reader)
		end
	end
end

return UIGuildWarChallenge