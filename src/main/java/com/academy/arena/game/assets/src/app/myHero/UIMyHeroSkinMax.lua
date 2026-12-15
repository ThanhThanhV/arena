local UIMyHeroSkinMax = class('UIMyHeroSkinMax', UIBase)

function UIMyHeroSkinMax:onInit()
	self.csbPath = 'res/ccs/UIMyHeroSkinMax.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.closeUI))
	self:addTouchEventListenerWithType(self.nodes.Button_get, handler(self, self.onget))
	if self._args.Max then
		if self._args.skinid then
			local Skin = g_tab('TAB_Skin', self._args.skinid)
			self.skinid = self._args.skinid

			for i,v in ipairs(g_tabSrc('TAB_Skin')) do
				if v.Level == 5 and self._args.heroid == v.HeroId and Skin.SkinType == v.SkinType then
					self.Skin = v
				end
			end
		else
			for i,v in ipairs(g_tabSrc('TAB_Skin')) do
				if v.HeroId == self._args.heroid then
					self.Skin = v
					self.skinid = v.id
				elseif self.Skin then
					break
				end
			end
		end
	else
		self.Skin = g_tab('TAB_Skin', self._args.configid)
		self.skinid = self._args.configid
	end
	for i=1,4 do
		local Image_attr_bg = self.nodes['Image_attr_bg_'..i]
		if i <= #self.Skin.u_Attribute then
			Image_attr_bg:show()
			g_loadTextureByCode(self.nodes['Image_attr_'..i],"res/icon/UIAttribute/attribute_"..g_tab("TAB_Attribute",self.Skin.u_Attribute[i][1],"Icon")..".png",self)
			self.nodes['Text_attr_'..i]:setString(g_tab("TAB_Attribute",self.Skin.u_Attribute[i][1],"s_Describe"))
		    if g_tab("TAB_Attribute",self.Skin.u_Attribute[i][1],"Percent") == 2 then
		        self.nodes['Text_attr_num_'..i]:setString("+"..self.Skin.u_Attribute[i][2]/100 .."%")
		    else
		        self.nodes['Text_attr_num_'..i]:setString("+"..self.Skin.u_Attribute[i][2])    
		    end
		else
			Image_attr_bg:hide()
		end
	end
	dump(self.Skin)
	if self._args.itemid then --皮肤道具tips，名称读物品名称
		self.nodes.Text_skin_name:setString(g_tab('TAB_Item', self._args.itemid, 's_Name'))
	elseif self._args.heroid then --皮肤满级预览界面，读皮肤名称，且在名称后加皮肤持续时间展示
		if self.Skin.EffTime < 0 then
			self.nodes.Text_skin_name:setString(self.Skin.s_Name..g_getStrById(2003))
		else
			self.nodes.Text_skin_name:setString(self.Skin.s_Name..string.format(g_getStrById(2005), math.ceil(self.Skin.EffTime / 24)))
		end
	elseif self._args.skinid then --分享界面打开的皮肤界面，读皮肤名称，且在名称后加皮肤持续时间展示
		if self.Skin.EffTime < 0 then
			self.nodes.Text_skin_name:setString(self.Skin.s_Name..g_getStrById(2003))
		else
			self.nodes.Text_skin_name:setString(self.Skin.s_Name..string.format(g_getStrById(2005), math.ceil(self.Skin.EffTime / 24)))
		end
	else
		self.nodes.Text_skin_name:setString(self.Skin.s_Name)
	end
	if FAXINGNAME == "xmttw" then
		local Text_rule , _ = g_createRichLabelByCopy(self.nodes.Text_attribute, '#C(#2B2B34)'..self.Skin.s_Des, nil, nil, 28, 1)
		Text_rule:setContentSize(self.nodes.Text_attribute:getContentSize().width,0)
	   	Text_rule:ignoreContentAdaptWithSize(false)
	else
		local Text_rule , _ = g_createRichLabelByCopy(self.nodes.Text_attribute, '#C(#2B2B34)'..self.Skin.s_Des, nil, nil, 28, 3)
		Text_rule:setContentSize(self.nodes.Text_attribute:getContentSize().width,0)
	   	Text_rule:ignoreContentAdaptWithSize(false)
	end
	local InitStar = g_tab("TAB_Hero", self.Skin.HeroId, 'InitialStar')
	local modelId = LocalData.getHeroBaseInfo(self.Skin.HeroId, InitStar).RoleShapesID..self.Skin.s_ModelId
	local GameEffect = GameEffect.createEffect(self,3, modelId, nil, nil, false, true)
   	GameEffect:setScale(0.8)
   	GameEffect:setPosition(self.nodes.Panel_skin:getContentSize().width / 2, 0)
   	GameEffect:addTo(self.nodes.Panel_skin)
   	GameEffect:setAnimation(1, 'holdon', true)
	if self._args.Max then --满级预览 分享查看
		self.nodes.Button_get:hide()
	else
		self.nodes.Button_get:show()
	end
