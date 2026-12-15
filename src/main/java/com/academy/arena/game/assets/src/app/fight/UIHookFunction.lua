local UIHookFunction = class("UIHookFunction",UIBase)

function UIHookFunction:onInit()
    self.csbPath = "res/ccs/UIHookFunction.csb"
    self:createNode()

    self.Button_daily = g_seekWidgetByName(self._root,"Button_daily",handler(self,self.openDaily))
    self.Button_rewards = g_seekWidgetByName(self._root,"Button_rewards",handler(self,self.rewards))
    self.Button_map = g_seekWidgetByName(self._root,"Button_map",handler(self,self.openMap))
    self.Button_offered = g_seekWidgetByName(self._root,"Button_offered",handler(self,self.offere))
    self.Panel_ant_man = g_seekWidgetByName(self._root,"Panel_ant_man")
    self.Image_ant_bg = g_seekWidgetByName(self._root,"Image_ant_bg",handler(self,self.openAnt))
    self.Button_pack_up = g_seekWidgetByName(self._root,"Button_pack_up",handler(self,self.OpenZoom))
    self.Button_pull_down = g_seekWidgetByName(self._root,"Button_pull_down",handler(self,self.OpenZoom)):hide()
    self.Text_map_level_name = g_seekWidgetByName(self._root,"Text_map_level_name")

    self.Panel_gift_time = g_seekWidgetByName(self._root,"Panel_gift_time",handler(self,self.gift))--:hide()
    if g_is_ios_check then
        self.Panel_gift_time:hide()
    end
    self.Panel_item = g_seekWidgetByName(self._root,"Panel_item")
    self.Text_get = g_seekWidgetByName(self._root,"Text_get"):setString(g_getStrById(138))
    self.Text_countdown = g_seekWidgetByName(self._root,"Text_countdown")
    self.Panel_get_effect = g_seekWidgetByName(self._root,"Panel_get_effect")
    self.nodes.Panel_level_reward.initposx = self.nodes.Panel_level_reward:getPositionX()
    self.nodes.Panel_level_reward.Moveposx = self.nodes.Panel_level_reward:getPositionX() + self.nodes.Panel_level_reward:getContentSize().width + 45
    self.lastId = 0

    self:addTouchEventListenerWithType(self.nodes.Button_hunter, function()
        if FightCache.battleData[GameConst.FIGHT_TYPE_1001] and g_manager:findMore("UILine",GameConst.FIGHT_TYPE_1001) then
            g_closeMoreDlgWithName("UILine",GameConst.FIGHT_TYPE_1001)
        end
        if FightCache.battleData[GameConst.FIGHT_TYPE_2003] then
            if g_manager:findMore("UILine",GameConst.FIGHT_TYPE_2003) then
                return
            end
            g_openDlgWithNameMore("UILine",DlgManager._view,{_type = GameConst.FIGHT_TYPE_2003,line_type = 1})
            return
        end

        g_openDlgWithName('UIHookHunter', DlgManager._ui)
    end)
    if FightCache.battleData[GameConst.FIGHT_TYPE_2003] then
        local gameEffect = GameEffect.createEffect(self,4,127,nil,nil,false,true)
        gameEffect:setPosition(self.nodes.Panel_hunter_effect:getContentSize().width/2, 0)
        gameEffect:addTo(self.nodes.Panel_hunter_effect)
        gameEffect:setAnimation(0,'animation',true)
        self.nodes.Panel_hunter_effect.effect = gameEffect
    end
    self.nodes.Panel_notice:hide()
    self.Button_Expedition = nil
    if self:getisExpeditionPass() then
         self.Panel_ant_man:show()
         self.Panel_ant_man.hidden = true
         self.nodes.Panel_Expedition:hide()
         self.nodes.Panel_Expedition_small:show()
         self.Button_Expedition = g_seekWidgetByName(self.nodes.Panel_Expedition_small,"Button_Expedition")
    else
         self.Panel_ant_man:hide()
         self.Panel_ant_man.hidden = false
         self.nodes.Panel_Expedition:show()
         self.nodes.Panel_Expedition_small:hide()
         self.Button_Expedition = g_seekWidgetByName(self.nodes.Panel_Expedition,"Button_Expedition")
    end
    if g_player.levelid >= g_tab('TAB_GlobleValue', 10344, 'Value') then
        self.nodes.Button_hunter:show()
    else
        self.nodes.Button_hunter:hide()
    end
    self:addReddot(self.__cname, self.nodes.Button_hunter, -16, -24, PlayerCache.reddotHookhunter, 1)

    self.Image_buff = g_seekWidgetByName(self._root,"Image_buff")
    self.Image_buff_icon = g_seekWidgetByName(self._root,"Image_buff_icon")
    self.Text_buff_times = g_seekWidgetByName(self._root,"Text_buff_times")
    self.Text_buff_des = g_seekWidgetByName(self._root,"Text_buff_des")
    if g_is_ios_check then
        if self.nodes.Panel_get_item and self.nodes.Panel_hero_reward then
            self.nodes.Panel_get_item:hide()
            self.nodes.Panel_hero_reward:show()
        end
    else
        self.nodes.Panel_hero_reward:show()
        self.nodes.Panel_get_item:hide()
        self:addTouchEventListenerWithType(self.nodes.Panel_hero_reward,handler(self, self.getExtraReward))
        self:addTouchEventListenerWithType(self.nodes.Panel_get_item,handler(self, self.showPassReward))
        self.Image_item = g_seekWidgetByName(self.nodes.Panel_get_item,"Image_item")
        self.Panel_item_effect = g_seekWidgetByName(self.nodes.Panel_get_item,"Panel_item_effect")
        self.Text_des = g_seekWidgetByName(self.nodes.Panel_get_item,"Text_des")
        self.Panel_hero = g_seekWidgetByName(self.nodes.Panel_get_item,"Panel_hero")
        self.Image_frame = g_seekWidgetByName(self.nodes.Panel_get_item,"Image_frame")
        self.Image_rhombus = g_seekWidgetByName(self.nodes.Panel_get_item,"Image_rhombus")
        self:addTouchEventListenerWithType(self.nodes.Panel_hero,handler(self, self.showPassReward))
    end
    -- self.Panel_artifact = g_seekWidgetByName(self._root,"Panel_artifact",handler(self,self.artifact))
    -- self.Text_artifact_num = g_seekWidgetByName(self.Panel_artifact,"Text_artifact_num")
    -- self.Panel_artifact_effect = g_seekWidgetByName(self.Panel_artifact,"Panel_artifact_effect")
    -- self.LoadingBar_artifact = g_seekWidgetByName(self.Panel_artifact,"LoadingBar_artifact")
    self.Button_rank = g_seekWidgetByName(self._root,"Button_rank",handler(self,self.openRank))

    self.Button_world_lv = g_seekWidgetByName(self._root,"Button_world_lv",handler(self,self.showWordlLv))
    self.Image_28 = g_seekWidgetByName(self._root,"Image_28")
    
    self.circleBar = g_createCircleLoadingBar(self.Image_28,"res/icon/UIMain/circle_process","res/icon/UIMain/circle_bg")

    self.Text_offered_num = g_seekWidgetByName(self._root,"Text_offered_num")
    -- self.Panel_Expedition = self.nodes.Panel_Expedition:clone()
    -- self.Button_Expedition = g_seekWidgetByName(self.Panel_Expedition,"Button_Expedition")
    -- self.nodes.ListView_left:addChild(self.Panel_Expedition)
    if g_player.levelid < g_tab("TAB_GlobleValue", 10344, 'Value') or g_player.exta_award_levelid < g_tab("TAB_GlobleValue",10346,"Value")  then
        self.Button_pack_up:hide()
        self.Button_pull_down:hide()
        self.nodes.ListView_left:hide()
    else
        self.nodes.ListView_left:show()
    end 
    self:DrawUI(true)
    self:updateLineReward()
    self:addReddot(self.__cname, self.Button_offered, -16, -24, AdventureCache.reddotRisks, 1)
    self:addReddot(self.__cname, self.nodes.Button_daily, -16, -24, MissionCache.reddotHookMain, 1) 
    self:PassRewardOrExpedition()
    self:showReddot()
    self:checkOpen()
