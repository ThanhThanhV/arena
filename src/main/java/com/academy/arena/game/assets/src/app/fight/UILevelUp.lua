local UILevelUp = class("UILevelUp",UIBase)

function UILevelUp:onInit()
    self.csbPath = "res/ccs/UILevelUp.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.closeUI))
    self.Panel_lvup_effect = g_seekWidgetByName(self._root,"Panel_lvup_effect")
    self.Text_lvup_now = g_seekWidgetByName(self._root,"Text_lvup_now")
    self.Text_lvup_next = g_seekWidgetByName(self._root,"Text_lvup_next")
    self.ListView_att = g_seekWidgetByName(self._root,"ListView_att")
    self.Panel_item = g_seekWidgetByName(self._root,"Panel_item")
    self.index = 0
    self.openShow = {}
    self.openLv = {
        g_seekWidgetByName(self._root,"Panel_newfun_name_1"),
        g_seekWidgetByName(self._root,"Panel_newfun_name_2")
    }
    self:initdata()
    NetWorkManager.sendMsg(msg_pb.MSGID_RECHARGE_GETRECHARGELIST_REQ)	--充值信息


    if (device.platform == "android" or device.platform == "ios") and g_player.lv ~= g_player.last_lv then
        sdk_updateUserInfo("LevelUp")
    end

    if sdk_reportInfo then
        sdk_reportInfo("levelup")
    end
    
    if g_city_activity and g_manager:find("UICityActivity") then
        g_city_activity:openFirstActivity()
    end
    -- self:startUp()
end

function UILevelUp:initdata( ... )
   self.data = {}
    for i,v in ipairs(g_tabSrc("TAB_Source")) do
        if v.LevelShow == 1 then
            table.insert(self.data,v)
        end
    end
    table.sort( self.data,function(a,b)
        return a.NeedPlayerLv <b.NeedPlayerLv
    end)
end

function UILevelUp:startUp()
    self:DrawUI()
    AudioUtils.playEffect('characterlvup')
end

function UILevelUp:closeUI()
    self:releaseChildren()
    self:close()
    if g_manager:find("UIHookFunction") then
        g_manager:find("UIHookFunction"):checkOpen()
    end
    if g_manager:find("UIHook") then
        g_manager:find("UIHook"):checkOpen()
    end
    if g_manager:find("UICity") then
        g_manager:find("UICity"):updateAllFuncOpenState()
    end
    if g_player.lv >=40  then
        g_checkNeedGuildTask()
    else
        g_checkNeedGuildTask()
        g_checkWeakGuideOver() 
    end
    
    if g_manager:find("UIGuildTask") then
        g_checkLearnTaskEnd(true)
    end
end

function UILevelUp:releaseChildren()
    self:stopAllActions()
    self.ListView_att:removeAllItems()
    if self.heroLvEffect then
        self.heroLvEffect:destroy()
        self.heroLvEffect = nil
    end
    g_realease_heroup_uieffect()
end

function UILevelUp:DrawUI ()
    if self.heroLvEffect then
        self.heroLvEffect:removeFromParent()
        self.heroLvEffect = nil
    end
    g_checkNeedGuildTask()
    self:stopAllActions()
    self.ListView_att:removeAllItems()

    self.heroLvEffect = GameEffect.createEffect(self,4,9,nil,nil,false,false)
    self.heroLvEffect:addTo(self.Panel_lvup_effect)
    self.heroLvEffect:setPosition(self.Panel_lvup_effect:getContentSize().width/2,self.Panel_lvup_effect:getContentSize().height/2)
    self.heroLvEffect.effect:setAnimation(0,"animation",false)


    self.Text_lvup_now:setString(g_player.last_lv)
    self.Text_lvup_next:setString(g_player.lv)
    print(self.Text_lvup_now:getString() == self.Text_lvup_next:getString())
    if self.Text_lvup_now:getString() == self.Text_lvup_next:getString() then
        self:close()
    end
    for i,v in ipairs(self.data) do
        if v.NeedPlayerLv >g_player.lv then
            table.insert( self.openShow,v )
            self.index = self.index + 1
            if self.index >= 2   then
                break
            end
        end
    end

    for i,v in ipairs(self.openLv) do
        v:hide()
    end

    if #self.openShow > 0 then
        self.nodes.Panel_newfun_stay:hide()
    end
    for i,v in ipairs(self.openShow) do
        local item = self.openLv[i]
        if item then
            item:show()
            if v.NeedPlayerLv >= 999 then
                item:hide()
            end
            local name = g_seekWidgetByName(item,"Text_fun_name")
            local des = g_seekWidgetByName(item,"Text_fun_des")
            local Text_fun_open_lv = g_seekWidgetByName(item,"Text_fun_open_lv")
            local Image_fun_icon = g_seekWidgetByName(item,"Image_fun_icon")

            name:setString(v.s_Name)
            des:setString(v.s_Describe)
            Text_fun_open_lv:setString(string.format(g_getStrById(7) ,v.NeedPlayerLv))
            g_loadTextureByCode(Image_fun_icon,"res/icon/UIOpenSystem/open_system_icon_"..v.Icon..".png",self)
        end
    end
    local drop = {}
    local dropId =g_tab("TAB_RoleExp",g_player.lv,"HeroLvDrop")
    for i,v in ipairs(g_tabSrc('TAB_Drop')) do
        if dropId == v.DropID  then
            table.insert( drop,v )
        end
    end
    -- dump(drop)

    local layout = nil
    local num = 5
    local boder = 0 

    local rewardDataNum = #drop
    local needCenter = false
    if rewardDataNum < num then
        needCenter = true
    end
    local margin = self.ListView_att:getItemsMargin()
    local allMargin = (rewardDataNum - 1)*margin
    boder = (self.ListView_att:getContentSize().width - allMargin - self.Panel_item:getContentSize().width*rewardDataNum)/2

    if needCenter then
        for i,v in ipairs(drop) do
            local cell = self.Panel_item:clone()
            local itemData = {}
            itemData.count = v.MinDropNum
            cell.data = v
            
            local nitem = G_ItemAll:icon({configid = v.DropItemID,netData = itemData})
            local Panel_root = g_seekWidgetByName(nitem,"Panel_root")
            if not layout then
                layout = ccui.Layout:create()
                layout:setContentSize(self.ListView_att:getContentSize().width,self.Panel_item:getContentSize().height)
                  self.ListView_att:addChild(layout)
            end
            cell:addChild(nitem)
            g_showItemTips(cell,{configid = v.DropItemID,netData = v})
            local x = (i-1)*(Panel_root:getContentSize().width + margin +20) + boder
            cell:setPosition(cc.p(x,0))
            layout:addChild(cell)
            -- self:addItemEff(cell)
        end 
    else
        g_createListViewItemWidth(self,self.ListView_att,1,drop,self.Panel_item,handler(self,self.updateItem),#drop,nil,nil,nil,nil)
    end

end


function UILevelUp:updateItem(item)
	local _root = item
    local data = {}
    data.configid = item.data.DropItemID
    data.count = item.data.MinDropNum
	local allDatas = item.allDatas
	if not _root or not data then
		return
	end
	if not allDatas then
		return
	end
	
	local nitem = G_ItemAll:icon({configid = data.configid,netData = data})
		
    _root:addChild(nitem)
    g_showItemTips(item,{configid = data.configid,netData = data})
		
end
return UILevelUp