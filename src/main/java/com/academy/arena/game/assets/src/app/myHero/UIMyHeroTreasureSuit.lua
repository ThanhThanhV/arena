 local UIMyHeroTreasureSuit = class('UIMyHeroTreasureSuit', UIBase)

function UIMyHeroTreasureSuit:onInit()
	self.csbPath = 'res/ccs/UIMyHeroTreasureSuit.csb'
	self:createNode()
	TreasureCache.setSchemeAvailability()
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_132.png",self)
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_off, handler(self, self.treOff))
	self:addTouchEventListenerWithType(self.nodes.Button_save, handler(self, self.treSave))
	self:setHeroSchemeslist()
	self:drawView()
end

function UIMyHeroTreasureSuit:drawView()
	-- dump(TreasureCache.schemelist)
	g_createClickIcon(self.nodes.Image_item, 8002,self)
	self.nodes.Text_num:setString(g_getBigNumString(g_player.diamond ))
	local Text_plan_name = g_seekWidgetByName(self.nodes.Image_shadow_1, 'Text_plan_name')
	-- dump(self._args.heroData.treasure_hole)
	local SchemeDress
	for i,v in ipairs(TreasureCache.schemelist) do
		local samedress = true
		local hasdress = false
		for j,k in ipairs(v.itemid) do
			if self._args.heroData.treasure_hole[j] ~= k then
				samedress = false
			end
			if k > 0 then
				hasdress = true
			end
		end
		if samedress and hasdress then
			SchemeDress = v
			break
		end
	end
	-- dump(SchemeDress)
	if SchemeDress then
		Text_plan_name:setString(g_getStrById(2819)..'['.. SchemeDress.name ..']')
	else
		Text_plan_name:setString(g_getStrById(2817))
	end
	self.SchemeDress = SchemeDress
	local Text_hint_1 = g_seekWidgetByName(self.nodes.Image_shadow_1, 'Text_hint_1')
	Text_hint_1:setString('')
	local Panel_trelist_hero = g_seekWidgetByName(self.nodes.Image_shadow_1, 'Panel_trelist_hero')
	for i=1,4 do
		local Image_equ = g_seekWidgetByName(Panel_trelist_hero, 'Image_equ_'..i, handler(self, self.suitTre))
		Image_equ.position = i
		Image_equ.data = nil
		local Panel_item = g_seekWidgetByName(Image_equ, 'Panel_item')
		if self._args.heroData.treasure_hole[i] > 0 then
			Panel_item:removeAllChildren()
			Panel_item:setTouchEnabled(true)
			Image_equ:setTouchEnabled(false)
			local netdata = ItemCache.getItemInfo(self._args.heroData.treasure_hole[i])
			Image_equ.data = {tabdata = g_tab('TAB_Treasure', netdata.configid), netdata = netdata}
			Panel_item:addChild(G_ItemAll:icon({configid = netdata.configid, netData = netdata}))
			g_showItemTips(Panel_item, {uiFrom = 'UIMyHeroTreasureSuit', configid = netdata.configid, netData = netdata})
		else
			Panel_item:removeAllChildren()
			Panel_item:setTouchEnabled(false)
			Image_equ:setTouchEnabled(true)
		end
	end
	local Panel_suit_tips_0 = g_seekWidgetByName(self.nodes.Image_shadow_1, 'Panel_suit_tips_0')
	local Text_nothing_0 = g_seekWidgetByName(self.nodes.Image_shadow_1, 'Text_nothing_0')
	self:setSchemeNowSuit(Panel_suit_tips_0, Text_nothing_0, self._args.heroData.treasure_hole)
	local Panel_hero = g_seekWidgetByName(self.nodes.Image_shadow_1, 'Panel_hero')
	Panel_hero:removeAllChildren()
	Panel_hero:addChild(G_ItemAll:icon({configid = self._args.heroData.configid, netData = self._args.heroData}))
	self:drawSchemelist()
end

function UIMyHeroTreasureSuit:setHeroSchemeslist()
	local starRule = g_tab("TAB_TreasureRule", 1, 'Star')
	self.heroSchemes = {}
	for i,v in ipairs(HeroCache.heroInfo) do
		if v.star >= starRule then
			table.insert(self.heroSchemes, v)
		end
	end