end

function UIHookFunction:getisExpeditionPass()
    for i,v in ipairs(ExpeditionCache.level) do
        if v.progress ~= 100 then
            return false
        end
    end
    return true
end

function UIHookFunction:OpenZoom(sender)
    if sender == self.Button_pack_up then
        self.Button_pack_up:hide()
        self.Button_pull_down:show()
        self.Panel_Expedition:hide()
    else
        self.Button_pack_up:show()
        self.Button_pull_down:hide()
        self.Panel_Expedition:show()
    end
end

function UIHookFunction:drawOpenFuncTip()
    local Text_notice_unlock = g_seekWidgetByName(self.nodes.Panel_notice,"Text_notice_unlock")
    Text_notice_unlock:setString(g_getStrById(4694))
end

function UIHookFunction:PassRewardOrExpedition()
    if g_is_ios_check then
        self:addReddot(self.__cname, self.nodes.Button_rewards, -16, -24, PlayerCache.reddotPlanPass, 1, {tid = 1})
    else
        if g_player.exta_award_levelid >= g_tab("TAB_GlobleValue",10346,"Value") then
            self.nodes.Panel_level_reward:hide()
            self.nodes.Panel_notice:show()
            self:drawOpenFuncTip()
            local UIHookPassReward = g_manager:find("UIHookPassReward")
            if UIHookPassReward then
                g_closeDlgWithName("UIHookPassReward")
            end
        end
        self.Button_Expedition:getChildren()[1]:show()
        self.Button_Expedition:loadTextures("ui_hookfunction_103.png","ui_hookfunction_103.png","ui_hookfunction_103.png",1)
        -- if g_player.levelid < g_tab('TAB_ExpeditionLevel', 1, 'ClearLevel') then
        --     self.Button_Expedition:loadTextures("ui_hookfunction_105.png","ui_hookfunction_105.png","ui_hookfunction_105.png",1)
        --     self.Button_Expedition:getChildren()[1]:hide()
        -- end
        if g_player.levelid < g_tab("TAB_GlobleValue", 10344, 'Value') then
            self.Button_Expedition:hide()
            self.Button_Expedition.hidden = true
            if g_player.levelid >= g_tab("TAB_GlobleValue", 10346, 'Value') then
                self.nodes.Panel_notice:show()
                self.nodes.Panel_level_reward:setPositionX(self.nodes.Panel_level_reward.Moveposx)
                if self.nodes.Panel_hero_reward:isVisible() then
                    self.nodes.Panel_hero_reward:hide()
                    self.nodes.Panel_get_item:show()
                end
                self:drawOpenFuncTip()
            end
        -- elseif self.nodes.Panel_level_reward:isVisible()  then
        --     self.Button_Expedition:hide()
        --     self.Button_Expedition.hidden = true
        else
            self.nodes.Panel_notice:hide()
            self.Button_Expedition:show()
            self.Button_Expedition.hidden = false
            if self.nodes.Panel_level_reward:isVisible() then
                self.nodes.Panel_level_reward:setPositionX(self.nodes.Panel_level_reward.Moveposx)
            end
            -- self.Button_Expedition:setPositionX(self.nodes.Panel_level_reward:getPositionX())
        end 
        -- if self.nodes.Panel_level_reward:isVisible() then
        --     self.nodes.Button_hunter:setPositionX(self.nodes.Panel_level_reward:getPositionX() + self.nodes.Panel_level_reward:getContentSize().width/2 + 80)
        -- else
        --     self.nodes.Button_hunter:setPositionX(self.nodes.Panel_level_reward:getPositionX())
        -- end

        self:addTouchEventListenerWithType(self.Button_Expedition, function()
            -- if g_player.levelid < g_tab('TAB_ExpeditionLevel', 1, 'ClearLevel') then
            --     g_openTips(string.format(g_getStrById(3244), g_tab('TAB_ExpeditionLevel', 1, 'ClearLevel')))
            -- else
                g_openDlgWithName('UIExpedList', DlgManager._ui)
            -- end
        end)
        self:addReddot(self.__cname, self.Button_Expedition, -16, -24, ExpeditionCache.reddotChallenge, 2)
        self:addReddot(self.__cname, self.nodes.Button_rewards, -16, -24, function()
            local u_Activity = g_tab("TAB_Source", 164, 'u_Activity')
            return ActivityCache.allAcFundPush(u_Activity[1], u_Activity[2])
        end, 1, {tid = 1})
    end
