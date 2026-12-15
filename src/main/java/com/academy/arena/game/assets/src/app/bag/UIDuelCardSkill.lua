local UIDuelCardSkill = class('UIDuelCardSkill', UIBase)

function UIDuelCardSkill:onInit()
	self.csbPath = "res/ccs/UIDuelCardSkill.csb"
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self.Button_default = g_seekWidgetByName(self._root,"Button_default",handler(self,self.setDefault))
	if not self._args.linetype then
		self.nodes.Button_choose:setPositionX(display.width/2)
		self.Button_default:hide()
	end
	self.cards = {}
	print("=-=====self._args.linetype=========",self._args.linetype)
	if self._args.linetype then
		self.hole = {}
		self.orihole = {}
		if self._args._type == GameConst.FIGHT_TYPE_5004 or self._args.uiline.line_type == 32 or self._args._type == GameConst.FIGHT_TYPE_2004 then
			local lineindex = self._args.uiline.line_index
			for i,v in ipairs(self._args.uiline.lineups[lineindex].cards) do
				self.hole[i] = v
				self.orihole[i] = v
			end
		else
			for i,v in ipairs(g_player.lineups[self._args.linetype][1].cards) do
				self.hole[i] = v
				self.orihole[i] = v
			end
		end
	else
		self.hole = table.clone(DueldiskCache.dueldisk.hole)
		self.orihole = table.clone(DueldiskCache.dueldisk.hole)
	end
	dump(self.hole)
	local insertcard = {}
	-- for i,v in ipairs(ItemCache.getItemAllInfo()) do
	-- 	local data = g_tab("TAB_Item",v.configid)
	-- 	if data.ButtonType == 5 then
	-- 		table.insert(self.cards, v)
	-- 		table.insert(insertcard, data.CardId)
	-- 	end
	-- end
	for i,v in ipairs(g_tabSrc("TAB_DuelCard")) do
		local itemid = self:getMax(v.id)
		local iteminfo = ItemCache.getItemInfo(itemid)
		if itemid ~= 0 and iteminfo and self:isNotHave(itemid) then
			table.insert(self.cards,iteminfo)
		end
	end
	table.sort(self.cards, function(a, b)
		local sa = 0
		if self.putonCardid == a.configid then
			sa = 1
		end
		local sb = 0
		if self.putonCardid == b.configid then
			sb = 1
		end
		if sa ~= sb then
			return sa > sb
		end
		local locala = g_tab("TAB_Item",a.configid)
		local localb = g_tab("TAB_Item",b.configid)
		if locala.Quality ~= localb.Quality then
			return locala.Quality > localb.Quality
		end
		if locala.Star ~= localb.Star then
			return locala.Star > localb.Star
		end
	end)
	if #self.cards > 0 then
		self.nodes.Image_no_list:hide()
	else
		self.nodes.Image_no_list:show()
	end
	local args = {
	    parentUI = self, -- 父节点
	    listView = self.nodes.ListView_cards, -- 列表
	    num = 4, --每行多少列
	    datas = self.cards, --所有数据
	    item = self.nodes.Panel_card, -- 需要多次创建的控件
	    updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    maxNum = #self.cards, --最大数据  应该跟datas 长度 一样
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = 12 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args)
	self:updateSkillItem()
	self:addTouchEventListenerWithType(self.nodes.Button_choose, handler(self, self.changeskillsort))
end

