local UIWin = class("UIWin",UIBase)

function UIWin:onInit()
    self.csbPath = "res/ccs/UIWin.csb"
    self:createNode()
    g_closeDlgWithName("UILevelUp")
    self.u_delayTime = 0.5 + g_now_time()
    self.fight_type = self._args.fight_type
    self.moreUIType = self._args.fight_type
    self.battleData = self._args.battleData
    self.fightGround = g_tab('TAB_FightGround', self.fight_type)
    if not g_tab('TAB_FightGround', self.fight_type, 'ShowDamage') then
        print('FightGround没找到：', self.fight_type)
        self:hide()
    end
    -- dump(self._args)
    g_checkNeedGuildTask()

    -- if g_main_task_id ~= 5061 then
        g_cheackNeedWeekGuide()
        -- print("UIWin--------------------------------------",g_main_task_id)
    -- end
    -- self.award = self._args.award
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
    self.nodes.Text_fightend:hide()
    if #self.award == 0 then
        self.nodes.Text_des:hide()
        self.nodes.Image_Sure_Gg:setContentSize(self.nodes.Image_Sure_Gg:getContentSize().width,self.nodes.Image_Sure_Gg:getContentSize().height/4*3)
        self.nodes.Button_sure:setPositionY(self.nodes.Button_sure:getPositionY() + self.nodes.Image_Sure_Gg:getContentSize().height/4 )
        self.nodes.Button_next:setPositionY(self.nodes.Button_next:getPositionY() + self.nodes.Image_Sure_Gg:getContentSize().height/4 )
        self.nodes.Text_next_limit:setPositionY(self.nodes.Text_next_limit:getPositionY() + self.nodes.Image_Sure_Gg:getContentSize().height/4)
        self.nodes.Text_close_time:setPositionY(self.nodes.Text_close_time:getPositionY() + self.nodes.Image_Sure_Gg:getContentSize().height/4 )
        if self.fight_type == GameConst.FIGHT_TYPE_2002 then
            self.nodes.Text_fightend:show()
            self.nodes.Text_fightend:setString(string.format(g_getStrById(2192),self._args.leftName))
        end
    end
    if g_tab("TAB_Level",g_player.levelid,"ChapterId") ~= g_tab("TAB_Level",g_player.levelid - 1,"ChapterId") then
        self.jumpchapter = true
    end 
    if self.fight_type == GameConst.FIGHT_TYPE_1001 then
        local OpenLevel = g_tab("TAB_Level",g_player.levelid + 1,"OpenLevel")
        local samChapterId = g_tab("TAB_Level",g_player.levelid,"ChapterId") == g_tab("TAB_Level",g_player.levelid - 1,"ChapterId") --不同章节只可查看下一章
        if samChapterId and OpenLevel and g_player.lv >= OpenLevel then
            self:addTouchEventListenerWithType(self.nodes.Button_next, handler(self, self.nextLevel))
            if g_player.lv < g_tab("TAB_GlobleValue", 10148, 'Value') then
                self.nodes.Text_next_limit:hide()
                self.nodes.Button_next:hide()
                self.nodes.Button_sure:setPositionX(display.width / 2)
            else
                self.nodes.Button_next:setBright(true)
                self.nodes.Text_next_limit:hide()
            end
        else
            self.nodes.Button_next:hide()
            self.nodes.Text_next_limit:hide()
            self.nodes.Button_sure:setPositionX(display.width / 2)
        end
    elseif self.fight_type == GameConst.FIGHT_TYPE_2003 then
        self:addTouchEventListenerWithType(self.nodes.Button_next, handler(self, self.nextLevel))
        if PlayerCache.htrialRecord.floor - 1 >= #g_tabSrc('TAB_HunterTrial') then
            self.nodes.Text_next:setString(g_getStrById(1677))
            g_gray(self.nodes.Button_next)
        end
        self.nodes.Text_next_limit:hide()
    elseif self.fight_type == GameConst.FIGHT_TYPE_2004 then
        if g_player.antKingLevel > #g_tab("TAB_HunterAnt") then
            self.nodes.Button_next:hide()
            self.nodes.Text_next_limit:hide()
            self.nodes.Button_sure:setPositionX(display.width / 2)
        else
            self:addTouchEventListenerWithType(self.nodes.Button_next, handler(self, self.nextLevel))
            self.nodes.Button_next:setBright(true)
            self.nodes.Text_next_limit:hide()
        end
    else
        self.nodes.Button_next:hide()
        self.nodes.Text_next_limit:hide()
        self.nodes.Button_sure:setPositionX(display.width / 2)
    end

    if g_manager:find("UIWeakGuide") or g_manager:find("UIGuide") then
        self.nodes.Button_next:hide()
        self.nodes.Text_next_limit:hide()
        self.nodes.Button_sure:setPositionX(display.width / 2)
        self.nodes.Button_data:hide()
    end
    
    self.fight_des = self._args.fight_des
    self.leftName = self._args.leftName
    self.rightName = self._args.rightName

    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.closeUI))
    g_seekWidgetByName(self._root,"Button_sure",handler(self,self.closeUI))
    if g_tab("TAB_Level",g_player.levelid,"ChapterId") ~= g_tab("TAB_Level",g_player.levelid - 1,"ChapterId") and self.fight_type == GameConst.FIGHT_TYPE_1001 then
        self.nodes.Text_sure:setString(g_getStrById(1882))
        if g_manager:find("UIWeakGuide") then
            g_main_task_id = 0
            g_closeDlgWithName("UIWeakGuide")
        end    
    end
    self.Image_hero_mvp = g_seekWidgetByName(self._root,"Image_hero_mvp")
    self.Text_hero_mvp = g_seekWidgetByName(self._root,"Text_hero_mvp")
    self.Text_mvp_des = g_seekWidgetByName(self._root,"Text_mvp_des")
    self.Text_mvp_fight_num = g_seekWidgetByName(self._root,"Text_mvp_fight_num")
    self.Panel_mvp_effect = g_seekWidgetByName(self._root,"Panel_mvp_effect")
    self.Panel_win_effect = g_seekWidgetByName(self._root,"Panel_win_effect")

    self.Button_data = g_seekWidgetByName(self._root,"Button_data",handler(self,self.showFightData))

    self.Text_fight_fun = g_seekWidgetByName(self._root,"Text_fight_fun")

    self.Text_my_lv = g_seekWidgetByName(self._root,"Text_my_lv")
    self.Image_head = g_seekWidgetByName(self._root,"Image_head")
    g_setPlayerIcon(self,self.Image_head, g_player.configid, g_player.head_frame)
    self.ListView_reward = g_seekWidgetByName(self._root,"ListView_reward")
    self.Panel_goods = g_seekWidgetByName(self._root,"Panel_goods")
    self.Text_close_time = g_seekWidgetByName(self._root,"Text_close_time")
    self.Text_des = g_seekWidgetByName(self._root,"Text_des")
    self.Text_data = g_seekWidgetByName(self._root,"Text_data")
    self.LoadingBar_exp = g_seekWidgetByName(self._root,"LoadingBar_exp")
    self.Text_exp_num = g_seekWidgetByName(self._root,"Text_exp_num")

    local effect = GameEffect.createEffect(self,4,7,nil,nil,false)
    effect:setPosition(self.Panel_win_effect:getContentSize().width/2,self.Panel_win_effect:getContentSize().height/2)
    effect:setAnimation(0,"animation_2",false)
    effect:addTo(self.Panel_win_effect)

    self.mvpeffect = GameEffect.createEffect(self,4,17,nil,nil,false)
    self.mvpeffect:setPosition(self.Panel_mvp_effect:getContentSize().width/2,self.Panel_mvp_effect:getContentSize().height/2)
    self.mvpeffect:setAnimation(0,"animation",false)
    self.mvpeffect:addTo(self.Panel_mvp_effect)
    local time = g_tab("TAB_GlobleValue",10001,"Value")
    self.endtime = time + g_now_time()
    local delay = cc.DelayTime:create(time)
    local cal = cc.CallFunc:create(function ( ... )
        if not g_manager:find("UIWeakGuide") then
            self:closeUI()
        end
        
    end)
    self:runAction(cc.Sequence:create(delay,cal))

     if self._args.syslink == 'dueldisk' then
         self.nodes.Text_fightend:show()
         self.fight_des = g_tab('TAB_PurgatoryTower', g_tab('TAB_DueldiskOpen', 4, 'u_Param')[2], 's_Name')
        self.nodes.Text_fightend:setString(g_getStrById(3412))
    end

    if self.fight_type == GameConst.FIGHT_TYPE_1001 then
        local str = ""
        self.nextReward = 0
        self.ExtraDropid = 0
        local data = {}
        for i,v in ipairs(g_tabSrc("TAB_Level")) do
            if v.ExtraDropid ~= 0 and v.id > g_player.exta_award_levelid then
                self.nextReward = v.id
                self.ExtraDropid = v.ExtraDropid
                break
            end
        end
        if self.nextReward == 0 then
            self.Text_fight_fun:setString(self.fight_des)
        else
            local data = {}
            for i,v in ipairs(g_tabSrc("TAB_Drop")) do
                if v.DropID == self.ExtraDropid then
                    data = v
                end
            end
            if g_player.levelid >= self.nextReward then
                str = string.format(g_getStrById(1821),g_tab("TAB_Item",data.DropItemID,"s_Name"))
            else
                str = string.format(g_getStrById(1820),self.nextReward - g_player.levelid,g_tab("TAB_Item",data.DropItemID,"s_Name"))
            end
            self.richtext,calWidth = g_createRichLabelByCopy(self.Text_fight_fun,str)
            self.richtext:hide()
        end
    else
        self.Text_fight_fun:setString(self.fight_des)
    end
    self.Text_fight_fun:hide()
    self.Panel_goods = g_seekWidgetByName(self._root,"Panel_goods")
    self.Text_my_lv:setString("Lv "..g_player.lv)
    self.ListView_reward = g_seekWidgetByName(self._root,"ListView_reward")
    self:drawReward()
    self:drawMvp()
    self:drawExp()
    if #self.award == 0 then
        self.nodes.Text_des:hide()
    end
    if self.fightGround.ShowMVP == 1 then
        self._actions:play("move",false)
        self.nodes.Panel_mvp:show()
    else
        self.nodes.Panel_mvp:hide()
    end
    AudioUtils.playEffect('win')

    if g_city_activity and g_manager:find("UICityActivity") then
        g_city_activity:openFirstActivity()
    end


    if GAME_NAME == "xiyou" then
        self.Panel_mvp_hero = g_seekWidgetByName(self._root,"Panel_mvp_hero")

        local configid = 0
        local starlv = 0
        local max_atk_score = 0
        for i,v in ipairs(self.battleData.notes) do
            if v.position <= 9 then
                if v.hurt + v.cure >= max_atk_score then
                    max_atk_score = v.hurt + v.cure
                    configid = v.configid
                    starlv = v.star
                end

            end
        end
        local starMd = LocalData.getHeroBaseInfo(configid,starlv)
        local effect  = GameEffect.createEffect(self,5,starMd.PictureID,nil,nil,false)
        self.Panel_mvp_hero:removeAllChildren()
        effect:setPosition(self.Panel_mvp_hero:getContentSize().width/2,self.Panel_mvp_hero:getContentSize().height/2)
        effect:setAnimation(0,"animation",true)
        effect:addTo(self.Panel_mvp_hero)
        

    end
    