end

function UIMyHeroSkinMax:onget()
	print('self._args.id = ', self._args.id)
	print('self.Skin.HeroId = ', self.Skin.HeroId)
	if self._args.use then -- 直接使用 更换未显示已有的
		local reader = item_pb.MSG_ITEM_SKIN_REQ()
		reader.itemid = self._args.id
		NetWorkManager.sendMsg(msg_pb.MSGID_ITEM_SKIN_REQ, reader)
		
		local reader = skin_pb.MSG_SKIN_CHANG_REQ()
		reader.heroid = HeroCache.getHeroInfo(self._args.heroid).configid
		reader.configid = self._args.configid
		NetWorkManager.sendMsg(msg_pb.MSGID_SKIN_CHANG_REQ, reader)
	else
		if HeroCache.getHeroInfoByConfigid(self.Skin.HeroId) then --背包使用
			local Skin = nil
			for i,v in ipairs(SkinCache.skinList) do
				if v.configid == self._args.configid then
					Skin = g_tab('TAB_Skin', v.configid)
					self.skinPuton = v
				end
			end
			if Skin and Skin.EffTime < 0 then
				local localdata = g_tab("TAB_Item", self._args.itemid)
				g_openDlgWithName("UISureAgain"):setData(string.format(g_getStrById(1967), g_tab("TAB_Item", localdata.u_SkinID[2], 's_Name'), localdata.u_SkinID[3]),function ()
					local reader = item_pb.MSG_ITEM_SKIN_REQ()
					reader.itemid = self._args.id
					NetWorkManager.sendMsg(msg_pb.MSGID_ITEM_SKIN_REQ, reader)
				end)
			else
				local reader = item_pb.MSG_ITEM_SKIN_REQ()
				reader.itemid = self._args.id
				NetWorkManager.sendMsg(msg_pb.MSGID_ITEM_SKIN_REQ, reader)
			end

			local reader = skin_pb.MSG_SKIN_CHANG_REQ() --背包的也直接穿戴
			reader.heroid = self.Skin.HeroId
			reader.configid = self._args.configid
			NetWorkManager.sendMsg(msg_pb.MSGID_SKIN_CHANG_REQ, reader)
		else
			g_showTipsById(1968)
		end
	end
end

function UIMyHeroSkinMax:onMessage(msgId, reader)
	if msgId == msg_pb.MSGID_ITEM_SKIN_RESP and reader.returncode == 0 then
		dump(reader.skinid)
		if #reader.award > 0 then
			g_award(reader)
		end
		if reader.skinid > 0 then
			if self.skinPuton then
				if g_tab('TAB_Skin', self.skinPuton.configid, 'EffTime') > 0 then
					g_openDlgWithName('UIMyHeroSkinGet', nil, {configid = reader.skinid})
				end
			else
				g_openDlgWithName('UIMyHeroSkinGet', nil, {configid = reader.skinid})
			end
		end
		NetWorkManager.sendMsg(msg_pb.MSGID_SKIN_LIST_REQ)
		self:closeUI()
	end
end

function UIMyHeroSkinMax:closeUI()
	self.nodes.Panel_skin:removeAllChildren()
	self:close()
end

return UIMyHeroSkinMax