end

function UIHookFunction:openAnt()
    if FightCache.battleData[GameConst.FIGHT_TYPE_2004] then
        if g_manager:findMore("UILine",GameConst.FIGHT_TYPE_2004) then
            return
        end
        g_openDlgWithNameMore("UILine",DlgManager._ui,{line_type = 33,_type = GameConst.FIGHT_TYPE_2004,back = true})
        return
    end 
    g_openDlgWithName("UIHookAntMan",DlgManager._ui)
end

function UIHookFunction:showPassReward()
    g_openDlgWithName("UIHookPassReward",nil)
end

function UIHookFunction:showWordlLv( ... )
    g_openDlgWithName("UIWorldLv",DlgManager._border)
end

function UIHookFunction:openRank()
    g_openDlgWithName("UILevelRank",nil,3)
end

function UIHookFunction:DrawUI(enter)
    --神器
    -- table.sort( ArtifactCache.artifact, function ( a,b )
    --     return g_sort_table_max(a,b,{"configid"})
    -- end )
    -- if #ArtifactCache.artifact >= 5 then
    --     self.Panel_artifact:hide()
    -- else
    --     for i,v in ipairs(g_tabSrc("TAB_Artifact")) do
    --         if #ArtifactCache.artifact > 0 then
    --             if i == ArtifactCache.artifact[1].configid + 1 then
    --                 self.cur_magic = v
    --                 self.cur_magic.configid = i
    --             end
    --         else
    --             if i == 1 then
    --                 self.cur_magic = v
    --                 self.cur_magic.configid = i
    --             end
    --         end
    --     end
    --     local magic_task = 0
    --     for i,v in ipairs(g_tabSrc("TAB_ArtifactOpen")) do
    --         if v.Groupid == self.cur_magic.configid then
    --             for k,m in ipairs(MissionCache.magic) do
    --                 if i == m.configid and m.status ~= 0 then
    --                     magic_task = magic_task + 1
    --                 end
    --             end
    --         end
    --     end
    --     -- print("-=-=-=-=-=-=-=-=-=-==-=--==-=-magic_task",magic_task)
    --     self.Panel_artifact_effect:removeAllChildren()
    --     self.artifact_effect = GameEffect.createEffect(self,3,self.cur_magic.RoleShapesID,nil,nil,false,false)
    --     self.artifact_effect:addTo(self.Panel_artifact_effect)
    --     self.artifact_effect:setPosition(self.Panel_artifact_effect:getContentSize().width/2,self.Panel_artifact_effect:getContentSize().height/2)
    --     self.artifact_effect:setAnimation(0,"holdon",true)
    --     self.artifact_effect:setScale(0.5)
    --     self.Text_artifact_num:setString(magic_task .."/".. 4)
    --     self.LoadingBar_artifact:setPercent(100*magic_task/4)
    -- end
     -- 通关送礼
    self.nextReward = 0
    self.ExtraDropid = 0
    for i,v in ipairs(g_tabSrc("TAB_Level")) do
        if v.ExtraDropid ~= 0 and v.id > g_player.exta_award_levelid then
            self.nextReward = v.id
            self.ExtraDropid = v.ExtraDropid
            break
        end
    end
    local isinline = false
    for i,v in ipairs(g_tabSrc('TAB_FightGround')) do
        if g_manager:findMore("UILine", v.id) then
            isinline = true
            break
        end
    end
    dump(isinline)
    if not isinline or enter then
        if self.nextReward == 0 or g_player.levelid < 1 then
            self.nodes.Panel_level_reward:hide()
            

        else
            if g_player.exta_award_levelid >= g_tab("TAB_GlobleValue",10346,"Value") then
                self.nodes.Panel_level_reward:hide()
                local UIHookPassReward = g_manager:find("UIHookPassReward")
                if UIHookPassReward then
                    g_closeDlgWithName("UIHookPassReward")
                end
            else
                self.nodes.Panel_level_reward:show()
            end
            self:DrawExtraReward()
        end
    end

    self.Text_map_level_name:setString(g_tab("TAB_Level",g_player.levelid, 's_Name'))
    -- self.circleBar:setPercentage(100 * ItemCache.getItemCount(8003)/g_tab("TAB_RoleExp",g_player.lv,"RiskValueLimit"))
    self:setBar()

    self.Text_offered_num:setString(ItemCache.getItemCount(8003))

    if g_now_time() > g_player.fast_start_time + g_player.fast_duration_sec then  --buffer小时
        self.Image_buff:hide()
    else
        if false then
             local extra = g_tab('TAB_ExtraAttributes', 1, 'u_AddAtt')
            local attra = g_tab('TAB_Attribute', extra[1][1])
            local str,senconds = g_getTimeLoadString(g_player.fast_start_time + g_player.fast_duration_sec)
            self.Text_buff_times:setString(str) 
            g_loadTextureByCode(self.Image_buff_icon, 'res/icon/UIAttribute/attribute_'..attra.Icon..'png',self)
            self.Image_buff:show()
         end   
       
    end
    self.Image_buff:hide()
