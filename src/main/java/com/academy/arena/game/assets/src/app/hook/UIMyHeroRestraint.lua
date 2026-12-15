local UIMyHeroRestraint = class("UIMyHeroRestraint",UIBase)

function UIMyHeroRestraint:onInit()
	self.csbPath = "res/ccs/UIMyHeroRestraint.csb"
	self:createNode()
	self.raceTypes = self._args.raceTypes
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))

	g_seekWidgetByName(self._root,"Text_title_1")
	g_seekWidgetByName(self._root,"Text_title_2")
	g_seekWidgetByName(self._root,"Text_show_att")
	g_seekWidgetByName(self._root,"Text_type_name_1")
	g_seekWidgetByName(self._root,"Text_type_name_2")
	g_seekWidgetByName(self._root,"Text_type_name_3")
	g_seekWidgetByName(self._root,"Text_type_name_4")
	g_seekWidgetByName(self._root,"Text_type_name_5")
	
	self.Text_totalbonus = g_seekWidgetByName(self._root,"Text_totalbonus") -- 230
	self.ListView_activate_att = g_seekWidgetByName(self._root,"ListView_activate_att")
	self.Panel_activate_att = g_seekWidgetByName(self._root,"Panel_activate_att")
	self.Panel_type_att = g_seekWidgetByName(self._root,"Panel_type_att")

	self.activeTab = {}
	self.allActiveTab = {}
	for i,v in ipairs(g_tabSrc("TAB_ArrangmentAtt")) do
		local active = true
		for k,m in ipairs(v.u_RaceGroup) do
			local race = m[1]
			local num = m[2]
			local raceNum = self:getRaceNum(race)
			if raceNum >= num then

			else
				active = false
			end
		end
		if active then
			if v.Priority == 2 then
				self.activeTab = {}
			end
			table.insert( self.allActiveTab,v )
			self.activeTab[v.GroupId] = v
		end
	end
	if self.activeTab[6] then
		self.activeTab = {}
		self.activeTab[6] = g_tab("TAB_ArrangmentAtt",23)
	end

	self:initTabData()
	self:updateDraw()
	self:drawAllAddAttr()

end

function UIMyHeroRestraint:drawAllAddAttr( ... )
	local u_AttAdds = {}
	local isRohe = false
	for i,v in ipairs(self.allActiveTab) do
		if v.GroupId == 6 then
			isRohe = true
			break
		end
	end
	if isRohe then
		for i,v in pairs(self.allActiveTab) do
			if  v.GroupId == 6 then
				for k,m in ipairs(v.u_AttAdd) do
					if u_AttAdds[m[1]] then
						u_AttAdds[m[1]] = u_AttAdds[m[1]] + m[2]
					else
						u_AttAdds[m[1]] = m[2]
					end
				end
			end
		end
	else
		for i,v in pairs(self.allActiveTab) do
			for k,m in ipairs(v.u_AttAdd) do
				if u_AttAdds[m[1]] then
					u_AttAdds[m[1]] = u_AttAdds[m[1]] + m[2]
				else
					u_AttAdds[m[1]] = m[2]
				end
			end	
		end
	end
	
	local att = {}
	dump(u_AttAdds)
	for k,v in pairs(u_AttAdds) do
		local a = {}
		a[1] = k
		a[2] = v
		table.insert( att, a)
	end	
	-- if #att == 3 then
	-- 	local temp = table.clone(att[3])
	-- 	att[3] = table.clone(att[2])
	-- 	att[2] = temp
	-- end
	table.sort( att,function(a,b)
		return a[1] <b[1]
	end )
	dump(att)
	local str = ""
	for k,v in ipairs(att) do
		local s_Describe = g_tab("TAB_Attribute",v[1],"s_Describe")
		local Percent = g_tab("TAB_Attribute",v[1],"Percent")
		if Percent == 1 then
			str = str..s_Describe.."+"..v[2]
		else
			str = str..s_Describe.."+"..(v[2]/100).."%"
		end
		str = str..' '
	end
	self.Text_totalbonus:setString(g_getStrById(230)..str)
