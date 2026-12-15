local UIMyHeroFollowerRank = class("UIMyHeroFollowerRank", UIBase)

function UIMyHeroFollowerRank:onInit()
    self.csbPath = "res/ccs/UIMyHeroFollowerRank.csb"
    self:createNode()
    g_seekWidgetByName(self._root, "Button_back", handler(self, self.close))

    g_main_home_title:show()
    local Panel = g_seekWidgetByName(self._root, "Panel_1")
    self.Panel_list_follow = g_seekWidgetByName(self._root, "Panel_list_follow")
    -- self.Panel_follow_hero = g_seekWidgetByName(self._root, "ScrollView_follow_hero")
    g_main_home_title:show()
    NetWorkManager.sendMsg(msg_pb.MSGID_WORLDRANK_ATTENDANT_LIST_REQ)
    self.list = {}

    self.types = {}
    for i = 1, 7 do
        local types = g_seekWidgetByName(Panel, "Button_type_" .. i, handler(self, self.changeType))
        types.index = i
        types.select = g_seekWidgetByName(types, "Image_select"):hide()
        table.insert(self.types, types)
    end
    self.selectIndex = 6
    self:changeType({ index = self.selectIndex })
end

function UIMyHeroFollowerRank:initHero()
    -- 所有冠位英雄
    self.herolist = {}
    -- 根据heroid创建冠位英雄列表
    for i, v in ipairs(self.list) do
        self.herolist[v.configid] = {}
    end
    for i, v in ipairs(self.list) do
        table.insert(self.herolist[v.configid], v)
    end
    -- dump(#self.herolist)

    -- 最强冠位英雄展示
    self.topHero = {}
    for i, v in pairs(self.herolist) do
        table.sort(v, function(a, b)
            return a.fight > b.fight
        end)
        table.insert(self.topHero, v[1])
    end
    -- dump(#self.topHero)

    self.selectIndex = 6
    self:changeType({ index = self.selectIndex })
end

function UIMyHeroFollowerRank:changeType(sender)
    self.selectIndex = sender.index
    for i, v in ipairs(self.types) do
        if v.index == self.selectIndex then
            v.select:show()
        else
            v.select:hide()
        end
    end
    self.selectTypes = {}
    if next(self.list) then
        -- 选中种族
        for i, v in ipairs(self.topHero) do
            if g_tab("TAB_Hero", v.configid, "HeroRace") == self.selectIndex then
                table.insert(self.selectTypes, v)
            end
        end
        -- 默认全选
        if self.selectIndex == 6 then
            self.selectTypes = table.clone(self.topHero)
        end
    end
    self:createList()

end

function UIMyHeroFollowerRank:lookHero(sender)
    if sender.data then
        -- local reader = hero_pb.MSG_HERO_ATTENDANT_INFO_REQ()
        -- reader.serverid = sender.data.serverid
        -- reader.playerid = sender.data.playerid
        -- reader.hero_id = sender.data.hero_id
        
        -- dump(sender.data)
        -- NetWorkManager.sendMsg(msg_pb.MSGID_HERO_ATTENDANT_INFO_REQ, reader)
        g_look_all_hero({id = sender.data.playerid,serverinstance = sender.data.instance,heroid = sender.data.hero_id})
    end
end

function UIMyHeroFollowerRank:updateFollower(follower)
    local data = follower.data 
    local Text_rank_num = g_seekWidgetByName(follower, "Text_rank_num")
    local Text_name = g_seekWidgetByName(follower, "Text_name")
    local Panel_hero_effect = g_seekWidgetByName(follower, "Panel_hero_effect", handler(self, self.lookHero))
    local Button_rank = g_seekWidgetByName(follower, "Button_hurt", handler(self, self.openHeroList))
    -- Button_rank:setZOrder(999)
    Button_rank.data = data
    local Text_zhanli = g_seekWidgetByName(follower,"Text_zhanli")
    local Image_platform = g_seekWidgetByName(follower,"Image_platform")

    -- 无上榜玩家
    if data == nil then
        -- 黑影
        Panel_hero_effect:removeAllChildren()
        Panel_hero_effect:stopAllActions()
        local effect = GameEffect.createEffect(self, 0, 100000, nil, nil, false, true)
        effect:setScale(0.4)
        effect:setPosition(cc.p(Panel_hero_effect:getContentSize().width / 2, 0))
        effect:setAnimation(0, "holdon", true)
        effect:addTo(Panel_hero_effect)
        Panel_hero_effect.data = nil

        Text_name:setString(g_getStrById(620))
        local Image_zhanli_bg = g_seekWidgetByName(follower, "Image_zhanli_bg"):hide()
        local Image_zhanli = g_seekWidgetByName(follower, "Image_zhanli"):hide()
        local Text_zhanli = g_seekWidgetByName(follower, "Text_zhanli"):hide()
    else
        -- 有上榜玩家
        local modelid = nil
        local RoleShapesID = LocalData.getHeroBaseInfo(data.configid,
                g_tab("TAB_Hero", data.configid, "InitialStar")).RoleShapesID
        if data.skinid and data.skinid ~= 0 then
            -- dump(data.skinid)
            modelid = RoleShapesID .. g_tab("TAB_Skin", data.skinid, "s_ModelId")
        else
            modelid = RoleShapesID
        end
        Panel_hero_effect:removeAllChildren()
        Panel_hero_effect:stopAllActions()
        local effect = GameEffect.createEffect(self, 0, modelid, nil, nil, false, true)
        effect:setScale(0.4)
        effect:setPosition(cc.p(Panel_hero_effect:getContentSize().width / 2, 0))
        effect:setAnimation(0, "holdon", true)
        effect:addTo(Panel_hero_effect)
        Panel_hero_effect.data = { serverid = data.srvinfo.serverid, playerid = data.playerid, hero_id = data.heroid ,instance = data.srvinfo.instance}
        Text_name:setString("<" .. data.srvinfo.name .. ">" .. g_name_decode( data.name))
        g_setLabelScale(Text_name)
        Text_zhanli:setString(data.fight)
    end
    Text_rank_num:setString(self.index)

    if self.index <= 3 then
        g_loadTextureByCode(Image_platform,
            "icon/UIMyHeroFollower/myherofollower_" .. self.index .. ".png", self)
    else
        g_loadTextureByCode(Image_platform, "icon/UIMyHeroFollower/myherofollower_4.png", self)
    end
    self.index = self.index + 1
end

function UIMyHeroFollowerRank:openHeroList(sender)
    dump(sender)
    if sender.data then
        local ldata = self.herolist[sender.data.configid] or nil
        -- dump(ldata)
        g_openDlgWithName("UIMyHeroFollowerRankList", DlgManager._ui, { data = ldata })
    else
        g_openDlgWithName("UIMyHeroFollowerRankList", DlgManager._ui, { data = {} })
    end
end
function UIMyHeroFollowerRank:createList()
    -- if not next(self.selectTypes) then
    --     -- return
    -- end

    table.sort(self.selectTypes, function(a, b)
        return a.fight > b.fight
    end)
    -- 展示英雄数量
    local num = math.min(60, math.ceil(#self.selectTypes / 3) * 3)
    if num == 0 then
        num = 3
    end
    local group = num / 3
    local size = self.nodes.Panel_list_follow:getContentSize()
    local Container = self.nodes.ScrollView_follow_hero:getInnerContainer()
    Container:setContentSize(720, (group + 1.5) * size.height)
    self.nodes.ScrollView_follow_hero:jumpToTop()

    self.index = 1
    self.nodes.Panel_follow_hero:removeAllChildren()
    local heronum = #self.selectTypes
    for i = 1, group do
        local panel_follower = self.Panel_list_follow:clone()
        local p1 = g_seekWidgetByName(panel_follower, "Panel_follower_1")
        p1.data = self.selectTypes[self.index]
        self:updateFollower(p1)
        local p2 = g_seekWidgetByName(panel_follower, "Panel_follower_2")
        p2.data = self.selectTypes[self.index]
        self:updateFollower(p2)
        local p3 = g_seekWidgetByName(panel_follower, "Panel_follower_3")
        p3.data = self.selectTypes[self.index]
        self:updateFollower(p3)

        panel_follower.y = Container:getContentSize().height - (i - 1) * (size.height) - 40
        panel_follower:setPosition(0, panel_follower.y)
        self.nodes.Panel_follow_hero:addChild(panel_follower)
    end
end

function UIMyHeroFollowerRank:onMessage(msgId, reader)
    if msgId == msg_pb.MSGID_WORLDRANK_ATTENDANT_LIST_RESP then
        if reader.returncode == 0 then
            for i, v in ipairs(reader.list) do
                local data = {}
                data.configid = v.configid
                data.lv = v.lv
                data.fight = v.fight
                data.star = v.star
                data.name = v.name
                data.playerid = v.playerid
                data.heroid = v.heroid
                -- data.skinid = 4450811
                data.srvinfo = {}
                data.srvinfo.serverid = v.srvinfo.serverid
                data.srvinfo.name = v.srvinfo.name
                data.srvinfo.flag = v.srvinfo.flag
                data.srvinfo.instance = v.srvinfo.instance

                table.insert(self.list, data)
            end
            if next(self.list) then
                self:initHero()
            end
        end
    elseif msgId == msg_pb.MSGID_HERO_ATTENDANT_INFO_RESP then
        if reader.returncode == 0 then
            local herodata = HeroCache.copyReaderData(reader.hero)
            -- 玩家道具
            local items = {}
            for i, v in ipairs(reader.item) do
                local data    = {}
                data.id       = v.id
                data.configid = v.configid
                data.count    = v.count
                data.heroid   = v.heroid
                data.prop     = {}
                if v.score then
                    data.score = v.score
                end
                for k, m in ipairs(v.prop) do
                    local tempData = {}
                    tempData.id = m.id
                    tempData.value = m.value
                    table.insert(data.prop, tempData)
                end
                data.skill = {}
                for k, m in ipairs(v.skill) do
                    table.insert(data.skill, m)
                end
                data.ready_prop = {}
                for k, m in ipairs(v.ready_prop) do
                    local tempData = {}
                    tempData.id = m.id
                    tempData.value = m.value
                    table.insert(data.ready_prop, tempData)
                end
                data.ready_skill = {}
                for k, m in ipairs(v.ready_skill) do
                    table.insert(data.ready_skill, m)
                end
                table.insert(items, data)
            end
            -- 玩家塔罗牌
            local totems = {}
            for i, v in ipairs(reader.totem) do
                local totem = {}
                totem.configid = v.configid
                totem.lv = v.lv
                totem.grade = v.grade
                totem.heroid = v.heroid
                table.insert(totems, totem)
            end
            -- 玩家专属
            local exclusives = {}
            for i, v in ipairs(reader.exclusives) do
                local exclusive = {}
                exclusive.id = v.id
                exclusive.configid = v.configid
                exclusive.heroid = v.heroid
                exclusive.level = v.level
                exclusive.grade = v.grade
                table.insert(exclusives, exclusive)
            end
             local stand = {}
            if reader.stand then
                for _i,_v in ipairs(reader.stand) do
                    local info = {}
                    info.heroid    = _v.heroid     
                    info.config    = _v.config  
                    info.grade     = _v.grade   
                    info.rushcount = _v.rushcount
                    info.attribute = {}  
                    for k, m in ipairs(_v.attrs) do
                        local tempData = {}
                        tempData[1]    = m.key
                        tempData[2]    = m.value
                        table.insert(data.attribute, tempData)
                    end
                    table.insert(stand, info)
                end
            end
            g_openDlgWithName("UISpaceHeroMessage", DlgManager._ui,{ heroData = herodata, item = items, totem = totems, exclusive = exclusives , stand =  stand})
        end
    end
end

return UIMyHeroFollowerRank
