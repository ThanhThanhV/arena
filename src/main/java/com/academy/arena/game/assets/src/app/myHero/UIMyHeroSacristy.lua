local UIMyHeroSacristy = class("UIMyHeroSacristy",UIBase)

function UIMyHeroSacristy:onInit()
    self.csbPath = "res/ccs/UIMyHeroSacristy.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.textTips = {
        1792,1793,1794,1795,1796,1791,3494
	}
    self.data = self._args.data
    self.des = self._args.des
    self.ListView_att = g_seekWidgetByName(self._root,"ListView_att")
    self.Text_name = g_seekWidgetByName(self._root,"Text_name")
    self.Image_insignia = g_seekWidgetByName(self._root,"Image_insignia")
    self.Panel_win_effect = g_seekWidgetByName(self._root,"Panel_win_effect")
    self.Panel_property = g_seekWidgetByName(self._root,"Panel_property")
    dump(self.des)
    self.Text_name:setString(self.des.s_Name)
    g_loadTextureByCode(self.Image_insignia,"res/icon/Sacristy/sacristy_"..self.des.Icon..".png",self)
    self.Text_add = g_seekWidgetByName(self._root,"Text_add")
    self.Text_add:setString(string.format( g_getStrById(2059), g_getStrById(self.textTips[self.des.Icon]) ))

    local effect  = GameEffect.createEffect(self,4,111,nil,nil,false,false)
    effect:addTo(self.Panel_win_effect)
    effect:setPosition(self.Panel_win_effect:getContentSize().width/2,self.Panel_win_effect:getContentSize().height/2)
    effect.effect:setAnimation(0,"animation_1",false)

    local layout = nil
	local num = 3
	local boder = 0 
    local rewardDataNum = #self.data.u_ExpAtt
	local needCenter = false
	if rewardDataNum < num then
		needCenter = true
	end
	local margin = self.ListView_att:getItemsMargin()
	local allMargin = (rewardDataNum - 1)*margin
	boder = (self.ListView_att:getContentSize().width - allMargin - self.Panel_property:getContentSize().width*rewardDataNum)/2
	
    for i,v in ipairs(self.data.u_ExpAtt) do
        local cell = self.Panel_property:clone()
       
        local Image_attribute = g_seekWidgetByName(cell,"Image_attribute")
        local Text_valu = g_seekWidgetByName(cell,"Text_valu")
        g_loadTextureByCode(Image_attribute,"res/icon/UIAttribute/attribute_"..g_tab("TAB_Attribute",v[1],"Icon")..".png",self)
        if g_tab("TAB_Attribute",v[1],"Percent") == 2 then
            Text_valu:setString(g_tab("TAB_Attribute",v[1],"s_Describe").."+"..v[2]/100 .."%")
        else
            Text_valu:setString(g_tab("TAB_Attribute",v[1],"s_Describe").."+"..v[2])    
        end
        if not layout then
            layout = ccui.Layout:create()
            layout:setContentSize(self.ListView_att:getContentSize().width,self.Panel_property:getContentSize().height)
            self.ListView_att:addChild(layout)
        end
        local x = (i-1)*(cell:getContentSize().width + margin +20) + boder
        cell:setPosition(cc.p(x,0))
        layout:addChild(cell)
    end	
end


return UIMyHeroSacristy