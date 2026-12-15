local UIDuelCardChoose = class('UIDuelCardChoose', UIBase)

function UIDuelCardChoose:onInit()
	self.csbPath = "res/ccs/UIDuelCardChoose.csb"
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_choose, handler(self, self.chooseCard))
	self.cards = {}
	self.hole = table.clone(DueldiskCache.dueldisk.hole)
	self.putonCardid = 0
	if DueldiskCache.dueldisk.hole[self._args.index] > 0 then
		self.putonCardid = g_tab("TAB_DuelCard", DueldiskCache.dueldisk.hole[self._args.index], 'Item')
	end
	-- for i,v in ipairs(ItemCache.getItemAllInfo()) do
	-- 	local data = g_tab("TAB_Item",v.configid)
	-- 	if data.ButtonType == 5 then
	-- 		if v.heroid ~=0 and v.configid ~= self.putonCardid then
	-- 		else
	-- 			if self:isMAx(v) then
	-- 				table.insert(self.cards, v)
	-- 			end
	-- 		end
	-- 	end
	-- end	

	for i,v in ipairs(g_tabSrc("TAB_DuelCard")) do
		local itemid = self:getMax(v.id)
		local iteminfo = ItemCache.getItemInfo(itemid)
		if itemid ~= 0 and iteminfo and self:isNotHave(itemid) and iteminfo.configid ~= self.putonCardid then
			table.insert(self.cards,iteminfo)
		end
	end
	dump(self.cards)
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
	self.nowCardid = 0
	if self.putonCardid > 0 then
		self.nowCardid = self.putonCardid 
	elseif #self.cards > 0 then
		self.nowCardid = self.cards[1].configid
	end
	print('self.putonCardid', self.putonCardid)
	print('self.nowCardid', self.nowCardid)
	-- dump(self.cards)
	if #self.cards == 0 then
		self.nodes.Image_no_list:show()
	else
		self.nodes.Image_no_list:hide()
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
	end
end

function UIDuelCardChoose:getMax(cardId)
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

function UIDuelCardChoose:isNotHave(itemid)
	for i,v in ipairs(self.cards) do
		if v.id == itemid then
			return false
		end
	end
	local iteminfo = ItemCache.getItemInfo(itemid)
	for i,v in ipairs(DueldiskCache.dueldisk.hole) do
		print("==========",g_tab("TAB_Item",iteminfo.configid,"CardId") , v)
		if v ~= 0 and g_tab("TAB_Item",iteminfo.configid,"CardId") == v then
			return false
		end
	end

	return true
end

function UIDuelCardChoose:updateItem(item)
	local Panel_item = g_seekWidgetByName(item, 'Panel_item')
	local GItewm = G_ItemAll:icon({configid = item.data.configid, netData = item.data})
	item.gitem = GItewm
	item.gitem:setCountStr('')
	Panel_item:addChild(GItewm)
	Panel_item:setTouchEnabled(false)
	local Text_card_name = g_seekWidgetByName(item, 'Text_card_name')
	local localdata = g_tab("TAB_Item",item.data.configid)
	Text_card_name:setString(localdata.s_Name)
	g_setLabelScale(Text_card_name, true)
	Text_card_name:setColor(g_getColor(localdata.Quality))
	if self.nowCardid == item.data.configid then
		GItewm:setSelect(true)
		self:setCardSelected(item)
	else
		GItewm:setSelect(false)
	end
	item:onTouch(function(event)
		if event.name == "began" then
    		if not self.touchTime then
    			self.touchTarget = event.target
    			self.touchTime = g_now_time()
    		end
			AudioUtils.playButtonEffect()
    	elseif event.name == "cancelled" then
    		self.touchTime = nil
    	elseif event.name == "ended" then
    		self.touchTime = nil
    		if g_manager:find('UITipsDuelCard') then
    		else
				self:setCardSelected(event.target)
			end
    	end
	end)
end

function UIDuelCardChoose:update()
	if self.touchTime and g_now_time() - self.touchTime > 1 then
		self.touchTime = nil
		g_openDlgWithName("UITipsDuelCard",DlgManager._tips, {data = {configid = self.touchTarget.data.configid}, hidetabs = true})
	end
end