function UIDuelCardSkill:setDefault()
	-- if g_manager:findMore("UILine",self._args._type) then
	-- 	-- self.uiline = g_manager:findMore("UILine",self._args._type)
 --  --       self.uiline:setTempLineupduel(DueldiskCache.dueldisk.hole) 
 --        for i,v in ipairs(DueldiskCache.dueldisk.hole) do
	-- 		self.hole[i]=v
	-- 	end
 --        self:refItemSelect()
	-- 	self:updateSkillItem()
 --        return
	-- end
	if  (self._args._type == GameConst.FIGHT_TYPE_5004 or self._args.uiline.line_type == 32) or self._args._type == GameConst.FIGHT_TYPE_2004 then
		-- 	dump(g_player.lineups[self._args.linetype][1])
		-- self.uiline = g_manager:findMore("UILine",self._args._type)
        -- self._args.uiline:setTempLineupduel(DueldiskCache.dueldisk.hole) 
        for i,v in ipairs(DueldiskCache.dueldisk.hole) do
			self.hole[i]=v
		end
		self:refItemSelect()
		self:updateSkillItem()
        return
	end
	-- local lineup = g_player.lineups[self._args.linetype][1]
	-- local lineup = self._args.uiline.lineups[self._args.uiline.line_index]
    -- local reader = lineup_pb.MSG_LINEUP_SAVE_REQ()
    -- reader.index = 0
    -- reader.lineuptype = lineup.lineuptype
    -- reader.formationid = lineup.formationid
    -- reader.weaponid = lineup.weaponid
    -- reader.heartenid = lineup.heartenid
    -- reader.relieferid = lineup.relieferid
    -- for i,v in ipairs(lineup.heroid) do
    --     reader.heroid:append(v)
    -- end
	-- for i,v in ipairs(DueldiskCache.dueldisk.hole) do
	-- 	reader.cards:append(v)
	-- end
	-- print('#reader.cards', #reader.cards)
	-- for i,v in ipairs(reader.cards) do
	-- 	print(i,v)
	-- end
	-- NetWorkManager.sendMsg(msg_pb.MSGID_LINEUP_SAVE_REQ,reader)

	for i,v in ipairs(DueldiskCache.dueldisk.hole) do
		g_player.lineups[self._args.linetype][self._args.uiline.line_index].cards[i] = v
		self.hole[i]=v
	end
	self:refItemSelect()
	self:updateSkillItem()
end

function UIDuelCardSkill:onMessage(msgID,reader)
	if msgID == msg_pb.MSGID_LINEUP_SAVE_RESP and reader.returncode == 0 then
		for i,v in ipairs(self.hole) do
			g_player.lineups[self._args.linetype][self._args.uiline.line_index].cards[i] = v
		end
		self._args.uiline:setTempLineupduel(self.hole) 
		self:refItemSelect()
		self:updateSkillItem()
		self:close()
	end
end

function UIDuelCardSkill:getMax(cardId)
	local maxItemId = 0
	local Type = g_tab("TAB_DuelCard",cardId,"Type")
	local maxQuality = 0
	local maxStar = 0
	local maxEvoLevel = 0
	local itemInfos = ItemCache.getItemAllInfo()
	for i,v in ipairs(itemInfos) do
		local cardId = g_tab("TAB_Item",v.configid,"CardId") 
		local cardInfo = g_tab("TAB_DuelCard",cardId) 
		if cardInfo and Type == cardInfo.Type then
			if cardInfo.Quality > maxQuality or cardInfo.Star > maxStar or cardInfo.EvoLevel > maxEvoLevel then
				maxQuality = cardInfo.Quality
				maxStar = cardInfo.Star
				maxItemId = v.id
				maxEvoLevel = cardInfo.EvoLevel
			end
			
		end
	end
	return maxItemId
end

function UIDuelCardSkill:isNotHave(itemid)
	for i,v in ipairs(self.cards) do
		if v.id == itemid then
			return false
		end
	end
	return true
end


function UIDuelCardSkill:refItemSelect()
	if self.nodes.ListView_cards.cells then
		for j,item in ipairs(self.nodes.ListView_cards.cells) do
			if item and item ~= 'nil' then
				local Panel_item = g_seekWidgetByName(item, 'Panel_item')
				local Image_black = g_seekWidgetByName(item, 'Image_black')
				local Text_num = g_seekWidgetByName(item, 'Text_num_sort')
				Text_num:setString('')
				Image_black:hide()
				for i,v in ipairs(self.hole) do
					if v > 0 and v == g_tab('TAB_Item', item.data.configid, 'CardId') then
						print(v, item.data.configid)
						Text_num:setString(i)
						Image_black:show()
					end
				end
			end
		end
	end
end

function UIDuelCardSkill:updateItem(item)
	local Text_num = g_seekWidgetByName(item, 'Text_num_sort')
	local Panel_item = g_seekWidgetByName(item, 'Panel_item')
	local Image_black = g_seekWidgetByName(item, 'Image_black')
	Image_black:hide()
	Panel_item:removeAllChildren()
	local gitem = G_ItemAll:icon({configid = item.data.configid})
	Panel_item:addChild(gitem)
	Panel_item.gitem = gitem
 	Text_num:setString('')
 	print('item.data.configid', item.data.configid)
	for i,v in ipairs(self.hole) do
		if v > 0 and v == g_tab('TAB_Item', item.data.configid, 'CardId') then
			print(v, item.data.configid)
			Text_num:setString(i)
			Image_black:show()
		end
	end
	local Text_card_name = g_seekWidgetByName(item, 'Text_card_name')
	local itemdata = g_tab('TAB_Item', item.data.configid)
	Text_card_name:setString(itemdata.s_Name)
	g_setLabelScale(Text_card_name, true)
	Text_card_name:setColor(g_convertColor(g_tab("TAB_Color",itemdata.Quality+1,"s_Color")))
	if not Panel_item.inits then
		Panel_item.inits = true
		item:onTouch(function(event)
			if event.name == "began" then
	    		if not self.touchTime then
	    			self.touchTarget = event.target
	    			self.touchTime = g_server_time
	    		end
				AudioUtils.playButtonEffect()
	    	elseif event.name == "cancelled" then
	    		self.touchTime = nil
	    	elseif event.name == "ended" then
	    		self.touchTime = nil
	    		if g_manager:find('UITipsDuelCard') then
	    		else
					self:choosecard(event.target)
				end
	    	end
		end)
	end
end

function UIDuelCardSkill:update()
	if self.touchTime and g_server_time - self.touchTime > 0.5 then
		self.touchTime = nil
		g_openDlgWithName("UITipsDuelCard",DlgManager._tips, {data = {configid = self.touchTarget.data.configid}, hidetabs = true})
	end
end

function UIDuelCardSkill:ishasHero(lineups)
    local notHero = true
    for i,v in ipairs(lineups.heroid) do
        if v ~= 0 then
            notHero = false
        end 
    end
    return notHero
end

function UIDuelCardSkill:changeskillsort()
	dump(self.orihole)
	dump(self.hole)
	if self._args.linetype then
		if g_manager:findMore("UILine",self._args._type) and 
			(self._args._type == GameConst.FIGHT_TYPE_5004 or 
				self._args.uiline.line_type == 32 or 
				self._args._type == GameConst.FIGHT_TYPE_2004 or
				self._args._type == GameConst.FIGHT_TYPE_19000) then
			self.uiline = g_manager:findMore("UILine",self._args._type)
	        self.uiline:setTempLineupduel(self.hole) 
	        self:close()
	    else
			local lineup = g_player.lineups[self._args.linetype][self._args.uiline.line_index]
			if self:ishasHero(lineup) then
				lineup = self._args.uiline.lineups[self._args.uiline.line_index]
			end
		    local reader = lineup_pb.MSG_LINEUP_SAVE_REQ()
		    reader.index = self._args.uiline.line_index - 1
		    reader.lineuptype = lineup.lineuptype
		    reader.formationid = lineup.formationid
		    reader.weaponid = lineup.weaponid
		    reader.heartenid = lineup.heartenid
		    reader.relieferid = lineup.relieferid
		    for i,v in ipairs(lineup.heroid) do
		        reader.heroid:append(v)
		    end
			for i,v in ipairs(self.hole) do
				reader.cards:append(v)
			end
			printLog(reader)
			NetWorkManager.sendMsg(msg_pb.MSGID_LINEUP_SAVE_REQ,reader)
			if self._args.linetype == 1 then
				-- NetWorkManager.sendMsg(msg_pb.MSGID_DUELDISK_LIST_REQ)
			end
		end
	else
		for i,v in ipairs(self.orihole) do
			if v ~= self.hole[i] then
				if v > 0 then
					local reader = card_pb.MSG_CARD_IDENTIFY_CARD_STRIP_REQ()
					reader.index = i
					reader.cardid = g_tab("TAB_DuelCard", v, 'Item')
					print('卸 index:', i, 'cardid:', v)
					NetWorkManager.sendMsg(msg_pb.MSGID_CARD_IDENTIFY_CARD_STRIP_REQ, reader)
					-- g_player.lineups[1][1].cards[reader.index] = 0
				end
			end
		end
		for i,v in ipairs(self.orihole) do
			if v ~= self.hole[i] then
				if self.hole[i] > 0 then
					local reader = card_pb.MSG_CARD_IDENTIFY_CARD_INLAY_REQ()
					reader.index = i
					reader.cardid = g_tab("TAB_DuelCard", self.hole[i], 'Item')
					print('装 index:', i, 'cardid:', self.hole[i])
					NetWorkManager.sendMsg(msg_pb.MSGID_CARD_IDENTIFY_CARD_INLAY_REQ, reader)
					-- g_player.lineups[1][1].cards[reader.index] = self.hole[i]
				end
			end
		end
		self:close()
	end
	
end

function UIDuelCardSkill:updateSkillItem()
	for i=1,4 do
		local Panel_cho_skill = g_seekWidgetByName(self.nodes.Panel_action, 'Panel_cho_skill_'..i)
		local Image_lock = g_seekWidgetByName(Panel_cho_skill, 'Image_lock')
		local Panel_item = g_seekWidgetByName(self.nodes.Panel_action, 'Panel_item_'..i)
		local Image_class = g_seekWidgetByName(Panel_item, 'Image_class')
		local Text_class_num = g_seekWidgetByName(Panel_item, 'Text_class_num')
		local Image_skill_name_bg = g_seekWidgetByName(Panel_item, 'Image_skill_name_bg')
		local Text_skill_name = g_seekWidgetByName(Panel_item, 'Text_skill_name')
		local Button_look = g_seekWidgetByName(Panel_item, 'Button_look')
		local children = Panel_item:getChildren()
		for j,k in ipairs(children) do
			if k:getName() == 'Image_class' then
			elseif k:getName() == 'Image_skill_name_bg' then
			elseif k:getName() == 'Button_look' then
			else
				k:removeFromParent()
			end
		end
		Panel_cho_skill.index = i
		Panel_item.id = 0
		Panel_item.index = i
		Image_class:hide()
		Image_skill_name_bg:hide()
		Button_look:hide()
		if DueldiskCache.dueldisk.breaklv >= g_tab('TAB_DueldiskHole', i, 'ClearGrade') then
			Image_lock:hide()
			if self.hole[i] and self.hole[i] > 0 then
				local card = g_tab("TAB_DuelCard", self.hole[i])
				for j,k in ipairs(card.u_Skill) do
					if k[1] == 1 then
						local skill = Skill:create({skillId = g_tab("TAB_Skill",k[2],"GroupID"),lv = g_tab("TAB_Skill",k[2],"Level"),isHide = true,isLock = 0})
						skill:settouchenabled(false)
						Panel_item:addChild(skill)
						Panel_item.id = self.hole[i]
						Text_class_num:setString(g_tab("TAB_Skill",k[2],"Level"))
						Image_class:show()
						Image_class:setZOrder(1)
						Text_skill_name:setString(g_tab("TAB_Skill",k[2],"s_Name"))
						Image_skill_name_bg:show()
						Image_skill_name_bg:setZOrder(1)
						Button_look:show()
						Button_look:setZOrder(1)
						self:addTouchEventListenerWithType(Button_look, function()
							g_openDlgWithName("UITipsSkill",DlgManager._tips,{g_tab("TAB_Skill",k[2],"GroupID"), g_tab("TAB_Skill",k[2],"Level"), 0})
						end)
					end
				end
			end
			Panel_item.canmove = true
		else
			Image_lock:show()
		end
		if not Panel_item.listener then
			Panel_item.listener = true
			Panel_item.posinits = cc.p(Panel_item:getPosition())
			print('add listener')
			Panel_item:addTouchEventListener(handler(self,self.chooseskill))
		end
		Panel_item:setPosition(Panel_item.posinits)
	end
end

function UIDuelCardSkill:chooseskill(sender,_type)
	print('_type', _type)
	if _type == TOUCH_EVENT_BEGAN then
		if not sender.canmove then
			return
		end
		if sender.id == 0 then
			return
		end
		sender:setZOrder(10)
		sender.moved = nil
		sender.initTouchPos = sender:getTouchBeganPosition()
		sender.initPos = cc.p(sender:getPosition())
	elseif _type == TOUCH_EVENT_MOVED then
		if not sender.canmove then
			return
		end
		if sender.id == 0 then
			return
		end
		sender.moved = true
		local touchPos = sender:getTouchMovePosition()
		if math.abs(touchPos.x - sender.initTouchPos.x) < 8 and math.abs(touchPos.y - sender.initTouchPos.y) < 8 then
			return
		end
		local movex = sender.initPos.x + (touchPos.x - sender.initTouchPos.x)
		local movey = sender.initPos.y + (touchPos.y - sender.initTouchPos.y)
		sender:setPosition(movex,movey)
		g_seekWidgetByName(sender, 'Image_skill_name_bg'):hide()
	elseif _type == TOUCH_EVENT_ENDED then
		if not sender.canmove then
			return
		end
		if sender.id == 0 then
			return
		end
		sender:setZOrder(0)
		g_seekWidgetByName(sender, 'Image_skill_name_bg'):show()
		if not sender.moved then
			if DueldiskCache.dueldisk.breaklv < g_tab('TAB_DueldiskHole', sender.index, 'ClearGrade') then
				g_openTips(string.format(g_getStrById(3364), g_tab('TAB_DueldiskHole', sender.index, 'ClearGrade')))
			elseif sender.id == 0 then
				g_showTipsById(3368)
			else
				self.hole[sender.index] = 0
				self:updateSkillItem()
				self:refItemSelect()
			end
		else
			sender:setZOrder(0)
			local ischange
			for i=1,4 do
				if DueldiskCache.dueldisk.breaklv >= g_tab('TAB_DueldiskHole', i, 'ClearGrade') then
					local Panel_item = g_seekWidgetByName(self.nodes.Panel_action, 'Panel_item_'..i)
					local ret = cc.rect(Panel_item:getPositionX(), Panel_item:getPositionY(), Panel_item:getContentSize().width, Panel_item:getContentSize().height)
					if sender.index ~= Panel_item.index and cc.rectContainsPoint(ret,cc.p(sender:getPositionX() + sender:getContentSize().width / 2, sender:getPositionY() + sender:getContentSize().height / 2)) then
						local ex1 = self.hole[sender.index]
						local ex2 = self.hole[Panel_item.index]
						self.hole[Panel_item.index] = ex1
						self.hole[sender.index] = ex2
						self:updateSkillItem()
						self:refItemSelect()
						ischange = true
						break
					end
				end
			end
			if not ischange then
				sender:setPosition(sender.initPos)
			end
		end
	elseif _type == TOUCH_EVENT_CANCELED then
		if not sender.canmove then
			return
		end
		if sender.id == 0 then
			return
		end
		sender:setZOrder(0)
		sender:setPosition(sender.initPos)
		g_seekWidgetByName(sender, 'Image_skill_name_bg'):show()
	end
end

function UIDuelCardSkill:choosecard(item)
	dump(self.hole)
	if table.indexOf(self.hole, g_tab('TAB_Item', item.data.configid, 'CardId')) then
		for i,v in ipairs(self.hole) do
			if v ==  g_tab('TAB_Item', item.data.configid, 'CardId') then
				self.hole[i] = 0
				break
			end
		end
		for i,cell in ipairs(self.nodes.ListView_cards.cells) do
			if cell and cell ~= "nil" then
				self:updateItem(cell)
			end
		end
		self:updateSkillItem()
	else
		local sametype
		local mytype = g_tab('TAB_DuelCard', g_tab('TAB_Item', item.data.configid, 'CardId'), 'Type')
		for i,v in ipairs(self.hole) do
			if v > 0 and g_tab('TAB_DuelCard', v, 'Type') == mytype then
				sametype = true
			end 
		end
		if sametype then
			return g_showTipsById(3418)
		end
		local insert
		for i,v in ipairs(self.hole) do
			if v == 0 and DueldiskCache.dueldisk.breaklv >= g_tab('TAB_DueldiskHole', i, 'ClearGrade') then
				self.hole[i] =  g_tab('TAB_Item', item.data.configid, 'CardId')
				insert = true
				break
			end
		end
		if insert then
			for i,cell in ipairs(self.nodes.ListView_cards.cells) do
				if cell and cell ~= "nil" then
					self:updateItem(cell)
				end
			end
			self:updateSkillItem()
		else
			g_showTipsById(3407)
		end
	end
	
end

return UIDuelCardSkill