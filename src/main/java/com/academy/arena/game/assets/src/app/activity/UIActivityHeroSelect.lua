local UIActivityHeroSelect = class("UIActivityHeroSelect",ActBase)
function UIActivityHeroSelect:uiInit()
	self.csbPath = "res/ccs/UIActivityHeroSelect.csb"
	self:createNode()
	self.data = self._args.data
	self.gmid = self._args.gmid
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.Panel_hero_effect = g_seekWidgetByName(self._root,"Panel_hero_effect")
	self.Image_name = g_seekWidgetByName(self._root,"Image_name")
	g_seekWidgetByName(self._root,"Button_look_over",handler(self,self.lookOver))
	g_seekWidgetByName(self._root,"Button_left",handler(self,self.onBtnLeft))
	g_seekWidgetByName(self._root,"Button_right",handler(self,self.onBntRight))
	self.ListView_heros = g_seekWidgetByName(self._root,"ListView_heros")
	self.Panel_hero = g_seekWidgetByName(self._root,"Panel_hero",handler(self,self.cklikeHreo))
	self.Button_change = g_seekWidgetByName(self._root,"Button_change",handler(self,self.change))
	self.Text_look_over_1 = g_seekWidgetByName(self._root,"Text_look_over_1")
	self.Text_name = g_seekWidgetByName(self._root,"Text_name")
	self.nowSelect = 0
	self.isFrist = true
	g_loadTextureByCode(self.nodes.Image_choose,"res/icon/UITitle/title_128.png",self)
end

function UIActivityHeroSelect:drawUI()
	self.data9003 = {}
	self.data9012 = {}
	self.data9011 = {}
	for i,v in ipairs(self.data.rule) do
		if v.ruletype == 9003 then
			table.insert(self.data9003,v)
		elseif v.ruletype == 9012 then
			table.insert(self.data9012,v)
		elseif v.ruletype == 9011 then
			table.insert(self.data9011,v)
		end
	end
	self.nowSelect = self.data9012[1].progress
	if self.heros == nil then
		self.heros = {}
		self:changeItemPos()
		for k,j in ipairs(self.data9003) do 
			local hero = self.Panel_hero:clone()
			local Image_small = g_seekWidgetByName(hero,"Image_small")
			hero.Image_small = Image_small
			hero.index = k
			self.heroId = self.data9003[k].condition[3]
			local baseInfo = LocalData.getHeroBaseInfo(self.heroId, g_tab("TAB_Hero",self.heroId,'InitialStar'))
			local Image_hero = g_seekWidgetByName(Image_small,"Image_hero")
			g_loadTextureByCode(Image_hero,"res/icon/HeroRoundHead/heroroundhead_"..baseInfo.RoleShapesID..".png",self)
			-- g_loadTextureByCode(Image_small,"res/icon/HeroHead/herohead_"..j.condition[3].."1"..".png")
			table.insert(self.heros,hero)
			local Text_hero = g_seekWidgetByName(hero,"Text_hero")
			Text_hero:setString(g_tab("TAB_Hero",self.data9003[k].condition[3],"s_Name"))
			if k == self.nowSelect then
				Image_small:setColor(cc.c3b(255, 255, 255))
			else
				Image_small:setColor(cc.c3b(88, 87, 86))
			end
			if self.isFrist then
				
				self.ListView_heros:pushBackCustomItem(hero)
			end
		end
	end
	dump(self.heros)
	self.isFrist = false
	local Image_item = g_seekWidgetByName(self.Button_change,"Image_item")
	g_loadTextureByCode(Image_item,"res/icon/Item/item_"..g_tab("TAB_Item",self.data9011[1].condition[2],"Icon")..".png",self)
	local Text_number = g_seekWidgetByName(self.Button_change,"Text_number")
	Text_number:setString(self.data9011[1].condition[4])

	-- local Text_change = g_seekWidgetByName(self.Button_change,"Text_change")
	self:cklikeHreo({index = self.nowSelect,Image_small = self.heros[self.nowSelect].Image_small})
end