end

function UIWin:drawExp( ... )
    local perCent = g_player.exp *100/ g_tab("TAB_RoleExp",g_player.lv,"Exp")
    self.LoadingBar_exp:setPercent(perCent)
    self.Text_exp_num:setString(g_player.exp.."/"..g_tab("TAB_RoleExp",g_player.lv,"Exp"))
end

function UIWin:showFightData( ... )
    -- g_showTipsById(161)
    if self._args.isMangLine then
        g_openDlgWithName("UISupremacyData",DlgManager._tips,{notes = self.battleData,leftName = self.leftName,rightName = self.rightName,battledata = self.battleData})
    else
        g_openDlgWithName("UIFightData",DlgManager._tips,{notes = self.battleData.notes,leftName = self.leftName,rightName = self.rightName,battledata = self.battleData})
    end
end

function UIWin:nextLevel()
    if self.fight_type == GameConst.FIGHT_TYPE_2003 then
        if g_tab("TAB_GlobleValue", 10334, 'Value') - PlayerCache.htrialRecord.challenge_count <= 0 then
            if PlayerCache.htrialRecord.floor > g_tab('TAB_GlobleValue', 10335, 'Value') then
            else
                return g_showTipsById(3789)
            end
        end
        if not self.nexting then
            self.nexting = true
            if g_manager:find("UIHookHunter") then
                self:closeUI()
                g_openDlgWithNameMore("UILine",DlgManager._ui,{
                    line_type = 1,
                    _type = GameConst.FIGHT_TYPE_2003
                }):changeFunc()
            else
                NetWorkManager.sendMsg(msg_pb.MSGID_HUNTERTRIAL_CHALLENGE_REQ)
            end
        end
    elseif self.fight_type == GameConst.FIGHT_TYPE_2004 then
        self.data = g_tab("TAB_HunterAnt",g_player.antKingLevel)
        self._floor = math.min(PlayerCache.htrialRecord.floor - 1, #g_tabSrc('TAB_HunterTrial'))
        if self._floor >= self.data.NeedLv then
        else
            return g_openTips(string.format(g_getStrById(4287),self.data.NeedLv))
        end
        local reader = multiple_pb.MSG_MULTIPLE_CHALLENGE_REQ()
        reader.lever = g_player.antKingLevel
        NetWorkManager.sendMsg(msg_pb.MSGID_MULTIPLE_CHALLENGE_REQ,reader)
    else
        if not self.nodes.Button_next:isBright() then
            g_openTips(string.format(g_getStrById(2057), g_tab("TAB_GlobleValue", 10148, 'Value')))
        else
            if not self.nexting then
                self.nexting = true
                if g_manager:find("UIHook") then
                    self:closeUI()
                    g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = GameConst.FIGHT_TYPE_1001,line_type = 1,nextlevel = true}):changeFunc()
    				if GAME_NAME == "xiyou" then
    	                g_manager:find("UIMainHome"):show()
    	            end
                else
                    local reader = chapter_pb.MSG_CHAPTER_CHALLENGE_REQ()
                    reader.levelid = g_player.levelid
                    NetWorkManager.sendMsg(msg_pb.MSGID_CHAPTER_CHALLENGE_REQ,reader)
                end
            end
        end
    end
