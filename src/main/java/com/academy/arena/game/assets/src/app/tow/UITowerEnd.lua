local UITowerEnd = class("UITowerEnd",UIBase)

function UITowerEnd:onInit()
    self.csbPath = "res/ccs/UITowerEnd.csb"
    self:createNode()
    self.u_delayTime = 0.5 + g_now_time()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.closeUI))

    self.Panel_win_effect = g_seekWidgetByName(self._root,"Panel_win_effect")
    self.ListView_reward = g_seekWidgetByName(self._root,"ListView_reward")
    self.Button_sure = g_seekWidgetByName(self._root,"Button_sure",handler(self,self.close))
    self.Button_next = g_seekWidgetByName(self._root,"Button_next",handler(self,self.changeNext))
    self.Text_close_time = g_seekWidgetByName(self._root,"Text_close_time")
    self.Text_fight_fun = g_seekWidgetByName(self._root,"Text_fight_fun")
    self.Button_data = g_seekWidgetByName(self._root,"Button_data",handler(self,self.showFightData))
    self.Panel_goods = g_seekWidgetByName(self._root,"Panel_goods")
    local effect = GameEffect.createEffect(self,4,7,nil,nil,false)
    effect:setPosition(self.Panel_win_effect:getContentSize().width/2,self.Panel_win_effect:getContentSize().height/2)
    effect:setAnimation(0,"animation_2",false)
    effect:addTo(self.Panel_win_effect)
    self.fight_des = self._args.fight_des
    self.leftName = self._args.leftName
    self.rightName = self._args.rightName
    self.fight_type = self._args._type
    self.battleData = self._args.battleData
    -- self.award = self._args.award
    self.Text_fight_fun:setString( string.format(g_getStrById(179),string.format(g_getStrById(360),g_player.tower_process)))

    self.award = {}
    for i,v in ipairs(self._args.award) do
        local data = {}
        data.award_type = v.award_type
        data.id = v.id
        data.configid = v.configid
        data.count = v.count
        table.insert(self.award,data)
    end
    dump(self.award)
    local time = g_tab("TAB_GlobleValue",10001,"Value")
    self.endtime = time + g_now_time()
    local delay = cc.DelayTime:create(time)
    local cal = cc.CallFunc:create(function ( ... )
        self:close()
    end)
    self:runAction(cc.Sequence:create(delay,cal))
    self:drawReward()
    AudioUtils.playEffect('win')

    local datas = {}
	for i,v in ipairs(g_tabSrc("TAB_ClimbTower")) do
        if v.Type == 1 then
			table.insert(datas,v)
		end
	end
    if g_player.tower_process < #datas then
    else
        self.nodes.Button_sure:setPositionX(display.width / 2)
        self.nodes.Button_next:hide()
    end
end

function UITowerEnd:closeUI()
    if g_now_time() < self.u_delayTime then
        return
    end
    self:close()
end

function UITowerEnd:showFightData( ... )
    -- g_showTipsById(161)
    g_openDlgWithName("UIFightData",nil,{notes = self.battleData.notes,leftName = self.leftName,rightName = self.rightName,battledata = self.battleData})
end

function UITowerEnd:update()
    local leveTime = math.floor(self.endtime - g_now_time())
    
    if leveTime <= 0 then
        leveTime = 1
    end
    local str = string.format(g_getStrById(178),leveTime)
    self.Text_close_time:setString(str)
end

function UITowerEnd:changeNext()
    if not self.nexting then
        self.nexting = true
        if g_manager:find('UITower') then
            if self._args.uifrom and self._args.uifrom == 'UITowerRun' then
                local reader = tower_pb.MSG_TOWER_CHALLENGE_REQ()
                NetWorkManager.sendMsg(msg_pb.MSGID_TOWER_CHALLENGE_REQ,reader)
            else
                g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = GameConst.FIGHT_TYPE_2000,line_type = 2,nextlevel = true}):changeFunc()
                self:close()
                -- g_manager:find("UILine"):
            end
        else
            local reader = tower_pb.MSG_TOWER_CHALLENGE_REQ()
            NetWorkManager.sendMsg(msg_pb.MSGID_TOWER_CHALLENGE_REQ,reader)
        end
    end
end

function UITowerEnd:onMessage(msgId, reader)
    if msgId == msg_pb.MSGID_TOWER_CHALLENGE_RESP and reader.returncode == 0 then
        if UITowerRun.isMonsterRun(reader.data) then
            local args = {
                fight_type = GameConst.FIGHT_TYPE_2000,
                battleData = UILine:getBattleData(reader),
                award = reader.award,
                fight_des = string.format(g_getStrById(179),string.format(g_getStrById(360),g_player.tower_process)),
                leftName = g_player.name,
                rightName = string.format(g_getStrById(360),g_player.tower_process)
            }
            g_openDlgWithName('UITowerRun', nil, args)
            self:close()
        else
            local battleData = UILine:getBattleData(reader)
            local fight_des = string.format(g_getStrById(179),string.format(g_getStrById(360),g_player.tower_process))
            FightCache.calFightTimes(battleData,GameConst.FIGHT_TYPE_2000,fight_des,g_player.name,string.format(g_getStrById(360),g_player.tower_process),reader.award,{})
            FightCache.setBattleData(battleData,1,1)
            if g_manager:find('UITower') then
                g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = GameConst.FIGHT_TYPE_2000,line_type = 2})
            else
                g_showTipsById(2095)
            end
            self:close()
        end
    end
end

function UITowerEnd:drawReward()
    local rewardData = self.award
    local layout = nil
    local num = 5
    local boder = 0 
    
    local rewardDataNum = #rewardData
    local needCenter = false
    if rewardDataNum < num then
        needCenter = true
    end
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
            local nitem = G_ItemAll:icon({configid = v.configid,netData = itemData})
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
        g_createListViewItem(self,self.ListView_reward,5,self.award,self.Panel_goods,handler(self,self.updateItem),#self.award)
    end
end

function UITowerEnd:updateItem(item)
    local Text_name = g_seekWidgetByName(item,"Text_name")
    local Panel_item = g_seekWidgetByName(item,"Panel_item")
    local nitem = G_ItemAll:icon({configid = item.data.configid,netData = {count = item.data.count},needCallBack = false})
    Text_name:setString(g_tab("TAB_Item",item.data.configid,"s_Name"))
    Panel_item:addChild(nitem)
end


return UITowerEnd