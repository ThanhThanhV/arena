local UISupportEquipUp = class("UISupportEquipUp",UIBase)

function UISupportEquipUp:onInit()
	self.csbPath = 'res/ccs/UISupportEquipUp.csb'
	self:createNode()
	self.pos = self._args.pos
	self.power = self._args.power
	self.isShowLabel = self._args.isShowLabel
	dump(self.isShowLabel)
	g_seekWidgetByName(self._root,"Panel_touch", handler(self, self.close))
	self.Panel_att = {}
	for i=1,2 do
		local Panel_att = g_seekWidgetByName(self._root,"Panel_att_"..i)
		table.insert(self.Panel_att,Panel_att)
	end
	self:drawUI()
end

function UISupportEquipUp:drawUI()
	self.data = table.clone(HeartenCache.HeartenEquip)
	self.star = 0
	for i,v in ipairs(self.data) do
		if v.pos == self.pos then
			self.star = v.star or 0
			self.nodes.Panel_starup_effect:removeAllChildren()
			if v.star == 0 then
				local gameEffect = GameEffect.createEffect(self,4,183,nil,nil,false,false)
	            gameEffect:setPosition(self.nodes.Panel_starup_effect:getContentSize().width/2, self.nodes.Panel_starup_effect:getContentSize().height/2)
	            gameEffect:addTo(self.nodes.Panel_starup_effect)
	            gameEffect:setAnimation(0,'animation_1',false)
	            
			else
				local gameEffect = GameEffect.createEffect(self,4,230,nil,nil,false,false)
	            gameEffect:setPosition(self.nodes.Panel_starup_effect:getContentSize().width/2, self.nodes.Panel_starup_effect:getContentSize().height/2)
	            gameEffect:addTo(self.nodes.Panel_starup_effect)
	            gameEffect:setAnimation(0,'animation_1',false)
	            
			end
		end
	end
	for _i,_v in ipairs(g_tabSrc("TAB_HeartenEquipComp")) do
		if _v.Position == self.pos then
			if _v.Amount == self.star then
				self.nowData = _v
			elseif _v.Amount == math.min(self.star - 1,_v.Amount) then
				self.lastData = _v
			end
		end
	end
	self.nodes.Panel_equip:removeAllChildren()
	local nItem = G_ItemAll:icon({configid = self.nowData.ItemID,netData = {configid = self.nowData.ItemID,star = self.star}})
	self.nodes.Panel_equip:addChild(nItem)
	if  self.isShowLabel then
		self.nodes.Text_no_change:hide()
        self.nodes.Text_skill:show()
        dump(HeartenCache.calsuit())
        self.nodes.Text_skill:setString(g_tab("TAB_HeartenEquipSuite",HeartenCache.calsuit(),"s_Desc"))
    else
    	self.nodes.Text_no_change:show()
        self.nodes.Text_skill:hide()
	end
	self.nodes.Text_fight_now:setString(self.power)
	self.nodes.Text_fight_next:setString(g_player.fightpower)
	for i,v in ipairs(self.Panel_att) do
		local Image_att_icon = g_seekWidgetByName(v,"Image_att_icon")
		local Text_att = g_seekWidgetByName(v,"Text_att")
		local Text_att_now = g_seekWidgetByName(v,"Text_att_now")
		local Text_att_next = g_seekWidgetByName(v,"Text_att_next")
		if #self.nowData.u_Attributes > 0 and self.nowData.u_Attributes[i] and #self.nowData.u_Attributes[i] > 0  then
			dump(self.nowData.u_Attributes[i][1])
			local att = g_tab('TAB_Attribute', self.nowData.u_Attributes[i][1])
			g_loadTextureByCode(Image_att_icon,"res/icon/UIAttribute/attribute_"..att.Icon..".png",self)
			local attstr = ""
			if att.Percent == 1 then
				attstr = self.nowData.u_Attributes[i][2]
			else
				attstr = (self.nowData.u_Attributes[i][2]/100)..'%'
			end
			Text_att:setString(att.s_Describe)
			Text_att_next:setString(attstr)
			if self.lastData and #self.lastData.u_Attributes > 0 and self.lastData.u_Attributes[i] and #self.lastData.u_Attributes[i] > 0 then
				
				local nextatt = g_tab('TAB_Attribute', self.lastData.u_Attributes[i][1])
				local nextattstr = ""
				if nextatt.Percent == 1 then
					nextattstr = self.lastData.u_Attributes[i][2]
				else
					nextattstr = (self.lastData.u_Attributes[i][2]/100)..'%'
				end
				if nextattstr == "" then
					Text_att_now:setString(0)
				else
					Text_att_now:setString(nextattstr)
				end
			else
				Text_att_now:setString(0)
			end
		else
			v:hide()
		end
	end
end

return UISupportEquipUp