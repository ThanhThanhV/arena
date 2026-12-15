local UIMyHeroSacristyStrongUp = class("UIMyHeroSacristyStrongUp",UIBase)
function UIMyHeroSacristyStrongUp:onInit( ... )
	self.csbPath = "res/ccs/UIMyHeroSacristyStrongUp.csb"
	self:createNode()
	self.configid = self._args.configid
	self.data = self._args.currData
	self.nextdata = self._args.nextdata


	local effect  = GameEffect.createEffect(self,4,243,nil,nil,false,false)
	effect:addTo(self.nodes.Panel_title_effect)
	effect:setPosition(self.nodes.Panel_title_effect:getContentSize().width/2,self.nodes.Panel_title_effect:getContentSize().height/2)
	effect:setAnimation(0,"animation",false)

	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))

	self.IconData = g_tabSrc("TAB_HallowsRule")
	local data = self.IconData[self.configid]
	g_loadTextureByCode(self.nodes.Image_sacristy,"res/icon/Sacristy/sacristy_"..data.Icon..".png",self)
	self.titles = {
		166,1630,1631,1632,1633,3483
	}
	self.index = self.configid
	if self.index == 7 then
		self.index = 6
	end	
	self.nodes.Text_title:setString(g_getStrById(self.titles[self.index])..g_getStrById(3555))
	local effId = {155,156,157,158,159,156,206}
	local effect  = GameEffect.createEffect(self,4,effId[self.configid],nil,nil,false,false)
	effect:addTo(self.nodes.Panel_sacristy_effect_)
	effect:setPosition(self.nodes.Panel_sacristy_effect_:getContentSize().width/2,self.nodes.Panel_sacristy_effect_:getContentSize().height/2)
	effect:setAnimation(0,"animation",true)

	self.nodes.Image_new:hide()
	self.nodes.Text_tips:hide()
	if self.nextdata.Unlock == 1 then
		self.nodes.Image_new:show()
		self.nodes.Text_tips:show()
	end	
	self.nodes.Text_level_1:setString(self.data.Lv .. g_getStrById(53))
	self.nodes.Text_level_2:setString(self.nextdata.Lv .. g_getStrById(53))
	--"u_RaceAttribute","u_Attribute"
	local nextdata = {}
	for i,v in ipairs(self.nextdata.u_Attribute) do
		if next(v) then
			table.insert(nextdata,v)
		end	
	end
	for i,v in ipairs(self.nextdata.u_RaceAttribute) do
		if next(v) then
			-- table.insert(nextdata,v)
		end	
	end
		local currdata = {}
	for i,v in ipairs(self.data.u_Attribute) do
		if next(v) then
			table.insert(currdata,v)
		end	
	end
	for i,v in ipairs(self.data.u_RaceAttribute) do
		if next(v) then
			table.insert(currdata,v)
		end	
	end
	for i,v in ipairs(nextdata) do
		local item = self.nodes.Panel_att:clone()
		local Image_att = g_seekWidgetByName(item,"Image_att")
		local Text_att = g_seekWidgetByName(item,"Text_att")
		local Text_att_num_1 = g_seekWidgetByName(item,"Text_att_num_1")
		local Text_att_num_2 = g_seekWidgetByName(item,"Text_att_num_2")

		local attData = g_tab("TAB_Attribute",v[1])
        g_loadTextureByCode(Image_att,"res/icon/UIAttribute/attribute_"..attData.Icon..".png",self)
        Text_att:setString(attData.s_Describe)
        

        for k,p in ipairs(self._args.showChangeAtt2) do
        	if p[1] == v[1] then
        		local attData = g_tab("TAB_Attribute",p[1])
		        if attData.Percent == 1 then
		           Text_att_num_1:setString(p[2])
		        else
		           Text_att_num_1:setString(p[2]/100 .."%")  
		        end

		        if attData.Percent == 1 then
		           Text_att_num_2:setString(v[2]+p[2])
		        else
		           Text_att_num_2:setString((v[2]+p[2])/100 .."%")  
		        end
		        break
		    end    
        end
    	if not next(self._args.showChangeAtt2) then
    		if attData.Percent == 1 then
	           Text_att_num_1:setString(0)
	        else
	           Text_att_num_1:setString(0 .."%")  
	        end

	        if attData.Percent == 1 then
	           Text_att_num_2:setString(v[2])
	        else
	           Text_att_num_2:setString((v[2])/100 .."%")  
	        end
	    end    
        self.nodes.ListView_att:pushBackCustomItem(item)
	end
end	
return UIMyHeroSacristyStrongUp