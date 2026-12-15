local UICallShowTips = class("UICallShowTips",UIBase)

function UICallShowTips:onInit()
    self.csbPath = "res/ccs/UICallShowTips.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.Panel_hero_show = g_seekWidgetByName(self._root,"Panel_hero_show")
    self.ListView_hero = g_seekWidgetByName(self._root,"ListView_hero")
    self.Panel_title = g_seekWidgetByName(self._root,"Panel_title")
    self.ListView_1 = g_seekWidgetByName(self._root,"ListView_1")
    self.Panel_hero_0 = g_seekWidgetByName(self._root,"Panel_hero_0")
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_44.png",self)
    local data = {}
    if self._args._type then
        self.data = g_tab("TAB_ProphetCrystal",self._args._type)
        local item = self.Panel_title:clone()
        local Text_title_1 = g_seekWidgetByName(item,"Text_title")
        Text_title_1:setString(self.data.s_Des1)
        self.ListView_hero:pushBackCustomItem(item)
        local ListView_1 = self.ListView_1:clone()
        g_createListViewItem(self, ListView_1, 4, self.data.u_ShowItem1, self.Panel_hero_0, handler(self,self.updateHero2), #self.data.u_ShowItem1,nil,nil,nil,nil)
        local hightNum = math.ceil( #self.data.u_ShowItem1/4 )
        ListView_1:setContentSize(462,120*hightNum)
        self.ListView_hero:pushBackCustomItem(ListView_1)

        local item2 = self.Panel_title:clone()
        local Text_title_2 = g_seekWidgetByName(item2,"Text_title")
        Text_title_2:setString(self.data.s_Des2)
        self.ListView_hero:pushBackCustomItem(item2)
        local ListView_2 = self.ListView_1:clone()
        g_createListViewItem(self, ListView_2, 4, self.data.u_ShowItem2, self.Panel_hero_0, handler(self,self.updateHero2), #self.data.u_ShowItem2,nil,nil,nil,nil)
        local hightNum = math.ceil( #self.data.u_ShowItem2/4 )
        ListView_2:setContentSize(462,120*hightNum)
        self.ListView_hero:pushBackCustomItem(ListView_2)
    else
        self.data = g_tabSrc("TAB_WildCatchShow")    
        for i,v in ipairs(self.data) do
            if table.indexof(v.u_Show,self._args) then
                table.insert( data,v )
            end
        end
        g_createListViewItem(self, self.ListView_hero, 4, data, self.Panel_hero_show, handler(self,self.updateHero), #data,nil,nil,nil,nil)
    end
    
    
  

end

function UICallShowTips:updateHero2(item)
    local data = {}
    data.cofigid = item.data[1]
    data.star = g_tab("TAB_Item",item.data[1],"Star")
    data.count = item.data[2]
    local nitem = G_ItemAll:icon({configid = item.data[1],netData = data})
    item:addChild(nitem)
    nitem:setScale(1)
    g_showItemTips(item,{configid = item.data[1]})
end

function UICallShowTips:updateHero(item)
    local data = item.data
    local itemData = g_tab("TAB_Item",data.id)
    local nitem = G_ItemAll:icon({configid = data.id,netData = {star = itemData.Star}})
    local Panel_hero = g_seekWidgetByName(item,"Panel_hero")
    Panel_hero:addChild(nitem)
    g_showItemTips(item,{configid = data.id,netData = itemData})
    local Text_probability = g_seekWidgetByName(item,"Text_probability")
    Text_probability:setString(data.u_Probability[self._args]/100 .. "%")

    UIBase:addTouchEventListenerWithType(Panel_hero,function (  )
        local d = table.clone( itemData)
        d.configid = data.id
        -- d.nogetway = self.nogetway
        g_openDlgWithName("UITipsItem",nil,d)
    end,nil,1.0)
end

return UICallShowTips
