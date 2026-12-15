local UIAllHeroWin = class("UIAllHeroWin",UIBase)

function UIAllHeroWin:onInit( ... )
    self.csbPath = "res/ccs/UIAllHeroWin.csb"
    self:createNode()

    self.fight_type = self._args.fight_type
    self.moreUIType = self._args.fight_type
    self.battleData = self._args.battleData

    self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.closeUI))

    self.Panel_one = g_seekWidgetByName(self._root,"Panel_one")
    self.Panel_two = g_seekWidgetByName(self._root,"Panel_two"):hide()

    self.Panel_goods = g_seekWidgetByName(self._root,"Panel_goods")

    self.Panel_win_effect = g_seekWidgetByName(self._root,"Panel_win_effect")

    local effect  = GameEffect.createEffect(self,4,7,nil,nil,false,false)
    effect:addTo(self.Panel_win_effect)
	effect:setPosition(self.Panel_win_effect:getContentSize().width/2,self.Panel_win_effect:getContentSize().height/2)
	if tonumber(CompetitionCache.result) == 1 then
        effect.effect:setAnimation(0,"animation_2",false)
        AudioUtils.playEffect("win") 
    else
        effect.effect:setAnimation(0,"animation_3",false)
        AudioUtils.playEffect("lose")    
    end

    self.Text_title = g_seekWidgetByName(self._root,"Text_title")
    
    g_createRichLabelByCopy(self.Text_title,g_getStrById(2804))

    self.Image_icon_one = g_seekWidgetByName(self.Panel_one,"Image_icon")
    self.Text_jifen_one = g_seekWidgetByName(self.Panel_one,"Text_jifen")
    self.Image_up_one = g_seekWidgetByName(self.Panel_one,"Image_up")
    self.Text_up_one = g_seekWidgetByName(self.Panel_one,"Text_up")
    self.Text_level_one = g_seekWidgetByName(self.Panel_one,"Text_level")
    self.Text_fen_one = g_seekWidgetByName(self.Panel_one,"Text_fen")


    self.Image_icon_two = g_seekWidgetByName(self.Panel_two,"Image_icon")
    self.Image_icon_two_1 = g_seekWidgetByName(self.Panel_two,"Image_icon_0")
    self.Text_level_two = g_seekWidgetByName(self.Panel_two,"Text_level")
    self.Text_level_0_two = g_seekWidgetByName(self.Panel_two,"Text_level_0")
    self.Text_jifen_two = g_seekWidgetByName(self.Panel_two,"Text_jifen")
    self.Text_fen_two = g_seekWidgetByName(self.Panel_two,"Text_fen")
    self.Image_up_two = g_seekWidgetByName(self.Panel_two,"Image_up")
    self.Text_up_two = g_seekWidgetByName(self.Panel_two,"Text_up")
    self.Text_player_num = g_seekWidgetByName(self.Panel_two,"Text_player_num")

    self.Button_data = g_seekWidgetByName(self._root,"Button_data",handler(self,self.showFightData))
    self.Text_close_time = g_seekWidgetByName(self._root,"Text_close_time")
    self.ListView_reward = g_seekWidgetByName(self._root,"ListView_reward")
    self.Panel_goods = g_seekWidgetByName(self._root,"Panel_goods")
    self.Button_sure = g_seekWidgetByName(self._root,"Button_sure",handler(self,self.closeUI))
    self.Button_next = g_seekWidgetByName(self._root,"Button_next",handler(self,self.next))
    self.isChange = false
    self.isUp = false
    self.LoadingBar_exp = g_seekWidgetByName(self._root,"LoadingBar_exp")
    self.Text_exp_num = g_seekWidgetByName(self._root,"Text_exp_num")
    self.award = {}
    -- dump(self._args.award)
    if self._args.award then
        for i,v in ipairs(self._args.award) do
            local data = {}
            data.award_type = v.award_type
            data.id = v.id
            data.configid = v.configid
            data.count = v.count
            table.insert(self.award,data)
        end
    end

    local time = g_tab("TAB_GlobleValue",10001,"Value")
    self.endtime = time + g_now_time()
    local delay = cc.DelayTime:create(time)
    local cal = cc.CallFunc:create(function ( ... )
        if not g_manager:find("UIWeakGuide") then
            self:closeUI()
        end
        
    end)
    self:runAction(cc.Sequence:create(delay,cal))


    self:setArenaIcon()
    self:drawList()
end

