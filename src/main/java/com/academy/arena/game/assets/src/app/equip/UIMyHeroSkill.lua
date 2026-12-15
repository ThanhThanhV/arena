local UIMyHeroSkill = class("UIMyHeroSkill",UIBase)

function UIMyHeroSkill:onInit()
    self.csbPath = "res/ccs/UIMyHeroSkill.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))

    self.Button_tips = g_seekWidgetByName(self._root,"Button_tips",handler(self,self.showTips))
    g_loadTextureByCode(self.nodes.Image_2,"res/icon/UITitle/title_8.png",self)

    self.data = {}
    self.ListView_skill_show = g_seekWidgetByName(self._root,"ListView_skill_show")
    self.Panel_skill_icon = g_seekWidgetByName(self._root,"Panel_skill_icon")
    for i,v in ipairs(g_tabSrc("TAB_Skill")) do
        if #v.u_Rarity[1] ~=0  then
            table.insert( self.data,v )
        end
    end
    self.typeBtns = {}
    self.Quality = {1,3,4,5}
    for i=1,4 do
        local btn = g_seekWidgetByName(self._root,"Button_skill_"..i,handler(self,self.changeType), nil, 1.0)
        btn.index = i
        table.insert( self.typeBtns,btn )
    end
    self.tipsImage = {
        "common_133.png",
        "common_131.png",
        "common_134.png",
        "common_132.png",

    }
    self.proImage = {
        "common_28.png",
        "common_29.png",
        "common_30.png",
        "common_31.png",

    }
    self.selectPage = 1
    self.isFirstIn = true
    self:changeType({index = self.selectPage})
end

function UIMyHeroSkill:showTips( ... )
    g_openDlgWithName("UIRule",DlgManager._tips,{45})
end

function UIMyHeroSkill:changeType(sender)
	if self.isFirstIn then
	else
		if self.selectPage == sender.index then
			return
		end
    end
    print(sender.index )
    self.isFirstIn = false
	self.selectPage = sender.index 
    self:updateEquipBtns()
    self:drawList()
end

function UIMyHeroSkill:drawList()
    self:stopAllActions()
    self.ListView_skill_show:removeAllChildren()
    local datas = {}
    for i,v in ipairs(self.data) do
        if v.Quality == self.Quality[self.selectPage] then
            table.insert( datas, v)
        end
    end
    if #datas == 0 then
        return 
    end
    g_createListViewItem(self,self.ListView_skill_show,4,datas,self.Panel_skill_icon,handler(self,self.updateItem),#datas,nil,nil,nil,nil)

end

function UIMyHeroSkill:updateItem(item)
   local data = item.data
   local Image_bg = g_seekWidgetByName(item,"Image_bg")
   local Image_skill_icon = g_seekWidgetByName(item,"Image_skill_icon")
   local Image_special_lv = g_seekWidgetByName(item,"Image_special_lv")
   local Text_sklii_name = g_seekWidgetByName(item,"Text_sklii_name")
   local Image_type_skill = g_seekWidgetByName(item,"Image_type_skill")
--    g_loadTextureByCode(Image_bg,"")
    g_loadTextureByCode(Image_skill_icon,"res/icon/Skill/skill_"..data.Icon..".png",self)
    if not data.u_Rarity[2] or #data.u_Rarity[2] == 0 or data.u_Rarity[2][1] == 1 or data.u_Rarity[2][1] == 0 then
        Image_special_lv:hide()
    else
        Image_special_lv:loadTexture(self.tipsImage[data.u_Rarity[2][1]-1],1)
    end
    Text_sklii_name:setString(data.s_Name)
    g_setLabelScale(Text_sklii_name)
    if not data.u_Rarity[1] or #data.u_Rarity[1] == 0 or data.u_Rarity[1][1]==1 or  data.u_Rarity[1][1]==0 then
        Image_type_skill:hide()
    else
        Image_type_skill:loadTexture(self.proImage[data.u_Rarity[1][1]-1],1)
    end
    UIBase:addTouchEventListenerWithType(item,handler(self,self.openTips))
end

function UIMyHeroSkill:updateEquipBtns()
	for i,v in ipairs(self.typeBtns) do
		if i == self.selectPage then
            v:setBright(false)
            g_seekWidgetByName(v,"Text_btn"):setColor(cc.c3b(113,49,11 ))
		else
            v:setBright(true)
            g_seekWidgetByName(v,"Text_btn"):setColor(cc.c3b(242,226,176 ))
		end
	end
end

function UIMyHeroSkill:openTips(sender)
    g_openDlgWithName("UITipsSkill",DlgManager._tips,{sender.data.GroupID,sender.data.Level})
end

return UIMyHeroSkill