end

function UIWin:onMessage(msgId, reader)
    if msgId == msg_pb.MSGID_CHAPTER_CHALLENGE_RESP and reader.returncode == 0 then
        local battleData = UILine:getBattleData(reader)
        FightCache.calFightTimes(battleData,GameConst.FIGHT_TYPE_1001,string.format(g_getStrById(179),g_getStrById(309)),g_player.name,g_tab("TAB_Level",g_player.levelid,"s_Name"),reader.award,{})
        FightCache.setBattleData(battleData,1,1)
        g_showTipsById(2095)
        self:closeUI()
    elseif msgId == msg_pb.MSGID_HUNTERTRIAL_CHALLENGE_RESP and reader.returncode == 0 then
        local battleData = UILine:getBattleData(reader)
        FightCache.calFightTimes(battleData,GameConst.FIGHT_TYPE_2003,g_tab('TAB_HunterTrial',  PlayerCache.htrialRecord.floor - 1, 's_Name'),g_player.name,g_tab('TAB_HunterTrial',  PlayerCache.htrialRecord.floor - 1, 's_Name'),reader.award,{})
        FightCache.setBattleData(battleData,1,1)
        g_showTipsById(2095)
        self:closeUI()
    elseif msgId == msg_pb.MSGID_MULTIPLE_CHALLENGE_RESP and reader.returncode == 0 then
        NetWorkManager.sendMsg(msg_pb.MSGID_MULTIPLE_GETINFO_REQ)
        self.otherData = {}
        self.otherData.datalist = {}
        self.otherData.battleids = {}
        self.otherData.dataIndex = 1
        for i,v in ipairs(reader.data) do
            table.insert(self.otherData.datalist,UILine:getBattleData({data = v}))
        end
        FightCache.calFightTimes(
                    self.otherData.datalist[self.otherData.dataIndex], 
                    GameConst.FIGHT_TYPE_2004, 
                    self.otherData.datalist[self.otherData.dataIndex].def.name,
                    g_player.name,
                    self.otherData.datalist[self.otherData.dataIndex].def.name, 
                    reader.award,
                    {
                        datalist = self.otherData.datalist[self.otherData.dataIndex],
                        dataIndex = 1,
                        award = reader.award,
                        heroData = self.heroData,
                    },
                    self.otherData.datalist,
                    1
                )
        FightCache.setBattleData(self.otherData.datalist[self.otherData.dataIndex],1,1,self.otherData.datalist,1)
        g_showTipsById(2095)
        self:closeUI()
    end
