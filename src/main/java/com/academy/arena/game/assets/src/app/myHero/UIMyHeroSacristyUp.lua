local UIMyHeroSacristyUp = class("UIMyHeroSacristyUp",UIBase)

function UIMyHeroSacristyUp:onInit()
    self.csbPath = "res/ccs/UIMyHeroSacristyUp.csb"
	self:createNode()
    self.data  = {}
    self.data.configid = self._args.data.hallow.configid
    self.data.exp = self._args.data.hallow.exp
    self.data.lv = self._args.data.hallow.lv
    self.data.advlv = self._args.data.hallow.advlv
    self.data.starlv = self._args.data.hallow.starlv

    dump(self.data)
    self.sacData = {}
    self.lastData = {}
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.closeUI))
    for i,v in ipairs(g_tabSrc("TAB_HallowsLevel")) do
        if v.Race == self.data.configid and self.data.lv  == v.Lv then
            self.sacData = v
            break 
        end
    end
    for i,v in ipairs(g_tabSrc("TAB_HallowsLevel")) do
        if v.Race == self.data.configid and self.data.lv - 1  == v.Lv then
            self.lastData = v
            break 
        end
    end
    self.Panel_starup_effect = g_seekWidgetByName(self._root,"Panel_starup_effect")
    self.Text_fight_now = g_seekWidgetByName(self._root,"Text_fight_now")
    self.Text_fight_next = g_seekWidgetByName(self._root,"Text_fight_next")
    self.ListView_att = g_seekWidgetByName(self._root,"ListView_att")
    self.Panel_att = g_seekWidgetByName(self._root,"Panel_att")
    self.Panel_fight = g_seekWidgetByName(self._root,"Panel_fight")
    self.Text_name = g_seekWidgetByName(self._root,"Text_name")
    self.Text_des_2 = g_seekWidgetByName(self._root,"Text_des_2")
    self.Text_name:setString(g_tab("TAB_HallowsRule",self.data.configid,"s_Name"))
    self.Panel_skill_allup = g_seekWidgetByName(self._root,"Panel_skill_allup")
    self.Panel_skill_up = {}
    for i=1,4 do
        local Panel_skill = g_seekWidgetByName(self._root,"Panel_skill_up_"..i)
        table.insert( self.Panel_skill_up, Panel_skill )
    end
    if self._args._type == 1 then
        self.Text_fight_now:setString(string.format(g_getStrById(361),self.data.lv - 1))
        self.Text_fight_next:setString(string.format(g_getStrById(361),self.data.lv))
        g_createListViewItem(self,self.ListView_att,1,self.sacData.u_Attribute,self.Panel_att,handler(self,self.updateItem),#self.sacData.u_Attribute)
        self.Text_des_2:setString(g_getStrById(2060))
    else
        self.Text_fight_now:setString(string.format(g_getStrById(1699),self.data.advlv - 1))
        self.Text_fight_next:setString(string.format(g_getStrById(1699),self.data.advlv))
        if self.data.advlv == 1 then 
        self.currAtt = self:addSacristyAtt(0)
        self.lastAtt = self:addSacristyAtt(-1)
        else
        self.currAtt = self:addSacristyAtt(self.data.advlv-1)
        self.lastAtt = self:addSacristyAtt(self.data.advlv-2)
        end
          g_createListViewItem(self,self.ListView_att,1,self.currAtt,self.Panel_att,handler(self,self.updateItem),#self.currAtt)
        
    end
  
    if self._args._type == 1 then
        self.starupeffect  = GameEffect.createEffect(self,4,9,nil,nil,false,false)
        self.starupeffect:addTo(self.Panel_starup_effect)
        self.starupeffect:setPosition(self.Panel_starup_effect:getContentSize().width/2,self.Panel_starup_effect:getContentSize().height/2)
        self.starupeffect:setAnimation(0,"animation_1",false)
    else
        self.setupeffect  = GameEffect.createEffect(self,4,11,nil,nil,false,false)
        self.setupeffect:addTo(self.Panel_starup_effect)
        self.setupeffect:setPosition(self.Panel_starup_effect:getContentSize().width/2,self.Panel_starup_effect:getContentSize().height/2)
        self.setupeffect:setAnimation(0,"animation_1",false)
    end
end

function UIMyHeroSacristyUp:closeUI()
    self:releaseChildren()
    self:close()
end

function UIMyHeroSacristyUp:releaseChildren()
    if self.starupeffect then
        self.starupeffect:destroy()
        self.starupeffect = nil
    end
    if self.setupeffect then
        self.setupeffect:destroy()
        self.setupeffect = nil
    end
    g_realease_heroup_uieffect()
end

function UIMyHeroSacristyUp:updateItem(item)
    local data = item.data
    local Image_att_icon = g_seekWidgetByName(item,"Image_att_icon")
    local Text_att = g_seekWidgetByName(item,"Text_att")
    local Text_att_next = g_seekWidgetByName(item,"Text_att_next")
    local Text_att_now = g_seekWidgetByName(item,"Text_att_now")
    local att = g_tab("TAB_Attribute",data[1])
    g_loadTextureByCode(Image_att_icon,"res/icon/UIAttribute/attribute_"..att.Icon..".png",self)
    Text_att:setString(att.s_Describe)
    if self._args._type == 2 then
        -- if self.lastAtt[item.index] then
            if g_tab("TAB_Attribute",data[1],"Percent") == 2 then
                
                if not self.lastAtt[item.index] then
                    Text_att_now:setString(0)    
                else
                    Text_att_now:setString(self.lastAtt[item.index][2]/100 .."%")
                end
                Text_att_next:setString(data[2]/100 .."%")
            else
                if not self.lastAtt[item.index] then
                    Text_att_now:setString(0)    
                else
                    Text_att_now:setString(self.lastAtt[item.index][2])        
                end
                Text_att_next:setString(data[2])
            end
        
    else
        if g_tab("TAB_Attribute",data[1],"Percent") == 2 then
            Text_att_now:setString(self.lastData.u_Attribute[item.index][2]/100 .."%")
            Text_att_next:setString(data[2]/100 .."%")

        else
            Text_att_now:setString(self.lastData.u_Attribute[item.index][2])   
            Text_att_next:setString(data[2] ) 
        end
        
    end
    -- if g_tab("TAB_Attribute",data[2],"Percent") == 2 then
    --     Text_att_now:setString(self.lastData.u_Attribute[item.index][2]/100 .."%")
    -- else
    --     Text_att_now:setString(self.lastData.u_Attribute[item.index][2])    
    -- end
end

function UIMyHeroSacristyUp:addSacristyAtt(advlv)
	local data 
	for i,v in ipairs(SacristyCache.info) do
		if v.configid == self.data.configid then
			data = v
			break
		end
	end
	local att = {}
	-- if _type == 1 then
		for i,v in ipairs(g_tabSrc("TAB_HallowsAdv")) do
			if v.Race == self.data.configid then
				if v.Adv <= advlv or v.Adv == advlv + 1 and v.Star == 0 then
					for k,p in ipairs(v.u_Attribute) do
						table.insert( att, p)
					end
				end
			end

		end
    if advlv == -1 then
      return att
    end
 	att = self:merge(att)
	return att

end
function UIMyHeroSacristyUp:merge( data )
    local function generateIndex( ty )
        assert(type(ty) == "number")
        -- assert(type(id) == "number")
    	return ty * 1000000  
    end
    -- 合并
    local temp = {}
    local tempx = {}
    local pos = 0
    for i, v in ipairs(data) do
        local index = generateIndex( v[1] )
        local p = temp[index]
        if p then
            local re = tempx[p]
            re[2] = re[2] + v[2]
        else
            table.insert(tempx,{ v[1],v[2]})
            pos = pos + 1
            temp[index] = pos
        end
    end

    return tempx
end

return UIMyHeroSacristyUp