local UISureAgainCost = class('UISureAgainCost', UIBase)

function UISureAgainCost:onInit()
	self.csbPath = 'res/ccs/UISureAgainCost.csb'
	self:createNode()
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_4.png",self)
	self:addTouchEventListenerWithType(self.nodes.Button_Sure, handler(self, self.sureFunc))
	self:addTouchEventListenerWithType(self.nodes.Button_Close, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self.nodes.Text_need:hide()
	if self._args.from == 'UIResonance' then
		dump(self._args)
		if 	self._args.func  then
			if self._args._type and self._args._type == 2 then
				g_createRichLabelByCopy(self.nodes.Text_tips, string.format(g_getStrById(4168), self._args.u_ClearKey[1], self._args.u_ClearKey[2]))
			else	
				g_createRichLabelByCopy(self.nodes.Text_tips, string.format(g_getStrById(1404), self._args.u_ClearKey[1], self._args.u_ClearKey[2],self._args.index))
			end	
		else
			g_createRichLabelByCopy(self.nodes.Text_tips, string.format(g_getStrById(1404), self._args.u_ClearKey[1], self._args.u_ClearKey[2], self._args.index))
		end	
		if self._args.OpenLv and self._args.OpenLv > g_player.lv then
			self.nodes.Button_Close:hide()
			self.nodes.Button_Sure:hide()
			self.nodes.Text_need:show()
			self.nodes.Text_need:setString(string.format(g_getStrById(4393),self._args.OpenLv))
		end
	elseif self._args.from == 'UIForceMain' then
		local tipsStr = "";
		dump(self._args.u_ClearKey)
		tipsStr = string.format(g_getStrById(4709),g_tab("TAB_Item", self._args.u_ClearKey[1],"s_Name"), self._args.u_ClearKey[2])
		self:delayFunc(function()
			if self.nodes.Text_tips then
				-- self.nodes.Text_tips:setString(tipsStr)
				g_createRichLabelByCopy(self.nodes.Text_tips, tipsStr)
			end
		end)
	end
	self.nodes.Text_have_num:setString(g_getBigNumString(ItemCache.getItemCount(self._args.u_ClearKey[1])))
	if ItemCache.getItemCount(self._args.u_ClearKey[1]) < self._args.u_ClearKey[2] then
        self.nodes.Text_have_num:setColor(cc.c3b(255, 0, 0))
    else
        self.nodes.Text_have_num:setColor(cc.c3b(255, 255, 255))
    end
	g_showItemTips(self.nodes.Image_26,{configid = self._args.u_ClearKey[1]})
	g_loadTextureByCode(self.nodes.Image_26, 'res/icon/Item/item_'..g_tab('TAB_Item', self._args.u_ClearKey[1], 'Icon')..'.png',self)
end

function UISureAgainCost:sureFunc(sender)
	if self._args.from == 'UIResonance' then
		if self._args.func then
			self._args.func()
			self:close()
			return
		end	
		if ItemCache.getItemCount(self._args.u_ClearKey[1]) < self._args.u_ClearKey[2] then
			if g_is_ios_check then
			else
				g_openDlgWithName("UIGetAway", nil, {self._args.u_ClearKey[1]})
			end
			self:close()
		else

			local reader = resonate_pb.MSG_RESONATE_GRID_REQ()
			reader.configid = self._args.index
			-- print('self._args.index', self._args.index)
			NetWorkManager.sendMsg(msg_pb.MSGID_RESONATE_GRID_REQ, reader)
			self:close()
		end
	elseif self._args.from == 'UIForceMain' then
		if ItemCache.getItemCount(self._args.u_ClearKey[1]) < self._args.u_ClearKey[2] then
			if g_is_ios_check then
			else
				g_openDlgWithName("UIGetAway", nil, {self._args.u_ClearKey[1]})
			end
			self:close()
		else

			local reader = orbment_pb.MSG_ORBMENT_GRIDOPEN_REQ()
			reader.configid = self._args.data.id
			reader.index = self._args.pos
			NetWorkManager.sendMsg(msg_pb.MSGID_ORBMENT_GRIDOPEN_REQ, reader)
			self:close()
		end	
	end
end

return UISureAgainCost