end

function UIWin:getVipHero()
    local mvpHeroConfigId = 0
    local mvpHeroLv = 0
    local mvpHeroStar = 0
    local mvpSkinid = 0
    local mvpId = 0
    local heroHurt = 0
    local totalDps = 0
    if self._args.isMangLine then
        for i,v in ipairs(self.battleData) do
            for _i,_v in ipairs(v.notes) do
                if _v.position <= 9 and _v.position > 0 then
                    if _v.hurt >= heroHurt then
                        mvpHeroConfigId = _v.configid
                        mvpHeroLv = _v.lv
                        mvpHeroStar = _v.star
                        heroHurt = _v.hurt
                        mvpId = _v.id
                    end
                    totalDps = totalDps + _v.hurt
                end
            end 
            for i,_v in ipairs(v.atk.warrior) do
                if _v.id == mvpId then
                    mvpSkinid = _v.skinid
                    break
                end
            end
        end
    else
        for i,v in ipairs(self.battleData.notes) do
            if v.position <= 9 and v.position > 0 then
                if v.hurt >= heroHurt then
                    mvpHeroConfigId = v.configid
                    mvpHeroLv = v.lv
                    mvpHeroStar = v.star
                    heroHurt = v.hurt
                    mvpId = v.id
                end
                totalDps = totalDps + v.hurt
            end
        -- required uint32 id          = 1;    // 动态id(唯一id)
        -- required uint32 configid    = 2;    // 配置ID
        -- optional int64  hurt        = 3;    // 伤害量
        -- optional int64  cure        = 4;    // 治疗量
        -- optional uint32 star        = 5;    // 星级
        -- optional uint32 advancelv   = 6;    // 进阶等级
        -- optional uint32 position    = 7;    // 位置   
        -- optional uint32 lv          = 8;    // 等级
        end 
        for i,v in ipairs(self.battleData.atk.warrior) do
            if v.id == mvpId then
                mvpSkinid = v.skinid
                break
            end
        end
    end
    return {lv = mvpHeroLv,star = mvpHeroStar,configid = mvpHeroConfigId,skinid = mvpSkinid} ,totalDps,heroHurt
