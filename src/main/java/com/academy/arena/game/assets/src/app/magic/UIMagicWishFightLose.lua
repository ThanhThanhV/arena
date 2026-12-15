local UIMagicWishFightLose = class("UIMagicWishFightLose", UIBase)

function UIMagicWishFightLose:initUI()
    self.csbPath = "res/ccs/UIMagicWishFightLose.csb"
    self:createNode()
end

function UIMagicWishFightLose:onInit()
    self:initUI()
    AinGrandeCache.currFightData = {}
    g_seekWidgetByName(self._root, "Button_back", handler(self, self.close))
    g_seekWidgetByName(self._root, "Button_sure", handler(self, self.close))
    g_seekWidgetByName(self._root,"Button_data",handler(self,self.showFightData))

    AudioUtils.playEffect('lose')
    local effect = GameEffect.createEffect(self,4,7,nil,nil,false)
    effect:setPosition(self.nodes.Panel_win_effect:getContentSize().width/2,self.nodes.Panel_win_effect:getContentSize().height/2)
    effect:setAnimation(0,"animation_3",false)
    effect:addTo(self.nodes.Panel_win_effect)
    self.data = self._args
    self.heros = self._args.battleData.atk.warrior
    local Content = self.nodes.ListView_hero
    for i, v in ipairs(self.heros) do
        if g_tab("TAB_Item",v.configid,"ItemType" ) == GameConst.IT_HERO_ITEM then
            local item = self.nodes.Panel_hero:clone()
            local nitem = G_ItemAll:icon({configid = v.configid,netData = v})
            item:addChild(nitem)
            Content:addChild(item)
        end   
    end
  
end

function UIMagicWishFightLose:showFightData( ... )
    g_openDlgWithName("UIFightData",DlgManager._tips,{notes = self._args.battleData.notes,leftName = self._args.leftName,rightName = self._args.rightName,battledata = self._args.battleData[1]})
end

return UIMagicWishFightLose