end

function UIMyHeroTreasureSuit:haveSameScheme(scheme)
	for i,v in ipairs(self.heroSchemes) do
		local sames = true
		local hasone = false
		for j,k in ipairs(v.treasure_hole) do
			if k ~= scheme[j] then
				sames = false
				break
			end
			if k > 0 then
				hasone = true
			end
		end
		if sames and hasone then
			return v
		end
	end
end

function UIMyHeroTreasureSuit:drawSchemelist()
	self.nodes.ListView_project:removeAllChildren()
	local schemelist = table.clone(TreasureCache.schemelist)
	if #schemelist < #g_tabSrc('TAB_TreasureSuit') then
		table.insert(schemelist, {locked = true, conf = g_tab('TAB_TreasureSuit', #schemelist + 1)})
	end
	-- dump(schemelist)
	for i,v in ipairs(schemelist) do
		local Panel_plans = self.nodes.Panel_plans:clone()
		local Panel_suit = g_seekWidgetByName(Panel_plans, 'Panel_suit'):hide()
		local Panel_pay = g_seekWidgetByName(Panel_plans, 'Panel_pay'):hide()
		local Panel_lock = g_seekWidgetByName(Panel_plans, 'Panel_lock'):hide()
		if v.locked then
			Panel_pay:show()
			local Text_plans = g_seekWidgetByName(Panel_plans, 'Text_plans')
			Text_plans:setString('['..v.conf.s_Name..']')
			local Text_pay = g_seekWidgetByName(Panel_pay, 'Text_pay')
			local u_Reward = g_tab('TAB_TreasureSuit', i, 'u_Reward')
			g_createRichLabelByCopy(Text_pay, string.format(g_getStrById(2829), u_Reward[1][1], u_Reward[1][2]))
			local Button_unlock = g_seekWidgetByName(Panel_pay, 'Button_unlock')
			Button_unlock.money = g_tab('TAB_TreasureSuit', i, 'u_Reward')[2]
			Button_unlock.index = i
			self:addTouchEventListenerWithType(Button_unlock, handler(self, self.unlockSuit))
		else
			Panel_suit:show()
			local Text_plans = g_seekWidgetByName(Panel_plans, 'Text_plans')
			Text_plans:setString('['..g_tab('TAB_TreasureSuit', v.configid, 's_Name')..']')
			local Button_pen = g_seekWidgetByName(Panel_plans, 'Button_pen', handler(self, self.editName))
			Button_pen.configid = v.configid
			Button_pen:setPositionX(Text_plans:getPositionX() + Text_plans:getContentSize().width + 30)
			local Text_have_hero = g_seekWidgetByName(Panel_plans, 'Text_have_hero')
			local Text_have = g_seekWidgetByName(Panel_plans, 'Text_have')
			local ownner = self:haveSameScheme(v.itemid)
			if ownner then
				Text_have_hero:setString(g_tab('TAB_Hero', HeroCache.getHeroInfo(ownner.id).configid, 's_Name'))
				Text_have:show()
			else
				Text_have_hero:setString('')
				Text_have:hide()
			end
			local Button_dress = g_seekWidgetByName(Panel_plans, 'Button_dress', handler(self, self.suitPlan))
			Button_dress.scheme = v
			Button_dress.ownner = ownner
			for i=1,4 do
				local Button_equ = g_seekWidgetByName(Panel_plans, 'Image_equ_'..i, handler(self, self.suitSchemeTre))
				Button_equ.position = i
				Button_equ.data = nil
				Button_equ.configid = v.configid
				Button_equ.scheme = v
				local Panel_item = g_seekWidgetByName(Button_equ, 'Panel_item')
				if v.itemid[i] > 0  then
					Panel_item:removeAllChildren()
					Panel_item:setTouchEnabled(true)
					Button_equ:setTouchEnabled(false)
					local netdata = ItemCache.getItemInfo(v.itemid[i])
					Button_equ.data = {tabdata = g_tab('TAB_Treasure', netdata.configid), netdata = netdata}
					Panel_item:addChild(G_ItemAll:icon({configid = netdata.configid, netData = netdata}))
					g_showItemTips(Panel_item, {uiFrom = 'UIMyHeroTreasureSuit', configid = netdata.configid, netData = netdata, scheme = v})
				else
					Panel_item:removeAllChildren()
					Panel_item:setTouchEnabled(false)
					Button_equ:setTouchEnabled(true)
				end
			end
			local Panel_suit_tips = g_seekWidgetByName(Panel_plans, 'Panel_suit_tips')
			local Text_nothing = g_seekWidgetByName(Panel_plans, 'Text_nothing') 
			self:setSchemeNowSuit(Panel_suit_tips, Text_nothing, v.itemid)
		end 
		self.nodes.ListView_project:pushBackCustomItem(Panel_plans)
	end
end

function UIMyHeroTreasureSuit:setSchemeNowSuit(Panel_suit, Text_nothing, treasure_hole)
	local nowsuit =  self:tt(treasure_hole)
	local isLock = true
	local list = string.sub(g_getStrById(2478),-23)
	if not Panel_suit.initpos then
		Panel_suit.initpos = cc.p(Panel_suit:getPosition())
	end
	local Text_active = g_seekWidgetByName(Panel_suit, 'Text_active'):hide()
	local Text_tre_suits = g_seekWidgetByName(Panel_suit, 'Text_tre_suits'):hide()
	local Image_tre_suit = g_seekWidgetByName(Panel_suit, 'Image_tre_suit'):hide()
	local Image_tre_suit_0 = g_seekWidgetByName(Panel_suit, 'Image_tre_suit_0'):hide()
	local Text_tre_suits_0 = g_seekWidgetByName(Panel_suit, 'Text_tre_suits_0'):hide()
	local activenum = 0
	Text_nothing:show()
	Text_active:setString(string.sub(g_getStrById(2478),1,10))
	for i,v in ipairs(g_tabSrc('TAB_TreasureSuitAtt')) do
		for j,k in ipairs(nowsuit) do
			if k[1] == v.Type and k[2] == v.Star then
				if k[3] == v.u_SuitAtt[2][1] then
					Text_nothing:hide()
					Text_active:show()
					Text_tre_suits:show()
					Image_tre_suit:show()
					activenum = activenum + 1
					g_loadTextureByCode(Image_tre_suit,"res/icon/UITreasureSuit/treasuresuit_"..v.Type..".png",self)
					local suit = g_getStrById(2629 + v.Type)
					Text_tre_suits:setString(string.format(list,v.Star,suit,v.u_SuitAtt[2][1]))
					break
				elseif k[3] >= v.u_SuitAtt[1][1] then
					if isLock then
						Text_nothing:hide()
						Text_active:show()
						Text_tre_suits:show()
						Image_tre_suit:show()
						activenum = activenum + 1
						g_loadTextureByCode(Image_tre_suit,"res/icon/UITreasureSuit/treasuresuit_"..v.Type..".png",self)
						local suit = g_getStrById(2629 + v.Type)
						Text_tre_suits:setString(string.format(list,v.Star,suit,v.u_SuitAtt[1][1]))
						isLock = false
					else
						Text_nothing:hide()
						activenum = activenum + 1
						Image_tre_suit_0:show()
						Text_tre_suits_0:show()
						local suit1 = g_getStrById(2629 + v.Type)
						Text_tre_suits_0:setString(string.format(list,v.Star,suit,v.u_SuitAtt[1][1]))
						g_loadTextureByCode(Image_tre_suit_0,"res/icon/UITreasureSuit/treasuresuit_"..v.Type..".png",self)
						Text_tre_suits_0:setString(string.format(list,v.Star,suit1,v.u_SuitAtt[1][1]))
					end
				end
			end
		end
	end
	if activenum == 1 then
		Panel_suit:setPosition(cc.p(Panel_suit.initpos.x, Panel_suit.initpos.y - 15))
	elseif activenum == 2 then
		Panel_suit:setPosition(Panel_suit.initpos)
	end
end

function UIMyHeroTreasureSuit:tt(treasure_hole)
	local a = {}
	for i,v in ipairs(treasure_hole) do
		if v ~= 0 then
			local treasureData = ItemCache.getItemInfo(v)
			local data = g_tab('TAB_Treasure',treasureData.configid)
			local b = {}
			b[1] = data.Type
			b[2] = data.Star
			b[3] = 1
			table.insert(a,b)
		end	
	end
	a = self:merge(a)
	return a
end	

function UIMyHeroTreasureSuit:merge( data )
    local function generateIndex( ty )
        assert(type(ty) == "number")
    	return ty * 1000000  
    end
    -- 合并
    local temp = {}
    local tempx = {}
    local pos = 0
    for i, v in ipairs(data) do
        local index = generateIndex( v[1] )
        local p = temp[index]
        if p then
            local re = tempx[p]
            if re[2] and re[2] > v[2] then
            	re[2] = v[2]
            else
            	re[2] = re[2] or v[2]
            end	
            re[3] = re[3] + v[3]
        else
            table.insert(tempx,{ v[1],v[2],v[3]})
            pos = pos + 1
            temp[index] = pos
        end
    end
    return tempx
end

function UIMyHeroTreasureSuit:unlockSuit(sender)
	local u_Reward = g_tab('TAB_TreasureSuit', sender.index, 'u_Reward')
	g_openDlgWithName("UISureAgain"):setData('#C(#5E4324)'..string.format(g_getStrById(2652), u_Reward[1][2]), function()
		if ItemCache.getItemCount(u_Reward[1][1]) < u_Reward[1][2] then
			g_showItemNotEnough(u_Reward[1][1])
		else
			local reader = treasure_pb.MSG_TREASURE_SCHEME_OPEN_REQ()
			reader.configid = sender.index
			NetWorkManager.sendMsg(msg_pb.MSGID_TREASURE_SCHEME_OPEN_REQ, reader)
		end
	end, nil, 1)
end

function UIMyHeroTreasureSuit:editName(sender)
	g_openDlgWithName('UIITreasureSuitName', nil, {configid = sender.configid})
end

function UIMyHeroTreasureSuit:suitTre(sender)
	g_openDlgWithName('UIMyHeroTreasureList', nil, {position = sender.position, heroid = self._args.heroData.id})
end

function UIMyHeroTreasureSuit:suitSchemeTre(sender)
	g_openDlgWithName('UIMyHeroTreasureList', nil, {position = sender.position, scheme = sender.scheme})
end

function UIMyHeroTreasureSuit:suitPlan(sender)
	if sender.ownner and sender.ownner.id == self._args.heroData.id then
		return g_showTipsById(2826)
	end
	local itemnum = 0
	for i,v in ipairs(sender.scheme.itemid) do
		if v > 0 then
			itemnum = itemnum + 1
		end
	end
	if itemnum == 0 then
		return g_showTipsById(2830)
	end
	local otherdatas = {}
	for i,v in ipairs(ItemCache.itemInfo) do
		if v.heroid > 0 and v.heroid ~= self._args.heroData.id and table.indexOf(sender.scheme.itemid, v.id) and g_tab("TAB_Item", v.configid, 'ButtonType') == 6 then
			table.insert(otherdatas, v)
		end
	end
	local tre_remind_else = GameUserDefault.getString('tre_remind_else_'..g_player.id)
	if #otherdatas == 0 or tre_remind_else == 'true' then
		local sameheroid = {}
		for i,v in ipairs(otherdatas) do
			if not table.indexOf(sameheroid, v.heroid) then
				table.insert(sameheroid, v.heroid)
			end
		end
		local reader = hero_pb.MSG_HERO_AUTO_DETTACH_TREASURE_REQ()
		reader.heroid = self._args.heroData.id
		NetWorkManager.sendMsg(msg_pb.MSGID_HERO_AUTO_DETTACH_TREASURE_REQ, reader)
		if #sameheroid == 1 and #otherdatas == 4 then
			local reader = hero_pb.MSG_HERO_AUTO_DETTACH_TREASURE_REQ()
			reader.heroid = sameheroid[1]
			NetWorkManager.sendMsg(msg_pb.MSGID_HERO_AUTO_DETTACH_TREASURE_REQ, reader)
		else
			-- for i,v in ipairs(otherdatas) do
			-- 	local reader = hero_pb.MSG_HERO_DETTACH_TREASURE_REQ()
			-- 	reader.heroid = v.heroid
			-- 	reader.index = g_tab("TAB_Treasure", v.configid, 'Position')
			-- 	NetWorkManager.sendMsg(msg_pb.MSGID_HERO_DETTACH_TREASURE_REQ, reader)
			-- end
			for i,v in ipairs(sender.scheme.itemid) do
				if v > 0 then
					local itemdata = ItemCache.getItemInfo(v)
					if itemdata.heroid > 0 then
						local reader = hero_pb.MSG_HERO_DETTACH_TREASURE_REQ()
						reader.heroid = itemdata.heroid
						reader.index = g_tab("TAB_Treasure", itemdata.configid, 'Position')
						NetWorkManager.sendMsg(msg_pb.MSGID_HERO_DETTACH_TREASURE_REQ, reader)
					end
				end
			end
		end
		dump(otherdatas)
		local reader = hero_pb.MSG_HERO_AUTO_ATTACH_TREASURE_REQ()
		reader.heroid = self._args.heroData.id
		dump(sender.scheme.itemid)
		for j,k in ipairs(sender.scheme.itemid) do
			reader.itemid:append(k)
		end
		NetWorkManager.sendMsg(msg_pb.MSGID_HERO_AUTO_ATTACH_TREASURE_REQ, reader)
	else
		g_openDlgWithName('UIMyHeroTreasureRemindElse', nil, {scheme = sender.scheme, otherdatas = otherdatas, herodata = self._args.heroData})
	end
end

function UIMyHeroTreasureSuit:treOff(sender)
	for i,v in ipairs(self._args.heroData.treasure_hole) do
		if v > 0 then
			local reader = hero_pb.MSG_HERO_DETTACH_TREASURE_REQ()
			reader.heroid = self._args.heroData.id
			reader.index = i
			NetWorkManager.sendMsg(msg_pb.MSGID_HERO_DETTACH_TREASURE_REQ, reader)
		end
	end
end

function UIMyHeroTreasureSuit:treSave(sender)
	local holenum = 0
	for i,v in ipairs(self._args.heroData.treasure_hole) do
		if v > 0 then
			holenum = holenum + 1
		end
	end
	if holenum == 0 then
		g_showTipsById(2827)
	else
		g_openDlgWithName('UIMyHeroTreasureChooseSuit', nil, {heroData = self._args.heroData, treasure = self._args.heroData.treasure_hole, SchemeDress = self.SchemeDress})
	end
end

function UIMyHeroTreasureSuit:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_HERO_DETTACH_TREASURE_RESP and reader.returncode == 0 then
		self:drawView()
	elseif msgid == msg_pb.MSGID_HERO_ATTACH_TREASURE_RESP and reader.returncode == 0 then
		self:drawView()
	elseif msgid == msg_pb.MSGID_TREASURE_SCHEME_SAVE_RESP and reader.returncode == 0 then
		self:drawView()
	elseif msgid == msg_pb.MSGID_HERO_ATTACH_TREASURE_RESP and reader.returncode == 0 then
		self:drawView()
	elseif msgid == msg_pb.MSGID_TREASURE_SCHEME_NAME_RESP and reader.returncode == 0 then
		self:drawView()
	elseif msgid == msg_pb.MSGID_TREASURE_SCHEME_OPEN_RESP and reader.returncode == 0 then
		self:drawView()
	elseif msgid == msg_pb.MSGID_TREASURE_SCHEME_LIST_RESP and reader.returncode == 0 then
		self:drawView()
	elseif msgid == msg_pb.MSGID_HERO_AUTO_ATTACH_TREASURE_RESP and reader.returncode == 0 then
		self:drawView()
	elseif msgid == msg_pb.MSGID_TREASURE_EXCHANGE_RESP and reader.returncode == 0 then
		self:drawView()
	end
end

return UIMyHeroTreasureSuit