local UIAidProjectWin = class("UIAidProjectWin",UIBase)

function UIAidProjectWin:onInit()
	self.csbPath = "res/ccs/UIAidProjectWin.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.heroData = self._args.heroData
	
	self.Panel_win_effect = g_seekWidgetByName(self._root,"Panel_win_effect")
	local effect = GameEffect.createEffect(self,4,183,nil,nil,false,false)
    effect:addTo(self.Panel_win_effect)
	effect:setPosition(self.Panel_win_effect:getContentSize().width/2,self.Panel_win_effect:getContentSize().height/2)
	effect:setAnimation(0,"animation_1",false)
    -- AudioUtils.playEffect("win") 
    self.attData = {}
    self.grows = {}

    if self.heroData.starid >14 then
    	self.nodes.Image_ne:show()
    	self.nodes.Image_po:hide()
    else
    	self.nodes.Image_ne:hide()
    	self.nodes.Image_po:show()
    end	
    for i = 1,3 do 
    	local Text_grow = g_seekWidgetByName(self._root,"Text_grow_"..i)
    	-- g_seekWidgetByName(Text_grow,"Text_num"):hide()
    	table.insert(self.grows,Text_grow)
    end
    self:drawUI()
end

function UIAidProjectWin:drawUI()
	local data = {}
	 for i,v in ipairs(g_tabSrc("TAB_AidProject")) do
    	if v.GroupId == g_tab("TAB_Hero",self.heroData.configid,"AidProject") then

    		if v.StarId == self.heroData.starid - 1 then
    			data.preEvangelionRate = v.EvangelionRate
    		end
    		if v.StarId == self.heroData.starid then
    			dump(v.u_Attribute)
    			data.curEvangelionRate = v.EvangelionRate
    			self.curatt = v.u_Attribute

    		end
    		if v.StarId < self.heroData.starid then
    			self:computAttr(v.u_Attribute)
    		end
    	end
    end
    dump(data.preEvangelionRate)
    dump(data.curEvangelionRate)

   
	-- self.grows[1]:setString(string.format(g_getStrById(3319),data.preEvangelionRate or 0,data.curEvangelionRate) )
	dump(self.grows[1])
	g_createRichLabelByCopy(self.grows[1],string.format(g_getStrById(3319),(data.preEvangelionRate or 0).."%",(data.curEvangelionRate or 0).."%"),OUTLINE_FLAG)
	dump(self.curatt)
	dump(self.attData)
	for i,v in ipairs(self.curatt) do
		local att = g_tab("TAB_Attribute",v[1])
		local value = 0
		if att.Percent == 1 then
			if v[1] == 22 then
				-- value = v[2] * (self:getElevateStar().RacialLifeMultiple / 10000) * self.heroData.lv * (self:getBreakThrough().LifeMultiple / 10000)
				value = v[2]
			elseif v[1] == 23 then
				-- value = v[2] * (self:getElevateStar().RacialAttMultiple / 10000) * self.heroData.lv * (self:getBreakThrough().AtkMultiple / 10000)
				value = v[2]
			else
				-- value = v[2] * self.heroData.lv 
				value = v[2]
			end
		end
		if #self.curatt == 1 then
			self.grows[2]:show()
			self.grows[2]:setString("")
			g_createRichLabelByCopy(self.grows[2],string.format(g_getStrById(v[1] - 21 + 3314),math.floor(self.attData[v[1] - 21] or 0), ( (math.floor( value + (self.attData[v[1] - 21] or 0))))),OUTLINE_FLAG)
			-- self.grows[2]:setString(string.format(g_getStrById(v[1] - 21 + 3314),(self.attData[v[2]] or 0), (g_getBigNumString(value + (self.attData[v[1]] or 0)))))
			self.grows[3]:hide()
		else
			self.grows[i+1]:setString("")
			g_createRichLabelByCopy(self.grows[i+1],string.format(g_getStrById(v[1] - 21 + 3314),math.floor(self.attData[v[1] - 21] or 0) ,(math.floor(value + (self.attData[v[1] - 21] or 0)))),OUTLINE_FLAG)
			self.grows[i+1]:show()
			-- self.grows[i+1]:setString(string.format(g_getStrById(v[1] - 21 + 3314),(self.attData[v[2]] or 0) , g_getBigNumString(value + (self.attData[v[1]] or 0))))
		end
	end
	

end

function UIAidProjectWin:computAttr(attribute)
	for i,v in ipairs(attribute) do
		local att = g_tab('TAB_Attribute', v[1])
		if not self.attData[v[1] - 21] then
			self.attData[v[1] - 21] = 0
		end
		if att.Percent == 1 then
			if v[1] == 22 then
				-- self.attData[v[1] - 21] = v[2] * (self:getElevateStar().RacialLifeMultiple / 10000) * self.heroData.lv * (self:getBreakThrough().LifeMultiple / 10000) + self.attData[v[1] - 21]
				self.attData[v[1] - 21] = v[2] + self.attData[v[1] - 21]
			elseif v[1] == 23 then
				-- self.attData[v[1] - 21] = v[2] * (self:getElevateStar().RacialAttMultiple / 10000 )* self.heroData.lv * (self:getBreakThrough().AtkMultiple / 10000) + self.attData[v[1] - 21]
				self.attData[v[1] - 21] = v[2] + self.attData[v[1] - 21]
			else
				-- self.attData[v[1] - 21] = v[2] * self.heroData.lv + self.attData[v[1] - 21]
				self.attData[v[1] - 21] =  v[2] + self.attData[v[1] - 21]
			
			end
		end
	end
end

function UIAidProjectWin:getElevateStar()
	for i,v in ipairs(g_tabSrc("TAB_ElevateStar")) do
		if g_tab("TAB_Hero",self.heroData.configid,"StarID") == v.StarID and self.heroData.star == v.StarLevel then
			return v
		end
	end
end

function UIAidProjectWin:getBreakThrough()
	for i,v in ipairs(g_tabSrc("TAB_BreakThrough")) do
		if g_tab("TAB_Hero",self.heroData.configid,"BreakID") and v.BreakLv == self.heroData.breaklv then
			return v
		end
	end
end

function UIAidProjectWin:onExit()
	dump("jihuo")
	-- g_manager:find("UIAidProject"):drawTree()

end



return UIAidProjectWin