end

function UIWin:getResId(configid,star)
    if not g_tab("TAB_Hero",configid) then
        return g_tab("TAB_Monster",configid,"RoleShapesID")
    end
    return LocalData.getHeroBaseInfo(configid,star).RoleShapesID
end

function UIWin:drawMvp()
    local hero,allHurt,hurt = self:getVipHero()
    local localData = g_tab("TAB_Hero",hero.configid)
    self.Text_hero_mvp:setString(localData.s_Name)
    local per = string.format("%0.2f",hurt*100/allHurt)
    self.Text_mvp_fight_num:setString(hurt.."(".. per  .."%)")
    local RoleShapesID = self:getResId(hero.configid,hero.star)
    if hero.skinid > 0 then
        RoleShapesID = RoleShapesID..g_tab("TAB_Skin", hero.skinid, 's_ModelId')
    end
    g_loadTextureByCode(self.Image_hero_mvp,"res/icon/HeroMvp/heromvp_".. RoleShapesID.. ".png",self)
    
end

function UIWin:updateItem(item)
    local Text_name = g_seekWidgetByName(item,"Text_name")
    local Panel_item = g_seekWidgetByName(item,"Panel_item")
    local nitem = G_ItemAll:icon({configid = item.data.configid,netData = {count = item.data.count},nogetway = true})
    if g_manager:find("UIWeakGuide") or g_manager:find("UIGuide") then
    else
        g_showItemTips(item,{configid = item.data.configid,netData = {count = item.data.count},nogetway = true})
    end
    Text_name:setString(g_tab("TAB_Item",item.data.configid,"s_Name"))
    g_setLabelScale(Text_name)
    Panel_item:addChild(nitem)
