local UIMagicWishFightSure = class("UIMagicWishFightSure", UIBase)

function UIMagicWishFightSure:initUI()
    display.loadSpriteFrames(g_getdecode("res/plist/UISureAgain.plist"),g_getdecode("res/plist/UISureAgain.png"))
    self.csbPath = "UI/Prefabs/UIMagicWishFightSure.prefab"
    self:createNode()
end

function UIMagicWishFightSure:onInit()
    self:initUI()
    self.floorData = {}
    for i, v in ipairs(g_tabSrc("TAB_AinGrandeLevel")) do
        if v.Difficulty == (AinGrandeCache.diff+1) then
            table.insert(self.floorData,v)
        end
    end
    g_seekWidgetByName(self._root,"Button_Sure",handler(self,self.close))
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    if next(self.floorData) then
        self.nodes.Text_tips_2:setString(string.format(g_getStrById(14526),AinGrandeCache.diff+1))
        self.nodes.Text_tips_3:setString(string.format(g_getStrById(14541),self.floorData[1].FightLimit))
        self.nodes.Text_tips_4:setString(string.format(g_getStrById(14540),AinGrandeCache.diff))
    else
        self.floorData = {}
        for i, v in ipairs(g_tabSrc("TAB_AinGrandeLevel")) do
            if v.Difficulty == (AinGrandeCache.diff) then
                table.insert(self.floorData,v)
            end
        end
        self.nodes.Text_tips_2:setString(string.format(g_getStrById(14526),AinGrandeCache.diff))
        self.nodes.Text_tips_3:setString(string.format(g_getStrById(14541),self.floorData[1].FightLimit))
        self.nodes.Text_tips_4:setString(string.format(g_getStrById(14540),AinGrandeCache.diff))
    end        
end

return UIMagicWishFightSure
