local UIMyHeroSkin = class('UIMyHeroSkin', UIBase)

function UIMyHeroSkin:onInit()
	self.csbPath = 'res/ccs/UIMyHeroSkin.csb'
	self:createNode()
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_113.png",self)
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.closeUI))
	self:addTouchEventListenerWithType(self.nodes.Button_get, handler(self, self.touchHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_dec_center, handler(self, self.touchHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_decom, handler(self, self.touchHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_lv_up, handler(self, self.touchHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_use_center, handler(self, self.touchHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_change, handler(self, self.touchHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_change_center, handler(self, self.touchHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_chake, handler(self, self.touchHandler))
	self:addTouchEventListenerWithType(self.nodes.Text_max, handler(self, self.touchHandler))
	self:addTouchEventListenerWithType(self.nodes.CheckBox_noshow, handler(self, self.touchHandler))
	self.heroData = self._args.heroData
	print('self.heroData.skinid = ', self.heroData.skinid)
	if GameUserDefault.getString('skinup_appoint_'..g_player.id) == 'true' then
		self.nodes.CheckBox_noshow:setSelected(true)
	else
		self.nodes.CheckBox_noshow:setSelected(false)
	end
	self:drawSkinlist()
	self:selectIndex()
end

function UIMyHeroSkin:drawSkinlist()
	self.skinDatas = {}
	self.nodes.ListView_skin:removeAllChildren()
	local Skintype = {}
	for i,v in ipairs(g_tabSrc('TAB_Skin')) do
		if v.HeroId == self.heroData.configid then
			local heroSkin = SkinCache.getSkinsByHeroid(self.heroData.configid, v.SkinType)
			local putSkin = g_tab('TAB_Skin', self.heroData.skinid)
			if putSkin and not table.indexOf(Skintype, putSkin.SkinType) then --已使用
				local skin = table.clone(putSkin)
				skin.data = SkinCache.getSkinByConfigid(self.heroData.skinid)
				table.insert(self.skinDatas, skin)
				table.insert(Skintype, putSkin.SkinType)
			end
			if heroSkin and not table.indexOf(Skintype, v.SkinType) then --已激活该类型
				local skin = table.clone(g_tab('TAB_Skin', heroSkin.configid))
				skin.data = heroSkin
				table.insert(self.skinDatas, skin)
				table.insert(Skintype, v.SkinType)
			end
			if v.EffTime < 0 and not table.indexOf(Skintype, v.SkinType) then --不显示该类型限时的
				local skin = table.clone(v)
				skin.data = nil
				table.insert(self.skinDatas, skin)
				table.insert(Skintype, v.SkinType)
			end
		end
	end
	table.sort(self.skinDatas,function ( a,b )
		return a.id <b.id
	end)
	local Origin = {}
	Origin = table.clone(self.skinDatas[1])
	Origin.origin = true
	table.insert(self.skinDatas, 1, Origin)
	for i,v in ipairs(self.skinDatas) do
		local Panel_show = self.nodes.Panel_show:clone()
		local Panel_item = g_seekWidgetByName(Panel_show, 'Panel_item')
		local Icon 
		if v.origin then
			Icon = G_ItemAll:icon({configid = v.HeroId})
		else
			Icon = G_ItemAll:icon({configid = v.HeroId, netData = {skinid = v.id}}) --皮肤图
		end
		Panel_item:addChild(Icon)
		Panel_show.data = v
		Panel_show.index = i
		if not v.data then
			if v.origin then
			else
				for i,child in pairs(Icon.nodes) do
					g_gray(child)
				end
			end
		end
		self.nodes.ListView_skin:pushBackCustomItem(Panel_show)
		self:addTouchEventListenerWithType(Panel_show, handler(self, self.chooseItem))
	end
end

function UIMyHeroSkin:selectIndex(index)
	if index then
		index = index
	else
		local hasSkin = nil
		for i,v in ipairs(self.skinDatas) do
			if v.data then
				hasSkin = v
				index = i
			end
		end
		if self.heroData.skinid and self.heroData.skinid > 0 then
			for i,v in ipairs(self.nodes.ListView_skin:getItems()) do
				if v.data.id == self.heroData.skinid and not v.data.origin then
					index = i
					break
				end
			end
		elseif hasSkin then
			index = index
		else
			index = 2
		end
	end
	print('selectIndex = ', index)
	self:chooseItem(self.nodes.ListView_skin:getItems()[index])
end

function UIMyHeroSkin:chooseItem(sender)
	local Skin = sender.data
	self.index = sender.index
	self.Skin = Skin
	self.nodes.Panel_skin:removeAllChildren()
	for i,v in ipairs(self.nodes.ListView_skin:getItems()) do
		if v == sender then
			g_seekWidgetByName(v, 'Panel_choice_effect'):show()
		else
			g_seekWidgetByName(v, 'Panel_choice_effect'):hide()
		end
	end
	local modelId = LocalData.getHeroBaseInfo(self.heroData.configid, self.heroData.star).RoleShapesID
	if not self.Skin.origin then
		modelId = modelId..Skin.s_ModelId
	end
	local GameEffect = GameEffect.createEffect(self,0, modelId, nil, nil, false, true)
   	GameEffect:setScale(0.8)
   	GameEffect:setPosition(self.nodes.Panel_skin:getContentSize().width / 2, 0)
   	GameEffect:addTo(self.nodes.Panel_skin)
   	GameEffect:setAnimation(0, 'holdon', true)
	if self.Skin.origin then
		self.nodes.Text_skin_name:setString(g_tab("TAB_Hero", self.Skin.HeroId, 's_Name'))
		self.nodes.Text_no:show()
		self.nodes.Text_time:hide()
		self.nodes.Text_time_sec:hide()
		self.nodes.Text_attribute:hide()
		self.nodes.Text_skin_lv:hide()
		for i=1,4 do
			self.nodes['Image_attr_bg_'..i]:hide()
		end
		self.nodes.Button_get:hide()
		self.nodes.Button_dec_center:hide()
		self.nodes.Button_decom:hide()
		self.nodes.Button_lv_up:hide()
		self.nodes.Button_change:hide()
		self.nodes.Button_use_center:hide()
		self.nodes.Button_change_center:show()
		self.nodes.Image_fragment_bg:hide()
		self.nodes.CheckBox_noshow:hide()
		self.nodes.Button_chake:hide()
	else
		self.nodes.Text_skin_name:setString(Skin.s_Name)
		self.nodes.Text_skin_lv:hide()
		self.nodes.Text_no:hide()
		self.nodes.Text_time:show()
		self.nodes.Text_time_sec:show()
		self.nodes.Text_attribute:show()
		self.nodes.Button_get:hide()
		self.nodes.Button_dec_center:hide()
		self.nodes.Button_decom:hide()
		self.nodes.Button_lv_up:hide()
		self.nodes.Button_change:hide()
		self.nodes.Button_use_center:hide()
		self.nodes.Button_change_center:hide()
		self.nodes.Image_fragment_bg:hide()
		self.nodes.CheckBox_noshow:hide()
		local nextSkin = nil
		local maxSkin = nil
		for i,v in ipairs(g_tabSrc('TAB_Skin')) do
			if v.HeroId == self.heroData.configid then
				if v.Level == self.Skin.Level + 1 then
					nextSkin = v
				end
				if not maxSkin then
					maxSkin = v
				elseif v.Level > maxSkin.Level then
					maxSkin = v
				end
			end
		end
		if Skin.data and Skin.EffTime > 0 then --满级预览入口
			self.nodes.Button_chake:hide()
		else
			self.nodes.Button_chake:show()
		end
		self.nodes.Text_skin_lv:setString(string.format(g_getStrById(1931), self.Skin.Level, maxSkin.Level))
		if Skin.data then --已获取
			if Skin.data.exist_time == 0 then
				self.nodes.Text_time:setString(g_getStrById(1859))
				self.nodes.Text_time_sec:setString(g_getStrById(1920))
				self.nodes.Text_time_sec:setColor(g_convertColor('#4B494C'))
			else
				local str,senconds = g_getTimeLoadString(Skin.data.start_time + Skin.data.exist_time)
				self.nodes.Text_time:setString(g_getStrById(1859))
				self.nodes.Text_time_sec:setString(str)
				self.nodes.Text_time_sec:setColor(g_convertColor('#19CA1C'))
			end
			if Skin.EffTime > 0 then --限时
				self.nodes.Button_decom:setBright(false)
				self.nodes.Button_lv_up:setBright(false)
			else
				self.nodes.Button_decom:setBright(true)
				self.nodes.Button_lv_up:setBright(true)
			end
			if self.heroData.skinid == Skin.id then --已穿戴
				if not nextSkin then
					self.nodes.Button_dec_center:show()
				else
					self.nodes.Button_decom:show()
					self.nodes.Button_lv_up:show()
				end
			else
				self.nodes.Button_decom:show()
				self.nodes.Button_change:show()
			end
			if self.nodes.Button_lv_up:isBright() then --限时不可升级不显示
				self.nodes.Text_skin_lv:show()
			end
			dump(Skin)
			
			local u_Cost = {}
			if #Skin.u_Cost[1] > 0 then
				if GameUserDefault.getString('skinup_appoint_'..g_player.id) == 'true' then
					u_Cost = Skin.u_Cost[2]
				else
					u_Cost = Skin.u_Cost[1]
				end
			end
			if #u_Cost > 0 and self.heroData.skinid == Skin.id and Skin.EffTime < 0 then
				g_loadTextureByCode(self.nodes.Image_fragment, 'res/icon/Item/item_'..g_tab("TAB_Item", u_Cost[1], 'Icon')..'.png',self)
				self.nodes.Text_fragment:setString(string.format(g_getStrById(1264), g_getBigNumString(ItemCache.getItemCount(u_Cost[1])), g_getBigNumString(u_Cost[2])))
				self.nodes.Text_fragment:setColor(cc.c3b(0,255,0))
				if ItemCache.getItemCount(u_Cost[1]) < u_Cost[2] then
					self.nodes.Text_fragment:setColor(cc.c3b(255,0,0))
				end
				self.nodes.Image_fragment_bg:show()
				self.nodes.CheckBox_noshow:show()
			else
				self.nodes.Image_fragment_bg:hide()
				self.nodes.CheckBox_noshow:hide()
			end
			if #u_Cost > 0 then
				g_showItemTips(self.nodes.Image_fragment, {configid = u_Cost[1]})
			end
		else
			self.canuseItem = nil --虽未获取，但有道具可使用
			local everSkin = nil
			local limitSkin = nil
			for i,v in ipairs(ItemCache.itemInfo) do
				local itemdata = g_tab('TAB_Item', v.configid)
				if itemdata.ItemType == 2001 and #itemdata.u_SkinID > 0 and g_tab('TAB_Skin', itemdata.u_SkinID[1], 'HeroId') == Skin.HeroId and itemdata.u_SkinID[1] == Skin.id then
					if g_tab('TAB_Skin', itemdata.u_SkinID[1], 'EffTime') > 0 then
						limitSkin = v
					else
						everSkin = v
					end
				end
			end
			dump(everSkin)
			dump(Skin)

			if everSkin then
				self.canuseItem = everSkin
			elseif limitSkin then
				self.canuseItem = limitSkin
			end
			if self.canuseItem then
				self.nodes.Button_use_center:show()
			else
				self.nodes.Button_get:show()
			end
			self.nodes.Text_time:setString(g_getStrById(1859))
			self.nodes.Text_time_sec:setString(g_getStrById(1924))
			self.nodes.Text_time_sec:setColor(g_convertColor('#4B494C'))
		end
		for i=1,4 do
			local Image_attr_bg = self.nodes['Image_attr_bg_'..i]
			if i <= #self.Skin.u_Attribute then
				Image_attr_bg:show()
				g_loadTextureByCode(self.nodes['Image_attr_'..i],"res/icon/UIAttribute/attribute_"..g_tab("TAB_Attribute",self.Skin.u_Attribute[i][1],"Icon")..".png",self)
				if Skin.data and Skin.EffTime < 0 and nextSkin then
					if g_tab("TAB_Attribute",self.Skin.u_Attribute[i][1],"Percent") == 2 then
				        self.nodes['Text_attr_'..i]:setString(g_tab("TAB_Attribute",self.Skin.u_Attribute[i][1],"s_Describe").."+"..self.Skin.u_Attribute[i][2]/100 .."%")
				        if nextSkin.u_Attribute[i][2] - self.Skin.u_Attribute[i][2] > 0 then
				        	self.nodes['Text_puls_'..i]:setString("+"..(nextSkin.u_Attribute[i][2] / 100 - self.Skin.u_Attribute[i][2] / 100)..'%')
				        else
				        	self.nodes['Text_puls_'..i]:setString('')
				        end
				    else
				        self.nodes['Text_attr_'..i]:setString(g_tab("TAB_Attribute",self.Skin.u_Attribute[i][1],"s_Describe").."+"..self.Skin.u_Attribute[i][2])  
				        if nextSkin.u_Attribute[i][2] - self.Skin.u_Attribute[i][2] > 0 then  
				        	self.nodes['Text_puls_'..i]:setString("+"..(nextSkin.u_Attribute[i][2] - self.Skin.u_Attribute[i][2]))
				        else
				        	self.nodes['Text_puls_'..i]:setString('')
				        end
				    end
				else
				    if g_tab("TAB_Attribute",self.Skin.u_Attribute[i][1],"Percent") == 2 then
				        self.nodes['Text_attr_'..i]:setString(g_tab("TAB_Attribute",self.Skin.u_Attribute[i][1],"s_Describe").."+"..self.Skin.u_Attribute[i][2]/100 .."%")
				    else
				        self.nodes['Text_attr_'..i]:setString(g_tab("TAB_Attribute",self.Skin.u_Attribute[i][1],"s_Describe").."+"..self.Skin.u_Attribute[i][2])    
				    end
				    self.nodes['Text_puls_'..i]:setString('')
				end
			else
				Image_attr_bg:hide()
			end
		end
	end
end

function UIMyHeroSkin:touchHandler(sender)
	if sender == self.nodes.Button_get then
		local jump, open = g_checkCanJump(82)
		if jump then
			self:close()
			g_openUIBySouceType(82)
		end

	elseif sender == self.nodes.Button_decom or sender == self.nodes.Button_dec_center then --分解
		if not self.nodes.Button_decom:isBright() then
			g_showTipsById(1965)
		else
			local itemdata = nil
			for i,v in ipairs(g_tabSrc('TAB_Item')) do
				if v.ItemType == 2001 and #v.u_SkinID > 0 and v.u_SkinID[1] == self.Skin.id then
					itemdata = v
					break
				end
			end
			g_openDlgWithName("UISureAgain"):setData(string.format(g_getStrById(1932), g_tab("TAB_Item", self.Skin.u_Resolve[1], 's_Name'), self.Skin.u_Resolve[2]),function ()
				print('self.Skin.id', self.Skin.id)
				local reader = skin_pb.MSG_SKIN_RESOLVE_REQ()
				reader.configid = self.Skin.id
				NetWorkManager.sendMsg(msg_pb.MSGID_SKIN_RESOLVE_REQ, reader)
			end)
		end

	elseif sender == self.nodes.Button_lv_up then --升级
		if not self.nodes.Button_lv_up:isBright() then
			g_showTipsById(1966)
		else
			dump(self.Skin.u_Cost)
			local u_Cost = {}
			local choose = 1
			if #self.Skin.u_Cost[1] > 0 then
				if GameUserDefault.getString('skinup_appoint_'..g_player.id) == 'true' then
					u_Cost = self.Skin.u_Cost[2]
					choose = 2
				else
					u_Cost = self.Skin.u_Cost[1]
					choose = 1
				end
			end
			if ItemCache.getItemCount(u_Cost[1]) < u_Cost[2] then
				g_showItemNotEnough(u_Cost[1])
			else
				print(' self.Skin.id = ',  self.Skin.id)
				local reader = skin_pb.MSG_SKIN_UPLV_REQ()
				reader.configid = self.Skin.id
				reader.choose = choose
				NetWorkManager.sendMsg(msg_pb.MSGID_SKIN_UPLV_REQ, reader)
			end
		end

	elseif sender == self.nodes.Button_chake or sender == self.nodes.Text_max then --满级预览
		g_openDlgWithName('UIMyHeroSkinMax', nil, {Max = true, heroid = self.Skin.HeroId,skinid = self.Skin.id})

	elseif sender == self.nodes.Button_change then  --更换
		print('self.heroData.id = ', self.heroData.id, 'self.Skin.id = ', self.Skin.id, 'self.heroData.skinid = ', self.heroData.skinid)
		local reader = skin_pb.MSG_SKIN_CHANG_REQ()
		reader.heroid = self.heroData.configid
		reader.configid = self.Skin.id
		NetWorkManager.sendMsg(msg_pb.MSGID_SKIN_CHANG_REQ, reader)

	elseif sender == self.nodes.Button_use_center then --更换未显示已有的
		g_openDlgWithName('UIMyHeroSkinMax', nil, {configid = g_tab("TAB_Item",self.canuseItem.configid, 'u_SkinID')[1], id = self.canuseItem.id, use = true, heroid = self.heroData.id})
			
	elseif sender == self.nodes.Button_change_center then --卸下
		if self.heroData.skinid > 0 then
			local reader = skin_pb.MSG_SKIN_CHANG_REQ()
			reader.heroid = self.heroData.configid
			reader.configid = 0
			NetWorkManager.sendMsg(msg_pb.MSGID_SKIN_CHANG_REQ, reader)
		else
			g_showTipsById(2054)
		end

	elseif sender == self.nodes.CheckBox_noshow then --通用皮肤升级
		if GameUserDefault.getString('skinup_appoint_'..g_player.id) == 'true' then
			GameUserDefault.setString('skinup_appoint_'..g_player.id, '')
		else
			GameUserDefault.setString('skinup_appoint_'..g_player.id, 'true')
		end
		local u_Cost = {}
		if #self.Skin.u_Cost[1] > 0 then
			if GameUserDefault.getString('skinup_appoint_'..g_player.id) == 'true' then
				u_Cost = self.Skin.u_Cost[2]
			else
				u_Cost = self.Skin.u_Cost[1]
			end
		end
		g_loadTextureByCode(self.nodes.Image_fragment, 'res/icon/Item/item_'..g_tab("TAB_Item", u_Cost[1], 'Icon')..'.png',self)
		self.nodes.Text_fragment:setString(string.format(g_getStrById(1264), g_getBigNumString(ItemCache.getItemCount(u_Cost[1])), g_getBigNumString(u_Cost[2])))
		self.nodes.Text_fragment:setColor(cc.c3b(0,255,0))
		if ItemCache.getItemCount(u_Cost[1]) < u_Cost[2] then
			self.nodes.Text_fragment:setColor(cc.c3b(255,0,0))
		end
		g_showItemTips(self.nodes.Image_fragment, {configid = u_Cost[1]})
	end
end

function UIMyHeroSkin:onMessage(msgId, reader)
	if msgId == msg_pb.MSGID_SKIN_RESOLVE_RESP and reader.returncode == 0 then
		g_award(reader)
		NetWorkManager.sendMsg(msg_pb.MSGID_SKIN_LIST_REQ)
		
	elseif msgId == msg_pb.MSGID_SKIN_UPLV_RESP and reader.returncode == 0 then
		NetWorkManager.sendMsg(msg_pb.MSGID_SKIN_LIST_REQ)
		g_showTipsById(1659)

	elseif msgId == msg_pb.MSGID_SKIN_CHANG_RESP and reader.returncode == 0 then
		NetWorkManager.sendMsg(msg_pb.MSGID_SKIN_LIST_REQ)
		g_showTipsById(1969)

	elseif msgId == msg_pb.MSGID_SKIN_LIST_RESP and reader.returncode == 0 then
		self.heroData = HeroCache.getHeroInfo(self.heroData.id)
		self:drawSkinlist()
		self:selectIndex(self.index)
		-- self:showReddot()
	end
end

function UIMyHeroSkin:update()
	if self.Skin and self.Skin.data and self.Skin.data.exist_time < 0 then
		local str,senconds = g_getTimeLoadString(self.Skin.data.exist_time)
		self.nodes.Text_time_sec:setString(str)
	end
end

function UIMyHeroSkin:closeUI()
	self.nodes.Panel_skin:removeAllChildren()
	self:close()
end

return UIMyHeroSkin