function UIActivityHeroSelect:changeItemPos()
	if #self.data9003 < 4 then
		for i=1,4 - #self.data9003 do
			local black = self.Panel_hero:clone()
			black:hide()
			black:setScale(0.5)
			self.ListView_heros:pushBackCustomItem(black)
		end
	end
end

function UIActivityHeroSelect:cklikeHreo(sender)
	for i,v in ipairs(self.heros) do
		if sender.index == i then
			self.heros[i].Image_small:setColor(cc.c3b(255,255,255))
		else 
			self.heros[i].Image_small:setColor(cc.c3b(88,87,86))
		end
	end
	self.Text_name:setString(g_tab("TAB_Hero",self.data9003[sender.index].condition[3],"s_Name"))
	self.Text_look_over_1:setString(g_tab("TAB_Hero",self.data9003[sender.index].condition[3],"s_HeroTypeInfo"))
	self.Panel_hero_effect:removeAllChildren()
	local heroid = self.data9003[sender.index].condition[3]
	local RoleShapesID = LocalData.getHeroBaseInfo(heroid, g_tab("TAB_Hero", heroid, 'InitialStar')).RoleShapesID
	local effect = GameEffect.createEffect(self,0,RoleShapesID, nil, nil, false, true)
    effect:setScale(0.5)
    effect:setPosition(cc.p(self.Panel_hero_effect:getContentSize().width / 2, 0))
    effect:setAnimation(0,"holdon",true)
    effect:addTo(self.Panel_hero_effect)
    self.nowSelect = sender.index
 	-- local reader = activity_pb.MSG_ACTIVITY_OPERATION_REQ()
	-- reader.gmid = self.data.gmid
	-- reader.index = self.data9003[self.nowSelect].index
	-- reader.param:append(self.data9003[self.nowSelect].index)
	-- NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_OPERATION_REQ,reader)
end

-- 查看图鉴
function UIActivityHeroSelect:lookOver()
	self.herodata = LocalData.getHeroBaseInfo(self.data9003[self.nowSelect].condition[3], g_tab("TAB_Hero", self.data9003[self.nowSelect].condition[3], 'InitialStar'))
	-- g_openDlgWithName("UIHandbook",DlgManager._ui,{single = true, selectRaceType = 1, starMod = self.herodata, isHide = true, allDatas = {self.herodata}},9999)
	g_openDlgWithName("UIHeroMessage",nil,{heroData = self.herodata})
end


function UIActivityHeroSelect:onBtnLeft()
	if self.nowSelect <= 1 then
		self.nowSelect = #self.data9003
	else
		self.nowSelect = self.nowSelect - 1
	end
	self:cklikeHreo({index = self.nowSelect })
end

function UIActivityHeroSelect:onBntRight()
	if self.nowSelect >= #self.data9003 then
		self.nowSelect = 1
	else
		self.nowSelect = self.nowSelect + 1
	end
	self:cklikeHreo({index = self.nowSelect })
end

function UIActivityHeroSelect:change()
	if ItemCache.getItemCount(self.data9011[1].condition[2]) < self.data9011[1].condition[4] then
	    g_showItemNotEnough(self.data9011[1].condition[2])
	    return
    end
	local reader = activity_pb.MSG_ACTIVITY_OPERATION_REQ()
	reader.gmid = self.gmid
	reader.index = self.data9011[1].index
	reader.param:append(self.nowSelect)
	local itemId = g_tab("TAB_Item",self.data9011[1].condition[2],"Icon")
	local itemName = g_tab("TAB_Hero",self.data9003[self.nowSelect].condition[3],"s_Name")
	g_openDlgWithName("UISureAgain"):setData(string.format(g_getStrById(2806),itemId,self.data9011[1].condition[4],itemName),function()
		NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_OPERATION_REQ,reader)
	end,nil,1)
end
-- g_getStrById(2455)

function UIActivityHeroSelect:onMessage(msgid,reader)
	if msgid == msg_pb.MSGID_ACTIVITY_OPERATION_RESP then
		if reader.returncode == 0 then
			self:close()
			-- self:drawUI()
			-- printLog(reader)
		end
	end
end




return UIActivityHeroSelect