end

function UIMyHeroRestraint:updateDraw( ... )
	for i,v in ipairs(self.attDatas) do
		local Panel_activate_att = self.Panel_activate_att:clone()
		local Text_activate_name = g_seekWidgetByName(Panel_activate_att,"Text_activate_name")
		local Image_activate = g_seekWidgetByName(Panel_activate_att,"Image_activate")
		local Text_activate = g_seekWidgetByName(Panel_activate_att,"Text_activate")
		local Image_type_icon = g_seekWidgetByName(Panel_activate_att,"Image_type_icon")
		if v[1].GroupId == 7 then
			g_loadTextureByCode(Image_type_icon,"res/icon/Race/race_27.png",self)
		else
			g_loadTextureByCode(Image_type_icon,"res/icon/Race/race_".. v[1].GroupId..".png",self)
		end
		Text_activate_name:setString(v[1].s_Name)
		if v.isActive == 1 then
			Image_activate:show()
			g_disGray(Image_type_icon)
		else
			Image_activate:hide()
			g_gray(Image_type_icon)
		end
		local ListView_type_att = g_seekWidgetByName(Panel_activate_att,"ListView_type_att")
		for k,m in ipairs(v) do
			local Panel_type_att = self.Panel_type_att:clone()
			local Text_type_att = g_seekWidgetByName(Panel_type_att,"Text_type_att")
			-- if v[1].id == m.id and v.isActive == 1 then
				print("_______",m.id)
			local Text_type_att_1 = nil	
			local calWidth = 0
			if self:isActiveID(m.id)then
				Text_type_att_1,calWidth = g_createRichLabelByCopy(Text_type_att,m.s_AttShow)
			else
				Text_type_att_1,calWidth = g_createRichLabelByCopy(Text_type_att,m.s_AttShowLock)
			end
			local width = nil
			if string.find(FAXINGNAME,"obt") then
				width = math.min(Text_type_att:getContentSize().width + 270,calWidth)
			else
				width = math.min(Text_type_att:getContentSize().width,calWidth + 20)
			end
	        Text_type_att_1:setContentSize(width,0)
	        Text_type_att_1:ignoreContentAdaptWithSize(false)
	        Text_type_att_1:formatText()

			ListView_type_att:pushBackCustomItem(Panel_type_att)
			-- g_setLabelScale(Text_type_att)
		end
		if GAME_NAME == "xiyou" then
		else
			ListView_type_att:setPositionY(-(ListView_type_att:getContentSize().height - self.Panel_type_att:getContentSize().height * #v) / 2 + 7)
		end
		self.ListView_activate_att:pushBackCustomItem(Panel_activate_att)
	end
end

function UIMyHeroRestraint:isActiveID(id)
	for i,v in pairs(self.activeTab) do
		if v.id == id then
			return true
		end
	end
end

function UIMyHeroRestraint:initTabData( ... )
	self.attDatas = {}
	for i,v in ipairs(g_tabSrc("TAB_ArrangmentAtt")) do
		local activeshow = true
		if v.GroupId == 7 then
			activeshow = g_racetype_seven_open()
		end
		if activeshow then
			self.attDatas[v.GroupId] = self.attDatas[v.GroupId] or {}
			if self.activeTab[v.GroupId]  then
				self.attDatas[v.GroupId].isActive = 1
				self.attDatas[v.GroupId].index = i
			else
				self.attDatas[v.GroupId].isActive = 0
				self.attDatas[v.GroupId].index = i
			end
			table.insert(self.attDatas[v.GroupId],v)
		end
	end 
	table.sort(self.attDatas,function (a,b)
		if a.isActive == b.isActive then
			return a.index < b.index
		else
			return a.isActive > b.isActive
		end
	end)

end

function UIMyHeroRestraint:getRaceNum(race)
	local num = 0
	for i,v in ipairs(self.raceTypes) do
		if v == race then
			num = num +  1
		end
	end
	return num
end

return UIMyHeroRestraint