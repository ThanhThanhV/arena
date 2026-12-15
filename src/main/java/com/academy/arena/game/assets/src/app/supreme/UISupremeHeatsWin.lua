local UISupremeHeatsWin = class("UISupremeHeatsWin",UIBase)

function UISupremeHeatsWin:onInit()
	self.csbPath = "res/ccs/UISupremeHeatsWin.csb"
	self:createNode()
    self.battleData = self._args.battleData
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    g_seekWidgetByName(self._root,"Button_sure",handler(self,self.close))
	g_seekWidgetByName(self._root,"Button_back",handler(self,self.goback))
    g_seekWidgetByName(self._root,"Button_data",function ()
        g_openDlgWithName("UIFightData",DlgManager._tips,{
            notes = self.battleData.notes,
            leftName = self.battleData.atk.name,
            rightName = self.battleData.def.name,
            battledata = self.battleData
        })
    end)

	local effect  = GameEffect.createEffect(self,4,7,nil,nil,false,false)
    effect:addTo(self.nodes.Panel_win_effect)
	effect:setPosition(self.nodes.Panel_win_effect:getContentSize().width/2,self.nodes.Panel_win_effect:getContentSize().height/2)
	if self.battleData.returncode == 1 then
        effect.effect:setAnimation(0,"animation_2",false)
        AudioUtils.playEffect("win") 
    else
        effect.effect:setAnimation(0,"animation_3",false)
        AudioUtils.playEffect("lose")    
    end
    self.award = self._args.award
	self:drawUI()

    local Image_hero = g_seekWidgetByName(self.nodes.Panel_me, 'Image_hero')
    g_setPlayerIcon(self,Image_hero, g_player.configid, g_player.head_frame, nil, g_player.lv)
    self.nodes.Text_me:setString(g_player.name)
    self.nodes.Text_me_rank:setString(string.format(g_getStrById(3094), TopCompetitionCache._myrank))
    self.nodes.Image_up:hide()

    local Image_hero = g_seekWidgetByName(self.nodes.Panel_other, 'Image_hero')
    g_setPlayerIcon(self,Image_hero, self._args.rivaldata.actor.headid, self._args.rivaldata.actor.headframe, nil, self._args.rivaldata.actor.lv)
    self.nodes.Text_other:setString(self._args.rivaldata.actor.name)
    self.nodes.Text_other_rank:setString(string.format(g_getStrById(3094), self._args.rivaldata.currank))
    self.nodes.Image_down:hide()

    if TopCompetitionCache._oldrank ~= TopCompetitionCache._myrank then
        self.nodes.Text_me_rank:setString(string.format(g_getStrById(3094), TopCompetitionCache._myrank))
        self.nodes.Text_other_rank:setString(string.format(g_getStrById(3094), TopCompetitionCache._oldrank))
        self.nodes.Image_up:show()
        self.nodes.Image_down:show()
    end
end

function UISupremeHeatsWin:goback()
    g_openDlgWithName('UISupremeFight', DlgManager._ui):drawChampionUI()
    self:close()
end

function UISupremeHeatsWin:drawUI() 
	local rewardData = self.award
    local layout = nil
    local num = 4
    local boder = 0 
    local rewardDataNum = #rewardData
    local needCenter = false
    if rewardDataNum < num then
        needCenter = true
    end
    self.ListView_reward = self.nodes.ListView_reward
    self.Panel_goods = self.nodes.Panel_goods
    local margin = self.ListView_reward:getItemsMargin()
    local allMargin = (rewardDataNum - 1)*margin
    boder = (self.ListView_reward:getContentSize().width - allMargin - self.Panel_goods:getContentSize().width*rewardDataNum)/2
    if needCenter then
        for i,v in ipairs(rewardData) do
            local cell = self.Panel_goods:clone()
            local itemData = {}
            itemData.count = v.count
            local Text_name = g_seekWidgetByName(cell,"Text_name"):setString(g_tab("TAB_Item",v.configid,"s_Name"))
            local Panel_item = g_seekWidgetByName(cell,"Panel_item")
            local nitem = G_ItemAll:icon({configid = v.configid,netData = itemData,nogetway = true})
            g_showItemTips(cell,{configid = v.configid,nogetway = true})
            local Panel_root = g_seekWidgetByName(nitem,"Panel_root")
            if not layout then
                layout = ccui.Layout:create()
                layout:setContentSize(self.ListView_reward:getContentSize().width,self.Panel_goods:getContentSize().height)
                self.ListView_reward:addChild(layout)
            end
            Panel_item:addChild(nitem)
            local x = (i-1)*(Panel_root:getContentSize().width + margin +20) + boder
            cell:setPosition(cc.p(x,0))
            layout:addChild(cell)
        end 
    else
        g_createListViewItem(self,self.ListView_reward,4,self.award,self.Panel_goods,handler(self,self.updateItem),#self.award)
    end

    if #rewardData >4 and #rewardData <= 8 then
        self:delayFunc(function (  )
            self.ListView_reward:scrollToBottom(0.3,false)
        end,1)
    elseif #rewardData > 8 then
        self:delayFunc(function (  )
            self.ListView_reward:scrollToBottom(0.3,false)
        end,1)
    end

end

function UISupremeHeatsWin:updateItem(item)
	local Text_name = g_seekWidgetByName(item,"Text_name")
    local Panel_item = g_seekWidgetByName(item,"Panel_item")
    local nitem = G_ItemAll:icon({configid = item.data.configid,netData = {count = item.data.count},nogetway = true})
    if g_manager:find("UIWeakGuide") or g_manager:find("UIGuide") then
    else
        g_showItemTips(item,{configid = item.data.configid,netData = {count = item.data.count},nogetway = true})
    end
    Text_name:setString(g_tab("TAB_Item",item.data.configid,"s_Name"))
    Panel_item:addChild(nitem)

end



return UISupremeHeatsWin