end

function UIHookFunction:setBar()
    local num = 2000
    num = g_tab("TAB_RoleExp",g_player.lv,"RiskValueLimit") / 2
    self.circleBar:setPercentage(100 * ItemCache.getItemCount(8003)/g_tab("TAB_RoleExp",g_player.lv,"RiskValueLimit"))
    if ActivityCache.isOpen1013 then
        -- num = 1800
    end
    if g_is_ios_check then
    else
        self.nodes.Panel_offered_effect:removeAllChildren()
        if num <= ItemCache.getItemCount(8003) then
            local effect = GameEffect.createEffect(self,4,199,nil,nil,false)
            effect:addTo(self.nodes.Panel_offered_effect)
            effect:setPosition(self.nodes.Panel_offered_effect:getContentSize().width/2 + 2,self.nodes.Panel_offered_effect:getContentSize().height/2 - 2)
            effect:setAnimation(0,"animation",true)
        end
    end
end

function UIHookFunction:drawnNewReward(data)
    dump(data)
    if g_tab("TAB_Item",data.DropItemID,"ItemType") == 5001 then
        local moldeData = LocalData.getHeroBaseInfo(g_tab("TAB_Item",data.DropItemID,"HeroID"), g_tab("TAB_Item",data.DropItemID,"Star"))
        local Quality = moldeData.Quality or 1
        self.nodes.Image_item:hide()
        self.nodes.Panel_hero:removeAllChildren()
        local nItem = G_ItemAll:icon({configid = moldeData.HeroId,netData = {moldeData} })
        self.nodes.Panel_hero:addChild(nItem)
        self.Text_des:hide()
        self.Panel_hero:show()
        -- self.Image_frame:show()
        self.Image_rhombus:show()

    else
        if data and data.DropItemID then
            self.nodes.Image_item:show()
            self.nodes.Panel_hero:removeAllChildren()
            local nItem = G_ItemAll:icon({configid = data.DropItemID,netData = {count = data.MinDropNum} })
            self.nodes.Panel_hero:addChild(nItem)
            -- g_loadTextureByCode(self.nodes.Image_item,"res/icon/Item/item_"..g_tab("TAB_Item",data.DropItemID,"Icon")..".png",self)
        end
        self.Text_des:hide()
        self.Panel_hero:show()
        -- self.Image_frame:hide()
        self.Image_rhombus:show()
    end
    if self.Text_chat_info_content then
        self.Text_chat_info_content:removeFromParent()
        self.Text_chat_info_content = nil
    end
    
    if g_player.levelid >= self.nextReward then
        -- self.Text_des:setString(g_getStrById(138))
        if self.Text_chat_info_content then
            self.Text_chat_info_content:setString(g_getStrById(3363))
        else
            self.Text_chat_info_content , self.calWidth = g_createRichLabelByCopy(self.Text_des,g_getStrById(3363),OUTLINE_FLAG)
        end
        self.nodes.Panel_item_effect:removeAllChildren()
        self.effect39 = GameEffect.createEffect(self,4,39,nil,nil,false)
        self.effect39:addTo(self.nodes.Panel_item_effect)
        self.effect39:setPosition(self.nodes.Panel_item_effect:getContentSize().width/2,self.Panel_item_effect:getContentSize().height/2)
        self.effect39:setAnimation(0,"animation",true)
        -- self.Text_chat_info_content:setPositionY()
        
    else
        if self.effect39 then
            self.nodes.Panel_item_effect:removeAllChildren()
        end
        if self.Text_chat_info_content then
            self.Text_chat_info_content:setString(string.format(g_getStrById(3333),(self.nextReward - g_player.levelid)))
        else
            self.Text_chat_info_content , self.calWidth = g_createRichLabelByCopy(self.Text_des,string.format(g_getStrById(3333),(self.nextReward - g_player.levelid)),OUTLINE_FLAG)
        end

        -- self.Text_des:setString(string.format(g_getStrById(3333),(self.nextReward - g_player.levelid)))
        -- self.Text_des:setString(self.nextReward - g_player.levelid)
    end