function UIAllHeroWin:setArenaIcon(  )
    -- CompetitionCache.fightRank = reader.rank
    -- CompetitionCache.fightOldRank = reader.oldrank
    -- CompetitionCache.score = reader.score
    -- CompetitionCache.oldScore = reader.oldscore

    local id = CompetitionCache.getMyRank(CompetitionCache.battleScore)
    local oldId = CompetitionCache.getMyRank(CompetitionCache.battleOldscore)
    local data = g_tab("TAB_NationalArena",id)
    local oldData = g_tab("TAB_NationalArena",oldId)

    self.Text_exp_num:setString(CompetitionCache.battleScore.."/"..data.u_RankLv[2])
    self.LoadingBar_exp:setPercent(CompetitionCache.battleScore/data.u_RankLv[2]*100)
    if id ~= oldId then
        NetWorkManager.sendMsg(msg_pb.MSGID_COMPETITION_INFO_REQ)
        self.Panel_one:hide()
        self.Panel_two:show()
        self.isChange = true
        g_loadTextureByCode(self.Image_icon_two,"res/icon/UIAllHeroFight/allherofight_"..oldData.ShowPic..".png",self)
        g_loadTextureByCode(self.Image_icon_two_1,"res/icon/UIAllHeroFight/allherofight_"..data.ShowPic..".png",self)

        self.Text_level_two:setString(oldData.s_Name)
        self.Text_level_0_two:setString(data.s_Name)
        self.Text_fen_two:setString(CompetitionCache.battleScore)
        local changeScore = CompetitionCache.battleScore -CompetitionCache.battleOldscore
        self.Text_up_two:setString(CompetitionCache.battleScore -CompetitionCache.battleOldscore)
        self.Text_player_num:setString( CompetitionCache.scoreInfo[oldId].num )

        if changeScore > 0 then
            self.Image_up_two:loadTexture("common_209.png",1)
            self.Text_up_two:setColor(g_convertColor("#81D318"))
            self.isUp = true
        elseif changeScore < 0 then
            self.Image_up_two:loadTexture("common_210.png",1)
            self.Text_up_two:setColor(g_convertColor("#FF2C5E"))

        end
        self.isChangeFloor = true
       
    else
        self.Panel_one:show()
        self.Panel_two:hide()
        g_loadTextureByCode(self.Image_icon_one,"res/icon/UIAllHeroFight/allherofight_"..data.ShowPic..".png",self)
        self.Text_level_one:setString(data.s_Name)
        self.Text_fen_one:setString(CompetitionCache.battleScore)
        local changeScore = CompetitionCache.battleScore -CompetitionCache.battleOldscore
        self.Text_up_one:setString(CompetitionCache.battleScore -CompetitionCache.battleOldscore)
        if changeScore > 0 then
            self.Image_up_one:loadTexture("common_209.png",1)
            self.Text_up_one:setColor(g_convertColor("#81D318"))
        elseif changeScore < 0 then
            self.Image_up_one:loadTexture("common_210.png",1)
            self.Text_up_one:setColor(g_convertColor("#FF2C5E"))
        end
    end
end

function UIAllHeroWin:closeUI( ... )
    if self.isChange then
        if g_manager:find("UIAllHeroFight") then
            g_manager:find("UIAllHeroFight"):jumpAction(self.isUp)
        end
    end
    self:close()
end

function UIAllHeroWin:drawList( ... )
    local rewardData = self.award
    local layout = nil
    local num = 4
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
function UIAllHeroWin:next()
    -- g_openDlgWithName("UIAllHeroFightLoading",DlgManager._border)
    if CompetitionCache.count == 0 then
        local buyCost = g_tab("TAB_PurchaseTimes",17,"u_Price")       
        g_openDlgWithName("UISureAgain",DlgManager._tips):setData(string.format( g_getStrById(2433),8002,buyCost[CompetitionCache.buyCount+1]),function( ... )
            if CompetitionCache.canBuyCount > 0 then
                if ItemCache.getItemCount(8002) >= buyCost[CompetitionCache.buyCount+1] then
                    self.isFight = true
                    NetWorkManager.sendMsg(msg_pb.MSGID_COMPETITION_BUY_REQ)
                    g_openDlgWithName('UIAllHeroFightLoading')
                else
                    g_showItemNotEnough(8002)
                end
            else
                g_showTipsById(1731)    
            end
            
        end,nil,1)
    else
        g_openDlgWithName('UIAllHeroFightLoading')
    end
    self:close()
end

function UIAllHeroWin:updateItem(item)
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
function UIAllHeroWin:showFightData()
    g_openDlgWithName("UIFightData",DlgManager._tips,{notes = self.battleData.notes,leftName = self.leftName,rightName = self.rightName,battleid = CompetitionCache.battleids[#CompetitionCache.battleids]})
end
function UIAllHeroWin:update()
    local leveTime = math.floor(self.endtime - g_now_time())
    if leveTime <= 0 then
        self.Text_close_time:hide()
        leveTime = 1
    end
    local str = string.format(g_getStrById(178),leveTime)
    self.Text_close_time:setString(str)
    if self.isChangeFloor then
        if g_manager:find("UIAllHeroFight") then
            self.isChangeFloor = false
            g_manager:find("UIAllHeroFight"):scrollByIndex(self.isUp)
            g_manager:find("UIAllHeroFight"):setActionPos(self.isUp)
        end
    end
end
return UIAllHeroWin