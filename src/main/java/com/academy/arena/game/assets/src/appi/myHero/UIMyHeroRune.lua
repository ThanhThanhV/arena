local UIMyHeroRune = class("UIMyHeroRune",UIBase)

function UIMyHeroRune:onInit()
    self.csbPath = "res/ccs/UIMyHeroRune.csb"
	self:createNode()
    self.runeIndex = self._args.runeIndex
    self.heroData = self._args.heroData
    -- dump(self.heroData)
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_6.png",self)
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    
    g_seekWidgetByName(self.Text_describe,"Text_describe")
    self.ListView_rune = g_seekWidgetByName(self._root,"ListView_rune")
    self.Button_more = g_seekWidgetByName(self._root,"Button_more",handler(self,self.getMore))
    self.Panel_rune_skill = g_seekWidgetByName(self._root,"Panel_rune_skill")
    self.Panel_rune = g_seekWidgetByName(self._root,"Panel_rune")
    local localHeroData = g_tab("TAB_Hero",self.heroData.configid)
    local equipType = localHeroData.u_Equip[self.equipIndex]
    local datas = {}
    for i,v in ipairs(ItemCache.itemInfo) do
		local itemData = g_tab("TAB_Item",v.configid)
		if itemData.ButtonType == 4 and v.heroid == 0 then
            local d = table.clone(v)
            d.Quality = itemData.Quality
			table.insert(datas,d)
		end
	end
	table.sort( datas, function (a,b)
		return g_sort_table_max(a,b,{"Quality","refinelv","score"})
    end )
    -- self.panel_att = {}
    -- for i=1,3 do
    --     local panel_att = g_seekWidgetByName(self._root,"panel_att_"..i):hide()
    --     table.insert( self.panel_att,panel_att )
    -- end
    -- dump(datas)
    g_createListViewItem(self,self.ListView_rune,1,datas,self.Panel_rune,handler(self,self.updateCell),#datas,nil,nil,nil,nil)

end
function UIMyHeroRune:getMore()
    g_openDlgWithName("UIGetAway",nil,{1401101})
end

function UIMyHeroRune:updateCell(item)
    local _root = item
    local data = item.data
    -- dump(data)

	if not _root or not data then
		return
    end
    
    local ListView_rune_skill = g_seekWidgetByName(item,"ListView_rune_skill")
    local ListView_att = g_seekWidgetByName(item,"ListView_att")
    local attItem = g_seekWidgetByName(item,"panel_att"):hide()
    local Button_choose = g_seekWidgetByName(item,"Button_choose",handler(self,self.choose))
    Button_choose.data = data
    local Panel_rune_item = g_seekWidgetByName(item,"Panel_rune_item")
    local itemData = g_tab("TAB_Item",data.configid)
    local nitem = G_ItemAll:icon({configid = data.configid})
    Panel_rune_item:addChild(nitem)
    Panel_rune_item.data = data
    UIBase:addTouchEventListenerWithType(Panel_rune_item,handler(self,self.openRuneTips))
    -- for i,v in ipairs(data.prop) do
    --     -- local panel = g_seekWidgetByName(item,"panel_att_"..i)
    --     -- if panel then
    --     --     panel:show()
    --     --     local Image_attribute = g_seekWidgetByName(item,"Image_attribute")
    --     --     local Text_attribute = g_seekWidgetByName(item,"Text_attribute")

    --     --     g_loadTextureByCode(Image_attribute,"res/icon/UIAttribute/attribute_"..g_tab("TAB_Attribute",v.id,"Icon")..".png")
    --     --     Text_attribute:setString(g_tab("TAB_Attribute",v.id,"s_Describe")..":".. v.value)
    --     -- end
    --     local attItem  = attItem:clone()
    --     attItem:show()
       
    --     ListView_att:pushBackCustomItem(attItem)

    -- end
    g_createListViewItem(self,ListView_att,2,data.prop,attItem,handler(self,self.drawAttItem),#data.prop,nil,nil,nil,nil)
    if #data.prop <= 2 then
        ListView_att:setPositionY(ListView_att:getPositionY() - attItem:getContentSize().height / 2)
    end
    -- if #data.prop >=3 then
    --     ListView_att:setScale(0.9)
    -- end

    if #data.skill == 0 then
        ListView_rune_skill:hide()
    else
        for i,v in ipairs(data.skill) do
           local item2 = self.Panel_rune_skill:clone()
           local Text_rune_skill = g_seekWidgetByName(item2,"Text_rune_skill")
        --    Text_rune_skill:setString()
            --g_tab("TAB_Skill",v,"s_Name")
            g_createRichLabelByCopy(Text_rune_skill,string.format(g_getStrById(2058),g_tab("TAB_Skill",v,"s_Name")))
            item2.skill = v
           self:addTouchEventListenerWithType(item2, handler(self, self.openSkillTips))
           ListView_rune_skill:pushBackCustomItem(item2)
        end
    end
    

end    

function UIMyHeroRune:drawAttItem(attItem)
    local v = attItem.data
     local Image_attribute = g_seekWidgetByName(attItem,"Image_attribute")
    local Text_attribute = g_seekWidgetByName(attItem,"Text_attribute")
    attItem:show()
    g_loadTextureByCode(Image_attribute,"res/icon/UIAttribute/attribute_"..g_tab("TAB_Attribute",v.id,"Icon")..".png",self)
    
    if g_tab("TAB_Attribute",v.id,"Percent") == 1 then
        Text_attribute:setString(g_tab("TAB_Attribute",v.id,"s_Describe")..":".. v.value)
    else
        Text_attribute:setString(g_tab("TAB_Attribute",v.id,"s_Describe")..":".. v.value/100 .."%")
    end
end

function UIMyHeroRune:openRuneTips(sender)
    local data = {}
    data.isNotShowBtn = true
    data.data = sender.data
    data.configid = sender.data.configid
    g_openDlgWithName("UITipsRunes",nil,data)	
end

function UIMyHeroRune:openSkillTips(sender)
    g_openDlgWithName("UITipsSkill", DlgManager._border, {sender.skill, 1})
end

function UIMyHeroRune:choose(sender)

    local reader = hero_pb.MSG_HERO_ATTACH_RUNE_REQ()
	reader.heroid = self.heroData.id
	reader.itemid = sender.data.id
    reader.index = self.runeIndex
    reader.guidid = 0
	reader.guidid2 = 0
    NetWorkManager.sendMsg(msg_pb.MSGID_HERO_ATTACH_RUNE_REQ,reader)
    self:close()
end
return UIMyHeroRune