if FAXINGNAME == "moya" and self.Text_chat_info_content then
        self.Text_chat_info_content:setContentSize(160,0)
        self.Text_chat_info_content:ignoreContentAdaptWithSize(false)
        self.Text_chat_info_content:formatText()
    end


end

function UIHookFunction:DrawExtraReward( ... )
    self.nodes.Text_reward_num:setString(string.format(g_getStrById(1264),g_player.levelid,self.nextReward))
    self.nodes.LoadingBar_reward:setPercent((g_player.levelid)/self.nextReward*100)


    local str = ""
    local str1 = ""
    local data = {}
    for i,v in ipairs(g_tabSrc("TAB_Drop")) do
        if v.DropID == self.ExtraDropid then
            data = v
        end
    end
    for i,v in ipairs(g_tabSrc("TAB_LevelPrice")) do
        if v.StoryGroup == self.nextReward then
            self.nodes.Image_show_word:loadTexture('ui_hookfunction_'..v.Picture1 ..'.png',1)
            local num = self.nextReward - g_player.levelid
            if num < 0 then
                num = 0
            end
            str = string.format(v.s_Des1,g_tab("TAB_Color",g_tab("TAB_Item",data.DropItemID,"Quality")+1,"s_Color"))
            str1 = string.format(v.s_Des2,self.nextReward - g_player.levelid,g_tab("TAB_Item",data.DropItemID,"s_Name"))
        end
    end
    if g_is_ios_check then
        
    else
        self:drawnNewReward(data)
    end


    
    
    if self.Text_reward_des then
        self.Text_reward_des:removeFromParent()
    end
    print("============================",str,g_tab("TAB_Item",data.DropItemID,"Quality"))
    self.Text_reward_des = g_createRichLabelByCopy(self.nodes.Text_reward_des,str,OUTLINE_FLAG)
    self.nodes.Panel_hero_effect:removeAllChildren()
    -- self.nodes.Panel_item_effect:removeAllChildren()
    if g_tab("TAB_Item",data.DropItemID,"ItemType") == 5001 then -- 英雄
        self.nodes.Image_item_show:hide()
        self.nodes.Panel_hero_effect:show()
        -- self.nodes.Panel_item_effect:hide()

        print("_+_+_+__+_+_+_+",data.DropItemID,g_tab("TAB_Item",data.DropItemID,"Star"))
        local moldeData = LocalData.getHeroBaseInfo(g_tab("TAB_Item",data.DropItemID,"HeroID"), g_tab("TAB_Item",data.DropItemID,"Star"))
        dump(moldeData)
        local effect = GameEffect.createEffect(self,0,moldeData.RoleShapesID, nil, nil, false, true)
        effect:setScale(0.3)
        effect:setPosition(cc.p(self.nodes.Panel_hero_effect:getContentSize().width / 2,0))
        effect:setAnimation(0,"holdon",true)
        effect:addTo(self.nodes.Panel_hero_effect)
    else                                       -- 物品
        self.nodes.Image_item_show:show()
        -- self.nodes.Panel_item_effect:show()
        self.nodes.Panel_hero_effect:hide()
        if data and data.DropItemID then
            g_loadTextureByCode(self.nodes.Image_item_show,"res/icon/Item/item_"..g_tab("TAB_Item",data.DropItemID,"Icon")..".png",self)
        end

        -- local effect = GameEffect.createEffect(self,4,63, nil, nil, false, true)
        -- -- effect:setScale(0.3)
        -- effect:setPosition(cc.p(self.nodes.Panel_item_effect:getContentSize().width / 2,0))
        -- effect:setAnimation(0,"animation",true)
        -- effect:addTo(self.nodes.Panel_item_effect)
    end


    if g_player.levelid >= self.nextReward then --可领取
        self.nodes.Button_pro_get:show()
        self.nodes.Panel_pro_reward:hide()
        self.nodes.Panel_bubble:hide()
        self:addTouchEventListenerWithType(self.nodes.Button_pro_get,handler(self, self.getExtraReward))
        if self.nodes.Button_pro_get.reddot then
            self.nodes.Button_pro_get.reddot:removeFromParent()
            self.nodes.Button_pro_get.reddot = nil
        end
        local image = nil
        image = g_createImage("res/icon/UIMain/push_tips.png")
        image:setPosition(self.nodes.Button_pro_get:getContentSize().width - 10,self.nodes.Button_pro_get:getContentSize().height - 10)
        self.nodes.Button_pro_get.reddot = image
        self.nodes.Button_pro_get.reddot:addTo(self.nodes.Button_pro_get)
    else
        self.nodes.Button_pro_get:hide()
        self.nodes.Panel_pro_reward:show()
        self.nodes.Panel_bubble:show()
        self:delayFunc(function ()
            self.nodes.Panel_bubble:hide()
        end,1.5)
        if g_tab("TAB_Item",data.DropItemID,"ItemType") == 5001 then
            self.nodes.Panel_level_reward.id = g_tab("TAB_Item",data.DropItemID,"HeroID")
        else
            if g_is_ios_check then
                g_showItemTips(self.nodes.Image_item_show,{configid = data.DropItemID})
            end
        end
        self:addTouchEventListenerWithType(self.nodes.Panel_level_reward,handler(self, self.showMessage))
    end

    local width = self.nodes.Text_bubble:getContentSize().width - 10
    local width_new = 0
    -- self.nodes.Text_bubble
    if self.nodes.Text_bubble_1 then
        self.nodes.Text_bubble_1:removeFromParent()
    end
    self.nodes.Text_bubble_1,width_new = g_createRichLabelByCopy(self.nodes.Text_bubble,str1)
    if width_new > width then
        self.nodes.Text_bubble_1:setContentSize(width,0)
        self.nodes.Text_bubble_1:ignoreContentAdaptWithSize(false)
        self.nodes.Text_bubble_1:formatText()
    end

