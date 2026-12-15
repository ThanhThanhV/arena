local UIMagicWishFightWin = class("UIMagicWishFightWin", UIBase)

function UIMagicWishFightWin:initUI()
    self.csbPath = "res/ccs/UIMagicWishFightWin.csb"
    self:createNode()
end

function UIMagicWishFightWin:onInit()
    self:initUI()
    AinGrandeCache.currFightData = {}
    g_seekWidgetByName(self._root, "Panel_touch", handler(self, self.close))
    self.Button_back = g_seekWidgetByName(self._root, "Button_back", handler(self, self.closeUI))
    self.Button_sure = g_seekWidgetByName(self._root, "Button_next", handler(self, self.fight))
    g_seekWidgetByName(self._root,"Button_data",handler(self,self.showFightData))
    self:addUpdate()
    self.u_delayTime = 0.5 + g_now_time()
    self.fight_type = self._args.fight_type
    self.battleData = self._args.battleData
    self.fightGround = g_tab('TAB_FightGround', self.fight_type)
    AudioUtils.playEffect('win')
    -- g_add_UITitleAnimation(self,self.nodes.Panel_win_effect,9)
    local effect = GameEffect.createEffect(self,4,7,nil,nil,false)
    effect:setPosition(self.nodes.Panel_win_effect:getContentSize().width/2,self.nodes.Panel_win_effect:getContentSize().height/2)
    effect:setAnimation(0,"animation_2",false)
    effect:addTo(self.nodes.Panel_win_effect)
    self.floorData = {}
    
    for i, v in ipairs(g_tabSrc("TAB_AinGrandeLevel")) do
        if v.Difficulty == AinGrandeCache.diff then
            table.insert(self.floorData,v)
        end
    end
    local Content = self.nodes.ListView_reward
    if self._args.award and #self._args.award > 5 then
        for i,v in ipairs(self._args.award) do
            local Panel_goods = g_seekWidgetByName(self._root,"Panel_goods"):clone()
            local Panel_item = g_seekWidgetByName(Panel_goods,"Panel_item")
            local Text_name = g_seekWidgetByName(Panel_goods,"Text_name")
            Text_name:setString(g_tab("TAB_Item",v.configid,"s_Name"))
            local nitem = G_ItemAll:icon({configid = v.configid,netData = data})
            Panel_item:addChild(nitem)
            g_showItemTips(Panel_item,{configid = v.configid,netData = data})
            Content:addChild(Panel_goods)
        end
    else
        local award = self._args.award
        local layout = ccui.Layout:create()
        local margin = (Content:getContentSize().width - 5*self.nodes.Panel_goods:getContentSize().width) / (5 - 1)
        layout:setContentSize(Content:getContentSize().width,Content:getContentSize().height)
        local startPos = (Content:getContentSize().width / 2) - (#award / 2) * self.nodes.Panel_goods:getContentSize().width
        for i,v in ipairs(award) do
            printLog(v)
            local Panel_goods = self.nodes.Panel_goods:clone()
            local Panel_item = g_seekWidgetByName(Panel_goods,"Panel_item")
            local Text_name = g_seekWidgetByName(Panel_goods,"Text_name")
            Text_name:setString(g_tab("TAB_Item",v.configid,"s_Name"))
            local nitem = G_ItemAll:icon({configid = v.configid,netData = {configid = v.configid,count = v.count}})
            Panel_item:addChild(nitem)
            g_showItemTips(Panel_item,{configid = v.configid,netData = v.configid})
            Panel_goods:setAnchorPoint(0,0)
            Panel_goods:setPosition(startPos + Panel_goods:getContentSize().width * (i - 1) + margin * ( i - 1) ,0)
            layout:addChild(Panel_goods)
        end
        Content:pushBackCustomItem(layout)
    end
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
    if not self.floorData[AinGrandeCache.floor+1] then
        self.Button_sure:hide()
        self.Button_back:setPositionX(375)
    end
    if g_manager:find("UIMagicWishFight") and self:isGetAward(self.floorData[AinGrandeCache.floor]) then
        self.nodes.Text_next:setString(g_getStrById(2213))
    else
        self:hideFight()
    end
end

function UIMagicWishFightWin:isGetAward(data)
    local isGetAward = false
    if not data or data.ProgressDrop == 0 then
        return true
    end
    if table.indexof(AinGrandeCache.fir_porogress,data.id) then
        isGetAward = true
        local time = AinGrandeCache.fir_openTime[data.id]
        if time and time.open_time and not g_checkOneDay(time.open_time) then
            if table.indexof(AinGrandeCache.porogress,data.id) then
                isGetAward = true
            else
                isGetAward = false
            end  
        end
    end
    return isGetAward
end

function UIMagicWishFightWin:fight()
    self.data = self.floorData[AinGrandeCache.floor+1]
    
    if not self.data then
        return
    end
    local isJump = false
    if GameUserDefault.getString('magicFight'..g_player.id) ~= "" and GameUserDefault.getString('magicFight'..g_player.id) == "1" then
        isJump = true
    end
    if isJump then
        if g_manager:find("UIMagicWishFight") then
            local args = {
                _type = GameConst.FIGHT_TYPE_5006,
                line_type = 39,
                floorData = self.data,
                rightname = self.data.s_Name,
                monster = self.data.u_Monster
            }
            g_openDlgWithNameMore("UILine",DlgManager._ui,args):changeFunc()
        end
    else
        g_openDlgWithNameMore("UILine",DlgManager._ui,{
            _type = GameConst.FIGHT_TYPE_5006,
            line_type = 39,
            floorData = self.data,
            rightname = self.data.s_Name,
            monster = self.data.u_Monster
        })     
    end
    self:close()

end

function UIMagicWishFightWin:onExit()
    -- if AinGrandeCache.floor >= #self.floorData then
    --     g_openDlgWithName("UIMagicWishFightSure")
    -- end
    if g_manager:find("UIMagicWishFight") then
        g_manager:find("UIMagicWishFight"):updateUI()
    end
end

function UIMagicWishFightWin:closeUI()
    if g_manager:find("UIMagicWishFight") then
        self:close()
    else
        g_openDlgWithName("UIMagicWishFight",DlgManager._ui)
        self:close()
    end
end

function UIMagicWishFightWin:showFightData( ... )
    if #self._args.datalist == 1 then
        g_openDlgWithName("UIFightData",nil,{notes = self._args.datalist[1].notes,leftName = g_player.name,rightName = self._args.rightName, battledata = self._args.datalist[1], otherdata = self._args})
    else
        g_openDlgWithName("UIWarVideoList",nil, {otherdata = self._args, rightName =   self._args.rightName})
    end
end

function UIMagicWishFightWin:hideFight()
    self.Button_sure:hide()
    self.Button_back:setPositionX(375)
end

return UIMagicWishFightWin