end

function UIWin:drawReward()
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
            g_setLabelScale(Text_name)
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

function UIWin:update()
    local leveTime = math.floor(self.endtime - g_now_time())
    if leveTime <= 0 then
        self.Text_close_time:hide()
        leveTime = 1
    end
    local str = ""
    if self.fight_type == GameConst.FIGHT_TYPE_2003 and (g_tab("TAB_GlobleValue", 10334, 'Value') - PlayerCache.htrialRecord.challenge_count) > 0 then
        str = string.format(g_getStrById(4139),leveTime)
    else
        str = string.format(g_getStrById(178),leveTime)
    end
    self.Text_close_time:setString(str)
end

function UIWin:closeUI(sender)
    
    if sender and g_now_time() < self.u_delayTime then
        return
    end
    if  self.fight_type and self.fight_type == GameConst.FIGHT_TYPE_1001 then
        g_openDlgWithName("UIHookExp",DlgManager._ui)
        if g_manager:find("UIHookFunction") then
            g_manager:find("UIHookFunction"):artifactShow()
        end
        if self.jumpchapter then
            g_openDlgWithName("UIMap",nil,{needGuide = true})
        end
    end

    if self.fight_type and self.fight_type == GameConst.FIGHT_TYPE_3002 and self._args.planewar_g_type ~= 7 and self._args.position then
        local mapdata = ConquerCache.blocks[self._args.position]
        if #mapdata.data > 0 then
            g_openDlgWithName("UIChampionSelect",nil,{self._args.position})
        else
            -- local reader = planewar_pb.MSG_PLANEWAR_SELETE_REQ()
            -- reader.selectpos = mapdata.location
            -- reader.param = 0
            -- NetWorkManager.sendMsg(msg_pb.MSGID_PLANEWAR_SELETE_REQ,reader)
        end
        print("_+_+_+_++_+_+_+_+_+_+_+_+_+_+_",self._args.position)
    end

    if self._args.appearanceData ~= nil then
        if self._args.appearanceData.appearancetype == 3 then --0头像 1头像框 2精灵 3称号
            g_openDlgWithName("UITempleReward",DlgManager._ui, {data = self._args.appearanceData, notes = self.battleData.notes,leftName = self.leftName,rightName = self.rightName})
        end
    end

    self:releaseChildren()
    if self.fight_type == GameConst.FIGHT_TYPE_2003 and math.floor(self.endtime - g_now_time()) <= 0 and (g_tab("TAB_GlobleValue", 10334, 'Value') - PlayerCache.htrialRecord.challenge_count) > 0 and not self.isNext then
        self.nexting = false
        self.isNext = true
        self:nextLevel()
    else
        self:close()
    end
    g_checkLevelUp()
    -- if g_manager:find("UIWeakGuide") then
        if g_main_task_id ~= 0 and g_tab("TAB_GuideTask",g_main_task_id).Type == 4 then
            g_checkWeakGuideOver()
        end
        if g_main_task_id ~= 0 and g_tab("TAB_GuideTask",g_main_task_id).Type == 12 then
            g_checkWeakGuideOver(true)
        end
    -- end
    if g_manager:find("UIHookFunction") then
		g_manager:find("UIHookFunction"):checkOpen()
	end
end

function UIWin:releaseChildren()
    if self.mvpeffect then
        self.mvpeffect:destroy()
        self.mvpeffect = nil
    end
    g_realease_heroup_uieffect()
end

return UIWin