end

function UIHookFunction:showMessage( sender )
    if g_level_id and g_level_id ~=999999  then
        print("=======----------------")
        g_level_id = g_level_id + 1
        -- g_overLevelLearn()
    else
        if g_tab("TAB_Item",sender.id,"ItemType") == 5001 then
            local heroData = LocalData.getHeroBaseInfo(sender.id, g_tab("TAB_Item",sender.id,"Star"))
            g_openDlgWithName("UIHandbook",DlgManager._ui,{selectRaceType = 1, starMod = heroData, isHide = true, allDatas = {heroData},single = true})
        else
            
        end
    end
    
end

function UIHookFunction:getExtraReward( ... )
    print("-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=",g_player.levelid,self.nextReward)
    if g_player.levelid >= self.nextReward and g_is_ios_check then
        NetWorkManager.sendMsg(msg_pb.MSGID_CHAPTER_EXTRAWARD_REQ)
    else
        self:showPassReward()
    end
end

function UIHookFunction:fightBtnHide( ... )
    -- if  g_player.lv <10 then
    --     self.Button_rewards:hide()
    -- else
    --     self.Button_rewards:show()    
    -- end
    -- if g_tab("TAB_Source",37,"NeedPlayerLv")+1 > g_player.lv then
    --     self.Button_daily:hide()
    -- else
    --     self.Button_daily:show()    
    -- end
    -- if g_tab("TAB_Source",11 ,"NeedPlayerLv")+1 > g_player.lv then
    --     self.Button_offered:hide()
    -- else
    --     self.Button_offered:show()  
    -- end
end

function UIHookFunction:checkOpen()
    if g_tab("TAB_Source",69,"NeedPlayerLv") > g_player.lv then
        self.Button_rewards:hide()
    else
        self.Button_rewards:show()    
    end
    dump(g_tab("TAB_Source",37,"NeedLevel"))
    if g_tab("TAB_Source",37,"NeedPlayerLv") > g_player.lv then
        self.Button_daily:hide()
    else
        self.Button_daily:show()    
    end
    if g_tab("TAB_Source",11 ,"NeedPlayerLv") > g_player.lv then
        self.Button_offered:hide()
    else
        self.Button_offered:show()  
    end

    if g_tab("TAB_Source",71 ,"NeedPlayerLv") > g_player.lv then
        self.Button_world_lv:hide()
    else
        self.Button_world_lv:show()
    end
    if g_tab("TAB_Source",26 ,"NeedPlayerLv") > g_player.lv then
        self.Button_rank:hide()
    else
        self.Button_rank:show()
    end
    
end

function UIHookFunction:openDaily()
    -- g_showTipsById(161)
    if g_player.lv < 6 then
        g_openTips(string.format( g_getStrById(7),6 ))
        return 
    end
    g_openDlgWithName("UIDaily",DlgManager._ui)
end

function UIHookFunction:rewards()
    -- if g_is_guide_task and not g_manager:find("UIGuildTask") then
    --     g_showListTips(1714)
    --     return 
    -- end
    -- if g_is_guide_task and  g_manager:findMore("UILine",1001) then
    --     g_showListTips(1714)
    --     return 
    -- end
    if g_is_ios_check then
        g_openDlgWithName("UIChapterRewardBox",DlgManager._border,{Type = 1})
    else
        g_openDlgWithName("UIWelfareTitle",DlgManager._ui,{guide = true, activityid = 1048,picture = 14, nolimit= {activityid = 1048,picture = 14}},9999)
    end
end

function UIHookFunction:openMap()
    -- g_showTipsById(161)
    g_openDlgWithName("UIMap",DlgManager._ui)
end

function UIHookFunction:offere()
    if g_tab("TAB_Source",11 ,"NeedPlayerLv") > g_player.lv then
        -- self.Button_rewards:hide()
        g_openTips(string.format(g_getStrById(1621),g_tab("TAB_Source",11,"NeedPlayerLv")))
        return 
    end
    -- if g_is_guide_task and not g_manager:find("UIGuildTask") then
    --     g_showListTips(1714)
    --     return 
    -- end
    -- if g_is_guide_task and  g_manager:findMore("UILine",1001) then
    --     g_showListTips(1714)
    --     return 
    -- end
    
    if GAME_NAME == "xiyou" then
        g_openDlgWithName("UIRisks")
    else
        g_openDlgWithName("UIRisks",DlgManager._window)
    end
end

function UIHookFunction:gift()
    g_openDlgWithName("UILineReward",DlgManager._window)
end

function UIHookFunction:artifact()
    -- g_showTipsById(161)
     g_openDlgWithName("UIMagic",DlgManager._ui,{})
end