function UIDuelCardChoose:chooseCard(sended)
	print('self.nowCardid', self.nowCardid)
	print('self.putonCardid', self.putonCardid)
	if self.nowCardid == 0 then
		if self.putonCardid == 0 then
			g_showTipsById(3367)
		else
			local reader = card_pb.MSG_CARD_IDENTIFY_CARD_STRIP_REQ()
			print('卸下 self._args.index', self._args.index)
			reader.index = self._args.index
			print('self.putonCardid', self.putonCardid)
			reader.cardid = self.putonCardid
			NetWorkManager.sendMsg(msg_pb.MSGID_CARD_IDENTIFY_CARD_STRIP_REQ, reader)
			-- g_player.lineups[1][1].cards[self._args.index] = 0
			self:close()
		end
	else
		local sametype
		local mytype = g_tab('TAB_DuelCard', g_tab('TAB_Item', self.nowCardid, 'CardId'), 'Type')
		for i,v in ipairs(DueldiskCache.dueldisk.hole) do
			if v > 0 and i ~= self._args.index and g_tab('TAB_DuelCard', v, 'Type') == mytype then
				sametype = true
			end 
		end
		if sametype then
			g_showTipsById(3418)
		else
			if DueldiskCache.dueldisk.hole[self._args.index] > 0 then
				local reader = card_pb.MSG_CARD_IDENTIFY_CARD_STRIP_REQ()
				print('卸下 hole[self._args.index]', self._args.index)
				reader.index = self._args.index
				reader.cardid = g_tab('TAB_DuelCard', DueldiskCache.dueldisk.hole[self._args.index], 'Item')
				NetWorkManager.sendMsg(msg_pb.MSGID_CARD_IDENTIFY_CARD_STRIP_REQ, reader)
			end
			local reader = card_pb.MSG_CARD_IDENTIFY_CARD_INLAY_REQ()
			print('镶嵌 self._args.index', self._args.index)
			reader.index = self._args.index
			print('self.nowCardid', self.nowCardid)
			reader.cardid = self.nowCardid
			NetWorkManager.sendMsg(msg_pb.MSGID_CARD_IDENTIFY_CARD_INLAY_REQ, reader)
			-- g_player.lineups[1][1].cards[self._args.index] = g_tab('TAB_Item', self.nowCardid, 'CardId')
			self:close()
		end
	end
end

function UIDuelCardChoose:setCardSelected(item)
	dump(item.data)
	if self.selectitem then
		if self.selectitem.gitem then
			self.selectitem.gitem:setSelect(false)
		end
	end
	if self.selectitem == item then
		self.selectitem = nil
		self.nowCardid = 0
	else
		self.nowCardid = item.data.configid
		self.selectitem = item
		self.selectitem.gitem:setSelect(true)
	end
	self.nodes.ListView_choose:removeAllChildren()
	if self.selectitem then
		self.nodes.Text_no:hide()
		self.nodes.ListView_choose:removeAllChildren()
		local u_Skill = g_tab('TAB_DuelCard', g_tab('TAB_Item', item.data.configid, 'CardId'), 'u_Skill')
		for i,v in ipairs(u_Skill) do
			if i ~= 1 then
				return
			end	-- 翀哥说只显示一个 主动技能
			local Panel_choose = self.nodes.Panel_choose:clone()
			local Panel_card = self.nodes.Panel_card:clone()
			local _Panel_item = g_seekWidgetByName(Panel_card, 'Panel_item')
			_Panel_item:addChild(G_ItemAll:icon({configid = item.data.configid}))
			local _Text_card_name = g_seekWidgetByName(Panel_card, 'Text_card_name')
			_Text_card_name:setString(g_tab('TAB_Item', item.data.configid, 's_Name'))
			g_setLabelScale(_Text_card_name, true)
			local Panel_choose_item = g_seekWidgetByName(Panel_choose, "Panel_choose_item")
			Panel_choose_item:addChild(Panel_card)
			Panel_card:setPosition(cc.p(Panel_choose_item:getContentSize().width/2, Panel_choose_item:getContentSize().height))
			local Panel_skill = g_seekWidgetByName(Panel_choose, "Panel_skill")
			local localskill = g_tab("TAB_Skill",v[2])
			Panel_skill:addChild(Skill:create({skillId = localskill.GroupID,lv = 1,isHide = true,isLock = 0,quality = g_tab('TAB_Item', item.data.configid, 'Quality')}))
			local Text_name_level = g_seekWidgetByName(Panel_choose, "Text_name_level")
			Text_name_level:setString(localskill.s_Name.." Lv ".. localskill.Level)
			local Text_type_name = g_seekWidgetByName(Panel_choose, "Text_type_name")
			Text_type_name:setString(g_getStrById(localskill.SkillType + 336))
			local ListView_text = g_seekWidgetByName(Panel_choose, "ListView_text")
			local Panel_text = self.nodes.Panel_text:clone()
			local Text_des = g_seekWidgetByName(Panel_text, 'Text_des')
			Text_des:setString(localskill.s_Describe)
	        Text_des:getVirtualRenderer():setMaxLineWidth(Text_des:getContentSize().width)
	        Text_des:ignoreContentAdaptWithSize(true)
	        Panel_text:setContentSize(Panel_text:getContentSize().width,Text_des:getContentSize().height+5) 
			ListView_text:pushBackCustomItem(Panel_text)
			self.nodes.ListView_choose:pushBackCustomItem(Panel_choose)
		end
		self.nodes.Text_type:show()
	else
		self.nodes.Text_no:show()
	end
end

return UIDuelCardChoose