function UIHookFunction:update( ... )
    self:updateLineReward()
    if not g_tab("TAB_Level",g_player.levelid + 1, 's_Name') then
        self.Text_map_level_name:setString(g_getStrById(1677))
    else
        self.Text_map_level_name:setString(g_tab("TAB_Level",g_player.levelid + 1, 's_Name'))
    end

    if g_now_time() < g_player.fast_start_time + g_player.fast_duration_sec and false then
        local extra = g_tab('TAB_ExtraAttributes', 1, 'u_AddAtt')
        local attra = g_tab('TAB_Attribute', extra[1][1])
        self.Text_buff_des:setString(attra.s_Describe..'+'.. string.format("%.2f", extra[1][2] / 100)..'%') -- math.floor(extra[1][2] / 100)
        g_loadTextureByCode(self.Image_buff_icon, 'res/icon/UIAttribute/attribute_'..attra.Icon..'png',self)
        local str,senconds = g_getTimeLoadString(g_player.fast_start_time + g_player.fast_duration_sec)
        self.Text_buff_times:setString(str) 
        self.Image_buff:show()
    elseif self.Image_buff:isVisible() then
        if g_player.fast_start_time + g_player.fast_duration_sec < g_now_time() then
            self.Image_buff:hide()
        else
            local str,senconds = g_getTimeLoadString(g_player.fast_start_time + g_player.fast_duration_sec)
            self.Text_buff_times:setString(str) 
        end
    end

    self.Text_offered_num:setString(ItemCache.getItemCount(8003))

    if GAME_NAME == "xiyou" then
        if g_manager:findMoreAny("UILine") then
            self:setPositionY(-40)
        else
            self:setPositionY(0)
        end
    end

    if self.Button_Expedition and not self.Button_Expedition.hidden then
        if g_manager:findMore('UILine', 1001) then
            if self.Button_Expedition:isVisible() then
                self.Button_Expedition:hide()
                self.nodes.Text_end:hide()
            end
        elseif not self.Button_Expedition:isVisible() then
            self.Button_Expedition:show()
            self.nodes.Text_end:show()
        end
    end
    if self.Panel_ant_man and self.Panel_ant_man.hidden then
        if g_manager:findMore('UILine',1001) then
            if self.Panel_ant_man:isVisible() then
                self.Panel_ant_man:hide()
            end
        elseif not self.Panel_ant_man:isVisible() then
            self.Panel_ant_man:show()
        end
    end
    if FightCache.battleData[GameConst.FIGHT_TYPE_1001] then
        -- self.nodes.Button_hunter:hide()
        if self.nodes.Button_hunter:isVisible() then
            self.nodes.Button_hunter:show()
        end
    elseif g_player.levelid >= g_tab('TAB_GlobleValue', 10344, 'Value') then
        self.nodes.Button_hunter:show()
    end

    if self.nodes.Panel_hunter_effect.effect and not FightCache.battleData[GameConst.FIGHT_TYPE_2003] then
       local effect =  self.nodes.Panel_hunter_effect.effect
       effect:removeFromParent()
       self.nodes.Panel_hunter_effect.effect = nil
    elseif not self.nodes.Panel_hunter_effect.effect and FightCache.battleData[GameConst.FIGHT_TYPE_2003] then
        local gameEffect = GameEffect.createEffect(self,4,127,nil,nil,false,true)
        gameEffect:setPosition(self.nodes.Panel_hunter_effect:getContentSize().width/2, 0)
        gameEffect:addTo(self.nodes.Panel_hunter_effect)
        gameEffect:setAnimation(0,'animation',true)
        self.nodes.Panel_hunter_effect.effect = gameEffect
    end
end

function UIHookFunction:updateLineReward()
    if not PlayerCache.onlinetime then
        return
    end

    if not PlayerCache.onlinetimeflag then
        return
    end

    if self.Panel_gift_time and not self.Panel_gift_time:isVisible() then
        return
    end
    local id = 0
    local time = PlayerCache.getOnlineTime()
    for i,v in ipairs(g_tabSrc("TAB_HangupTime")) do  --找到下一个倒计时id
        if time < v.Time then
            id = v.id
            break
        end
        if time >= v.Time and not g_isFinishByIndex(PlayerCache.onlinetimeflag,i) then
            ishaveReward = true
            id = v.id
            break
        end
    end

    if id == 0 then
        local ishaveReward = false
        for i,v in ipairs(g_tabSrc("TAB_HangupTime")) do
            if time >= v.Time and not g_isFinishByIndex(PlayerCache.onlinetimeflag,i) then
                ishaveReward = true
                break
            end
        end
        if ishaveReward then
            id = #g_tabSrc("TAB_HangupTime")
            self.Panel_gift_time:show()
        else
            self.Panel_gift_time:hide()
            return
        end
    end

    local data = g_tab("TAB_HangupTime",id)

    local str = self:getLeaveTime(data.Time - time)
    self.Panel_get_effect:removeAllChildren()
    if self.lastId ~= id then
        self.lastId = id
        local itemData = {}
        itemData.count = data.u_Itemid[2]
        itemData.star = g_tab("TAB_Item", data.u_Itemid[1], 'Star')
        self.Panel_item:removeAllChildren()
        -- local nitem = G_ItemAll:icon({configid = data.u_Itemid[1],netData = itemData})
        -- self.Panel_item:addChild(nitem)
        if g_tab("TAB_Item",data.u_Itemid[1],"ItemType") == 5001 then
            local baseInfo = LocalData.getHeroBaseInfo(data.u_Itemid[1], g_tab("TAB_Hero",data.u_Itemid[1],'InitialStar'))
            g_loadTextureByCode(self.nodes.Image_3, 'res/icon/HeroRoundHead/heroroundhead_'..baseInfo.RoleShapesID..'.png', self)
        else
            if g_is_ios_check and (FAXINGNAME == "kaibu2" or FAXINGNAME == "kaibu3" or FAXINGNAME == "kaibu4" or FAXINGNAME == "kaibu6") then
            else
                g_loadTextureByCode(self.nodes.Image_3,"res/icon/Item/item_"..data.u_Itemid[1]..'.png',self)
            end
        end
        
        if GAME_NAME == "xiyou" then
            g_seekWidgetByName(self.Panel_item,"Image_bg"):hide()
        end
    end
    self:remReddot(self.nodes.Panel_gift_time)
    if str == "" then
        if self.effect then
        else
            if GAME_NAME == "xiyou" then
                self.effect = GameEffect.createEffect(self,4,35,nil,nil,false)
                self.effect:addTo(self.Panel_get_effect)
                self.effect:setPosition(self.Panel_get_effect:getContentSize().width/2,self.Panel_get_effect:getContentSize().height/2)
                self.effect:setAnimation(0,"animation",true)
            else
                -- self.effect = GameEffect.createEffect(self,4,39,nil,nil,false)
            end
        end
        self.Text_countdown:hide()
        self:addReddot(self.__cname, self.nodes.Panel_gift_time, -16, -24, nil, 1,nil, nil, 'noinsert')
        self:showReddot()
        self.Text_get:show()
    else
        if self.effect then
            self.effect = nil
            self.Panel_get_effect:removeAllChildren()
        end
        self.Text_countdown:show()
        
        self.Text_get:hide()
    end
    self.Text_countdown:setString(str)
end

function UIHookFunction:artifactShow()
    -- if self.Panel_artifact:isVisible() then
    --     self.Panel_artifact:hide()
    -- else
    -- if #ArtifactCache.artifact < 5 then
    --     self.Panel_artifact:show()    
    -- end
    self:DrawUI()
    -- end
    
end

function UIHookFunction:artifactHide()
    -- if self.Panel_artifact:isVisible() then
    --     self.Panel_artifact:hide()
    -- else
    if g_is_ios_check then
        self.nodes.Panel_level_reward:hide()  
        self.nodes.Panel_get_item:hide()
        self.nodes.Text_des:hide()
        self.nodes.Panel_gift_time:hide()
    else
        if g_manager:findMore("UILine",GameConst.FIGHT_TYPE_1001) or FightCache.battleData[GameConst.FIGHT_TYPE_1001] then
            self.nodes.Panel_hero_reward:hide()
            self.nodes.Panel_get_item:show()
            self.nodes.Panel_notice:hide()
            if not self.nodes.Button_hunter:isVisible() then
                self.nodes.Panel_level_reward:setPositionX(self.nodes.Panel_level_reward.initposx)
            end
            if g_player.exta_award_levelid >= g_tab("TAB_LevelPrice",#g_tab("TAB_LevelPrice"),"StoryGroup") then
                self.nodes.Panel_get_item:hide()
            end
        end
    end
end

function UIHookFunction:getLeaveTime(leaveSecond)
    local str = ""

    local senconds = leaveSecond
    local day = math.floor(senconds/(24*60*60))
    local hour = math.floor((senconds - day*24*60*60)/(60*60))
    local min = math.floor((senconds - day*24*60*60 - hour*60*60)/60)
    senconds = math.floor(senconds - day*24*60*60 - hour*60*60 - min*60)
    if day > 0 then
        str = string.format("%s%s%s%s%s%s", day, g_getStrById(403),hour,g_getStrById(404), min,g_getStrById(405))
    elseif day == 0 and hour>0 then
        str = string.format("%s%s%s%s", hour, g_getStrById(404),min,g_getStrById(405))
    elseif day == 0 and hour ==0 and min > 0 then
        str = string.format("%s%s%s%s", min, g_getStrById(405),senconds,g_getStrById(406))
    elseif day == 0 and hour ==0 and min == 0 and senconds>0 then
        str = string.format("%s%s", senconds, g_getStrById(406))
    else
        str = ""
    end
    return str
end

function UIHookFunction:onMessage(msgid, reader)
    if msgid == msg_pb.MSGID_CHAPTER_EXTRAWARD_RESP then
        if reader.returncode == 0 then
                print("_+_+_+_+_+_+_+_+_+_+_+_+_+",#reader.award)
            for i,v in ipairs(reader.award) do
                if g_tab("TAB_Item",v.configid,"ItemType") == 5001 then
                    if GAME_NAME == "xiyou" then
                        g_openDlgWithName("UICallShow",nil,{heroconfigIds = {g_tab("TAB_Item",v.configid,"HeroID"),Star = g_tab("TAB_Item",v.configid,"Star")},callType = 3})
                    else
                        g_openDlgWithName("UICallNew",nil,{HeroID = g_tab("TAB_Item",v.configid,"HeroID"),Star = g_tab("TAB_Item",v.configid,"Star")})
                    end
                else
                    g_award(reader)
                end
            end
            -- self.circleBar:setPercentage(100 * ItemCache.getItemCount(8003)/g_tab("TAB_RoleExp",g_player.lv,"RiskValueLimit"))
            self:setBar()
            self.Text_offered_num = g_seekWidgetByName(self._root,"Text_offered_num")
            self:DrawUI()
            self:PassRewardOrExpedition()
            self:DrawExtraReward()
            self:artifactHide()
        end
    elseif msgid == msg_pb.MSGID_CHAPTER_FAST_RESP then
        self:setBar()
    elseif msgid ==  msg_pb.MSGID_BOX_AWARD_RESP then
        self:setBar()
    end
end

return UIHookFunction