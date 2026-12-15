local UIMyHeroFollower = class("UIMyHeroFollower", UIBase)

function UIMyHeroFollower:onInit()
    self.csbPath = "res/ccs/UIMyHeroFollower.csb"
    self:createNode()
    self.heroData = self._args.heroData

    g_seekWidgetByName(self._root, "Panel_touch", handler(self, self.close))
    self.Button_all = g_seekWidgetByName(self._root, "Button_all", handler(self, self.openAll))
    self.Button_raise = g_seekWidgetByName(self._root, "Button_raise", handler(self, self.openRaise))
    self.Button_rank = g_seekWidgetByName(self._root, "Button_rank", handler(self, self.openRank))
    self.Button_ques = g_seekWidgetByName(self._root, "Button_ques", handler(self, self.openRule))
    self.Text_tips = g_seekWidgetByName(self._root, "Text_tips")
    self.Text_add = g_seekWidgetByName(self._root, "Text_add")
    self.Text_minus = g_seekWidgetByName(self._root, "Text_minus")

    self.Text_tips:setString(g_getStrById(4073))
    -- Text_add:setString(g_getStrById(4067))
    -- Text_minus:setString(g_getStrById(4068))
    self.Panel_all = g_seekWidgetByName(self._root, "Panel_all")
    self.Panel_raise = g_seekWidgetByName(self._root, "Panel_raise")
    self.Image_hero = g_seekWidgetByName(self._root, "Image_hero")
    -- 背景特效
    self.Panel_bg_effect = g_seekWidgetByName(self._root, "Panel_bg_effect")

    self.Panel_jihuo = g_seekWidgetByName(self._root, "Panel_jihuo")
    self.Panel_item_1 = g_seekWidgetByName(self.Panel_jihuo, "Panel_item_1")
    self.Panel_item_2 = g_seekWidgetByName(self.Panel_jihuo, "Panel_item_2")
    self.Text_num_1 = g_seekWidgetByName(self.Panel_jihuo, "Text_num_1")
    self.Text_num_2 = g_seekWidgetByName(self.Panel_jihuo, "Text_num_2")

    self.stars_all = {}
    for i = 1, 6 do
        local star = g_seekWidgetByName(self.Panel_all, "Image_star_" .. i)
        table.insert(self.stars_all, star)
    end
    self.levels = {}
    for i = 1, 5 do
        local level = g_seekWidgetByName(self.nodes.Image_star_up_bg, "Image_up_bg_" .. i)
        table.insert(self.levels, level)
    end
    self.text_des = {}
    for i = 1, 4 do
        local des = g_seekWidgetByName(self.nodes.Image_star_up_bg, "Text_describe_" .. i)
        table.insert(self.text_des, des)
    end
    g_loadTextureByCode(self.Image_hero,
        "res/icon/HeroRewardHead/herorewardhead_" ..
        LocalData.getHeroBaseInfo(self.heroData.configid, self.heroData.star).Icon .. ".png",
        self)
    
    -- pvp固定属性
    self.pvps = {
        pvp1 = nil,
        pvp2 = nil
    }

    --锁定属性组
    self.locks = {}
    
    -- 构筑按钮初始位置
    self.Button_build = g_seekWidgetByName(self.Panel_raise, "Button_out", handler(self, self.build))
    g_seekWidgetByName(self.Button_build, "Text_1"):setString(g_getStrById(4085))
    self.Button_build.initX = self.Button_build:getPositionX()
    self.Panel_cost = g_seekWidgetByName(self.Panel_raise, "Panel_cost")

    -- 构筑消耗初始位置
    self.Panel_costs = {}
    for i = 1, 3 do
        local Image_use = g_seekWidgetByName(self.Panel_cost, "Image_use_" .. i)
        Image_use.initX = Image_use:getPositionX()
        table.insert(self.Panel_costs, Image_use)
    end
    self.Text_use = g_seekWidgetByName(self.Panel_cost, "Text_use")
    self.Text_use.initX = self.Text_use:getPositionX()

    -- 随机属性开始等级
    for i, v in ipairs(g_tabSrc("TAB_Follower")) do
        if next(v.u_PvpRandom) then
            self.startLevel = v.Lv
            break
        end
    end

    --高级品质提示
    self.betterQuality = 6
    
    -- 是否有新属性
    if next(self.heroData.attendant.later[1]) then
        self.isSave = false
    else
        self.isSave = true
    end
    self.isBetter = false
    self.isNew = false
    self.tmpData = {}
    self:openAll()

end

function UIMyHeroFollower:openRule()
    -- g_showTipsById(4130)
    g_openDlgWithName("UIRule", nil, { 106 })
    
end
function UIMyHeroFollower:openAll()
    self.Panel_all:show()
    self.Panel_raise:hide()
    self.Button_all:setBright(false)
    self.Button_raise:setBright(true)
    self:updateHeroInfo()
end

function UIMyHeroFollower:openRaise()
    if self.heroData.attendant.grade < self.startLevel then
        g_showTipsById(4136)
        return
    end

    self.Panel_raise:show()
    self.Panel_all:hide()
    self.Button_raise:setBright(false)
    self.Button_all:setBright(true)
    self:updateHeroData()

end

function UIMyHeroFollower:openRank()
    g_openDlgWithName("UIMyHeroFollowerRank", DlgManager._ui )
end

function UIMyHeroFollower:openResolve()
    g_openDlgWithName("UIMyHeroFollowerResolve", DlgManager._ui, { heroData = self.heroData })
end

function UIMyHeroFollower:updateHeroInfo(...)
    ---- dump(self.heroData)

    g_seekWidgetByName(self.Panel_all, "Text_add_num"):hide()
    g_seekWidgetByName(self.Panel_all, "Text_minus_num"):hide()
    self.Text_follower = g_seekWidgetByName(self.Panel_all, "Text_follower")
    self.Button_recycle = g_seekWidgetByName(self._root, "Button_recycle", handler(self, self.openResolve))
    self.Text_follower:setString(g_tab("TAB_Follower", self.heroData.attendant.grade + 1, "s_Name"))
    self.Button_build:setPositionX(self.Button_build.initX)

    g_loadTextureByCode(self.nodes.Image_follow_level,
        "res/icon/UIMyHeroFollower/myherofollower_btn_" .. (self.heroData.attendant.grade + 1) .. ".png",
        self)
    local property = {
        g_seekWidgetByName(self.Panel_all, "Text_add"),
        g_seekWidgetByName(self.Panel_all, "Text_minus")
    }


    self.Image_up_1 = g_seekWidgetByName(self._root, "Image_up_1")
    self.Image_up_2 = g_seekWidgetByName(self._root, "Image_up_2")
    self.Text_have = g_seekWidgetByName(self._root, "Text_have")
    self.Panel_star_all = g_seekWidgetByName(self.Panel_all, "Panel_star")

    self.Button_jihuo = g_seekWidgetByName(self.Panel_jihuo, "Button_jihuo", handler(self, self.jihuo))
    self:addReddot(self.__cname, self.Button_jihuo, -10, -6, HeroCache.reddotFollower, 1,  self.heroData)
    self:showReddot()
    self.Text_jihuo = g_seekWidgetByName(self.Button_jihuo, "Text_jihuo")


    self.heroData = HeroCache.getHeroInfo(self.heroData.id)
    self.followerData = self:getFollower()
    self.tab_follower = g_tabSrc("TAB_Follower")

    for i = 1, 2 do
        if self.pvps[i] then
            self.pvps[i]:removeFromParent()
            self.pvps[i] = nil
        end
    end

    for i, v in ipairs(self.stars_all) do
        if i <= self.heroData.attendant.grade then
            v:loadTexture("ui_myherofollower_10.png", 1)

        else
            v:loadTexture("ui_myherofollower_11.png", 1)
        end
    end
    

    if self.heroData.attendant.grade == #self.tab_follower - 1 then
        --已满级
        -- local att = g_tab("TAB_Attribute", self.followerData.u_Pvpbasic[1][1])
        local att = 0
        local data = self:getPvPbasic()
        for i,v in ipairs(self.heroData.attribute) do
            if v.id == self:getFollower().u_Pvpbasic[1][1] then
                att = g_tab("TAB_Attribute", v.id)
            end
        end
        value = data[1].pvp1
        local str = ""
        if att and att.Percent == 1 then
            str = value
        else
            str = (value / 100) .. "%"
        end

        self.Panel_jihuo:hide()
        self.Text_have:setString(g_getStrById(4258))
        self.Text_have:show()
        self.Button_jihuo:hide()
        self.Image_up_1:hide()
        self.Image_up_2:hide()

        self.pvps[1] =g_createRichLabelByCopy(property[1],(string.format(g_getStrById(4262), str))) 
        self.pvps[2] =g_createRichLabelByCopy(property[2],(string.format(g_getStrById(4263), str))) 
    else
        if self.heroData.attendant.grade == 0 then
            -- 未激活
            self.Button_recycle:hide()
            self.Text_have:hide()
            self.Panel_jihuo:show()
            self.Button_jihuo:show()
            self.Text_jihuo:setString(g_getStrById(231))
            self.Image_up_1:hide()
            self.Image_up_2:hide()
            self.pvps[1] = g_createRichLabelByCopy(property[1], string.format(g_getStrById(4262), 0))
            self.pvps[2] = g_createRichLabelByCopy(property[2], string.format(g_getStrById(4263), 0))

        end
        -- 可升级
        if self.heroData.attendant.grade > 0 then
            self.Text_have:hide()
            self.Button_recycle:show()
            self.Text_jihuo:setString(g_getStrById(4082))

        end


        local data = self:getPvPbasic()

        local tab = { 4067, 4068 }
        for i = 1, #property do
            local curData = self.followerData.u_Pvpbasic[i]
            local nextData = g_tab("TAB_Follower", self.heroData.attendant.grade + 1 + 1, "u_Pvpbasic")[i]

            local str = ""
            if curData and next(curData) then
                local att = g_tab("TAB_Attribute", curData[1])
                if att and att.Percent == 1 then
                    str = data[1].pvp1
                else
                    str = (data[1].pvp1 / 100) .. "%"
                end
            end
            local str2 = ""
            if nextData and next(nextData) then
                local att2 = g_tab("TAB_Attribute", nextData[1])
                if att2 and att2.Percent == 1 then
                    str2 = data[2].pvp2
                else
                    str2 = (data[2].pvp2 / 100) .. "%"
                end
            end
            if self.pvps[i] then
                self.pvps[i]:removeFromParent()
                self.pvps[i] = nil
            end
            if self.heroData.attendant.grade == 0 then
                self.pvps[i] = g_createRichLabelByCopy(property[i], string.format(g_getStrById(tab[i]), 0, str2))
            else
                self.pvps[i] = g_createRichLabelByCopy(property[i], string.format(g_getStrById(tab[i]), str, str2))
            end

            self.Image_up_1:show()
            self.Image_up_2:show()

        end
        -- 道具消耗
        if self._args.type == 1 then
            local nItem1 = G_ItemAll:icon({
                    configid = self.followerData.u_Cost[1][1],
                    netData = { configid = self.followerData.u_Cost[1][1] }
                })
            self.Panel_item_1:addChild(nItem1)
            g_showItemTips(self.Panel_item_1, { configid = self.followerData.u_Cost[1][1] })
            local nItem2 = G_ItemAll:icon({ configid = self.followerData.u_Cost[2][1] })
            self.Panel_item_2:addChild(nItem2)
            g_showItemTips(self.Panel_item_2, { configid = self.followerData.u_Cost[2][1] })
        
            local cost1 = ItemCache.getItemCount(self.followerData.u_Cost[1][1])
            self.Text_num_1:setString(g_getBigNumString(cost1) ..
                "/" .. self.followerData.u_Cost[1][2])
            if cost1 < self.followerData.u_Cost[1][2] then
                self.Text_num_1:setColor(cc.c3b(255, 0, 0))
            else
                self.Text_num_1:setColor(cc.c3b(0, 255, 0))
            end
            local cost2 = ItemCache.getItemCount(self.followerData.u_Cost[2][1])
            self.Text_num_2:setString(g_getBigNumString(cost2) ..
            "/" .. g_getBigNumString(self.followerData.u_Cost[2][2]))
            if cost2 < self.followerData.u_Cost[2][2] then
                self.Text_num_2:setColor(cc.c3b(255, 0, 0))
            else
                self.Text_num_2:setColor(cc.c3b(0, 255, 0))
            end
        elseif self._args.type == 2 then
            self.Panel_jihuo:hide()
            self.Text_have:show()
            self.Text_have:setString(g_getStrById(4282))
        end

    end
    dump(self.heroData.attendant.gezhi)
    -- 随机属性开启阶级
    local startLevel = self.startLevel
    for i = 1, #self.levels do
        if i <= #self.followerData.u_PvpRandom then
            g_seekWidgetByName(self.levels[i], "Image_up_star"):show()
            local Text = g_seekWidgetByName(self.nodes.Image_star_up_bg, "Text_describe_" .. i)
            local att = g_tab("TAB_Attribute", self.heroData.attendant.gezhi[i].property)
            local str = ""
            if att.Percent == 1 then
                str = att.s_Describe .. " + " .. self.heroData.attendant.gezhi[i].value
                Text:setString(att.s_Describe .. " + " .. self.heroData.attendant.gezhi[i].value)
            else
                str = att.s_Describe .. " + " .. (self.heroData.attendant.gezhi[i].value / 100) .. "%"
                Text:setString(att.s_Describe .. " + " .. (self.heroData.attendant.gezhi[i].value / 100) .. "%")
            end
            -- g_createRichLabelByCopy(Text, str)
            -- OUTLINE_FLAG, g_convertColor(g_tab("TAB_Color", self.heroData.attendant.gezhi[i].pinzhi, "s_Color")))
            Text:setColor(g_convertColor(g_tab("TAB_FollowerQuality",self.heroData.attendant.gezhi[i].pinzhi,"s_Color")))
            -- Text:setColor(g_convertColor("#008000"))
            -- Text:setColor(g_convertColor(g_tab("TAB_Color", self.heroData.attendant.gezhi[i].pinzhi, "s_Color")))

        else
            g_seekWidgetByName(self.levels[i], "Image_up_star"):hide()
            local Text = g_seekWidgetByName(self.nodes.Image_star_up_bg, "Text_describe_" .. i)
            Text:setString(string.format(g_getStrById(4076)
                , g_tab("TAB_Follower", startLevel + 1, "s_Name")))
            Text:setColor(g_convertColor("#FFFFFF"))

        end
        startLevel = startLevel + 1
    end
end

function UIMyHeroFollower:updateHeroData()
    ---- dump(self.heroData)
    self.followerData = self:getFollower()
    self.Text_follower = g_seekWidgetByName(self.Panel_raise, "Text_follower")
    self.Panel_before = g_seekWidgetByName(self._root, "Panel_before")
    self.Panel_after = g_seekWidgetByName(self._root, "Panel_after")
    self.Panel_hero_effect = g_seekWidgetByName(self._root, "Panel_hero_effect")
    self.Text_before_tips = g_seekWidgetByName(self.Panel_before, "Text_title_tips")

    self.Text_after_tips = g_seekWidgetByName(self.Panel_after, "Text_title_tips"):hide()
    self.Panel_cost = g_seekWidgetByName(self.Panel_raise, "Panel_cost")

    self.Button_build:setPositionX(self.Panel_cost:getContentSize().width / 2)

    self.Button_save = g_seekWidgetByName(self.Panel_cost, "Button_up", handler(self, self.save))
    g_seekWidgetByName(self.Button_save, "Text_1"):setString(g_getStrById(380))
    self.Button_save:hide()
    if  next(self.followerData.u_PvpRandom)  then
        self.Panel_cost:show()
    else
        self.Panel_cost:hide()
    end

    self.isNew = self.isSave

    self.heroData = HeroCache.getHeroInfo(self.heroData.id)
    self.followerData = self:getFollower()
    self.Text_follower:setString(g_tab("TAB_Follower", self.heroData.attendant.grade + 1, "s_Name"))
    local modelid
    if self.heroData.skinid ~= 0 then
        local skinid = g_tab("TAB_Skin", self.heroData.skinid, "s_ModelId")
        modelid = LocalData.getHeroBaseInfo(self.heroData.configid, self.heroData.star).RoleShapesID
        for i, v in pairs(SkinCache.skinList) do
            if g_tab("TAB_Skin", v.configid, "HeroId") == self.heroData.configid and self.heroData.skinid == v.configid then
                modelid = modelid .. g_tab("TAB_Skin", v.configid, "s_ModelId")
            end
        end
    else
        local RoleShapesID = LocalData.getHeroBaseInfo(self.heroData.configid,
            g_tab("TAB_Hero", self.heroData.configid, "InitialStar")).RoleShapesID
        modelid = RoleShapesID
    end
    self.Panel_hero_effect:removeAllChildren()
    self.Panel_hero_effect:stopAllActions()
    local effect = GameEffect.createEffect(self, 0, modelid, nil, nil, false, true)
    effect:setScale(0.45)
    effect:setPosition(cc.p(self.Panel_hero_effect:getContentSize().width / 2, 0))
    effect:setAnimation(0, "holdon", true)
    effect:addTo(self.Panel_hero_effect)

    self.stars_raise = {}
    self.before_data = {}
    self.after_data = {}
    self.image_gos = {}
    local image_go = g_seekWidgetByName(self.Panel_raise, "Image_go")
    table.insert(self.image_gos, image_go)
    for i = 1, 4 do
        local image = g_seekWidgetByName(self.Panel_raise, "Image_go_" .. (i - 1))
        table.insert(self.image_gos, image)

    end
    for i = 1, 6 do
        local star = g_seekWidgetByName(self.Panel_raise, "Image_star_" .. i)
        table.insert(self.stars_raise, star)
    end
    for i = 1, 5 do
        local Panel_before = g_seekWidgetByName(self.Panel_before, "Panel_att_" .. i)
        Panel_before.index = i
        table.insert(self.before_data, Panel_before)

        local Panel_after = g_seekWidgetByName(self.Panel_after, "Panel_att_" .. i)
        Panel_after.index = i
        table.insert(self.after_data, Panel_after)
    end

    for i, v in ipairs(self.stars_raise) do
        if i <= self.heroData.attendant.grade then
            v:loadTexture("ui_myherofollower_10.png", 1)
        else
            v:loadTexture("ui_myherofollower_11.png", 1)
        end
    end

    self:updateAttribute()

end

function UIMyHeroFollower:updateAttribute()
    self.heroData = HeroCache.getHeroInfo(self.heroData.id)
    self.followerData = self:getFollower()

    if not self.isSave then
        self.Button_save:show()
        self.Button_build:setPositionX(self.Button_build.initX)

    else
        self.Button_save:hide()
        self.Button_build:setPositionX(self.Panel_cost:getContentSize().width / 2)
    end
    self:updateCost()
    ---- dump(self.heroData.attendant.later)
    
    -- 重组构筑后数据
    self.tmpData = {}
    if #self.locks == 0 and next(self.heroData.attendant.later) then
        -- 无锁时把later里的数据添加到gezhi中
        self.tmpData = table.clone(self.heroData.attendant.gezhi)
        for i, v in ipairs(self.heroData.attendant.later) do
            if next(self.heroData.attendant.later[i]) then
                table.remove(self.tmpData, v.gzindex)
                table.insert(self.tmpData, v.gzindex, v)
            end
        end
    else
        for n, m in ipairs(g_tab("TAB_Follower", self.heroData.attendant.grade + 1, "u_PvpRandom")) do
            -- 先取加锁的原数据再加入later
            if table.indexOf(self.locks, m) then
                table.insert(self.tmpData, self.heroData.attendant.gezhi[m])
            else
                for i, v in ipairs(self.heroData.attendant.later) do
                    if m == v.gzindex then
                        if (v.pinzhi > self.heroData.attendant.gezhi[m].pinzhi) and (v.pinzhi >= self.betterQuality) then
                            self.isBetter = true
                        end
                        table.insert(self.tmpData, v)
                    end
                end
            end
        end
    end
    --dump(self.heroData.attendant)
    -- dump(self.heroData.attendant.later)
    -- dump(self.tmpData)
    -- dump(self.locks)

    -- 属性构筑
    for i = 1, 5 do
        if i <= #g_tab("TAB_Follower", self.heroData.attendant.grade + 1, "u_PvpRandom") then
            self.before_data[i]:show()
            self.after_data[i]:show()
            self.image_gos[i]:show()
            -- 构筑前
            local camp_b = g_seekWidgetByName(self.before_data[i], "Image_camp")
            g_loadTextureByCode(camp_b, "res/icon/UIAttribute/attribute_" ..
                g_tab("TAB_Attribute", self.heroData.attendant.gezhi[i].property, "Icon") .. ".png", self)
            local Text_att_b = g_seekWidgetByName(self.before_data[i], "Text_att")
            Text_att_b:setString(g_tab("TAB_FollowerQuality", self.heroData.attendant.gezhi[i].pinzhi, "s_Desc"))
            Text_att_b:setColor(g_convertColor(g_tab("TAB_FollowerQuality",self.heroData.attendant.gezhi[i].pinzhi,"s_Color")))
            local LoadingBar_1 = g_seekWidgetByName(self.before_data[i], "LoadingBar_1"):hide()
            local LoadingBar_2 = g_seekWidgetByName(self.before_data[i], "LoadingBar_2"):hide()
            local LoadingBar_3 = g_seekWidgetByName(self.before_data[i], "LoadingBar_3"):show()
            local Text_load_num = g_seekWidgetByName(self.before_data[i], "Text_load_num")

            local percent = self:getPercent(i, self.heroData.attendant.gezhi[i].property,
                self.heroData.attendant.gezhi[i].pinzhi, self.heroData.attendant.gezhi[i].value) * 100
            LoadingBar_3:setPercent(percent)

            local att = g_tab("TAB_Attribute", self.heroData.attendant.gezhi[i].property)
            if att.Percent == 1 then
                Text_load_num:setString(att.s_Describe .. " + " .. self.heroData.attendant.gezhi[i].value)
            else
                Text_load_num:setString(att.s_Describe .. " + " .. (self.heroData.attendant.gezhi[i].value / 100) .. "%")
            end
            g_setLabelScale(Text_load_num)
            local Button_lock = g_seekWidgetByName(self.before_data[i], "Button_lock", handler(self, self.setLock))
            if #g_tab("TAB_Follower", self.heroData.attendant.grade + 1, "u_PvpRandom") == 1 then
                Button_lock:hide()
            else
                Button_lock:show()
            end


            Button_lock:setBright(not table.indexOf(self.locks, i))
            Button_lock.index = i

            local camp_a = g_seekWidgetByName(self.after_data[i], "Image_camp")
            local Text_att_a = g_seekWidgetByName(self.after_data[i], "Text_att")
            local LoadingBar_1 = g_seekWidgetByName(self.after_data[i], "LoadingBar_1"):hide()
            local LoadingBar_2 = g_seekWidgetByName(self.after_data[i], "LoadingBar_2"):hide()
            local Text_load_num = g_seekWidgetByName(self.after_data[i], "Text_load_num")

            -- 构筑后
            if self.isSave then
                g_loadTextureByCode(camp_a,
                    "res/icon/UIAttribute/attribute_0.png", self)
                Text_att_a:setString(g_getStrById(3692))
                Text_att_a:setColor(g_convertColor("#FFFFFF"))
                local LoadingBar_3 = g_seekWidgetByName(self.after_data[i], "LoadingBar_3"):hide()
                Text_load_num:setString(g_getStrById(382) .. g_getStrById(3692))
                -- self.locks = {}
                -- Button_lock:setBright(true)
            else
                g_loadTextureByCode(camp_a,
                    "res/icon/UIAttribute/attribute_" ..
                    g_tab("TAB_Attribute", self.tmpData[i].property, "Icon") .. ".png", self)
                Text_att_a:setString(g_tab("TAB_FollowerQuality", self.tmpData[i].pinzhi, "s_Desc"))
                Text_att_a:setColor(g_convertColor(g_tab("TAB_FollowerQuality", self.tmpData[i].pinzhi, "s_Color")))
                local LoadingBar_3 = g_seekWidgetByName(self.after_data[i], "LoadingBar_3"):show()
                local Panel_rush_effect = g_seekWidgetByName(self.after_data[i], "Panel_rush_effect")
                local percent = self:getPercent(i, self.tmpData[i].property,
                    self.tmpData[i].pinzhi, self.tmpData[i].value) * 100
                LoadingBar_3:setPercent(percent)
                local att = g_tab("TAB_Attribute", self.tmpData[i].property)
                if att.Percent == 1 then 
                    Text_load_num:setString(att.s_Describe .. " + " .. self.tmpData[i].value )
                else
                    Text_load_num:setString(att.s_Describe .. " + " .. (self.tmpData[i].value / 100) .. "%")
                end

                if self.isNew and not table.indexOf(self.locks, i) then
                    Panel_rush_effect:removeAllChildren()
                    Panel_rush_effect:stopAllActions()
                    local effect = GameEffect.createEffect(self, 4, 108, nil, nil, false, false)
                    effect:setPosition(Panel_rush_effect:getContentSize().width / 2,
                        Panel_rush_effect:getContentSize().height / 2)
                    if self.tmpData[i].pinzhi >= 6 then
                        effect:setAnimation(0, "animation_1", false)
                    else
                        effect:setAnimation(0, "animation", false)
                    end
                    effect:addTo(Panel_rush_effect)
                end
                -- 高品质判断
                if (self.tmpData[i].pinzhi > self.heroData.attendant.gezhi[i].pinzhi) and (self.tmpData[i].pinzhi >= self.betterQuality) then
                    self.isBetter = true
                end
            end
            g_setLabelScale(Text_load_num)
        else
            self.before_data[i]:hide()
            self.after_data[i]:hide()
            self.image_gos[i]:hide()
        end
    end
end

function UIMyHeroFollower:getPvPbasic()
    local curData = { pvp1 = 0, pvp2 = 0 }
    local nextData = { pvp1 = 0, pvp2 = 0 }
    for i, v in ipairs(g_tabSrc("TAB_Follower")) do
        if v.Lv <= self.heroData.attendant.grade and next(v.u_Pvpbasic[1]) then
            curData.pvp1 = v.u_Pvpbasic[1][2] + curData.pvp1
            curData.pvp2 = v.u_Pvpbasic[2][2] + curData.pvp2
        end
        if v.Lv == self.heroData.attendant.grade + 1 then
            nextData.pvp1 = curData.pvp1 + v.u_Pvpbasic[1][2]
            nextData.pvp2 = curData.pvp2 + v.u_Pvpbasic[2][2]
        end
    end
    return { curData, nextData }
end

function UIMyHeroFollower:getPercent(index,property,pinzhi,value)
    local tab = {}
    for i, v in ipairs(g_tabSrc("TAB_FollowerRandom")) do
        if v.RandomType == index and v.Property == property then
            tab = v.u_Pinzhi
            break
        end
    end


    return value / tab[1][4]

    -- for i, v in ipairs(tab) do
    --     if v[1] == pinzhi then
    --         -- 总进度
    ----         -- dump(v[4])
    ----         -- dump(v[3])
    ----         dump(value / v[4])
    --         local allProgress = math.abs(v[4] - v[3])
    --         -- 当前进度
    --         local curProgress = math.abs(value - v[3])
    ----         -- dump(curProgress / allProgress)
    --         -- return curProgress / allProgress

    --         return math.floor(value / v[4])
            
    --     end
    -- end
end
function UIMyHeroFollower:setLock(sender)
    if table.indexof(self.locks, sender.index) then
        table.remove(self.locks, table.indexof(self.locks, sender.index))
    else
        -- 锁定属性组限制
        if #g_tab("TAB_Follower", self.heroData.attendant.grade + 1, "u_PvpRandom") - 1 == #self.locks then
            g_showTipsById(4128, #self.locks)
            return
        end
        table.insert(self.locks, sender.index)
    end
    sender:setBright(not sender:isBright())
    self:updateCost()
end

function UIMyHeroFollower:updateCost()
    local tab1 = { 1, 3 }
    local tab2 = { 1, 2, 3 }
    local use_tab = nil
    if next(self.locks) then
        use_tab = tab2
    else
        use_tab = tab1
    end
    for i = 1, (#use_tab) do
        -- if #self.followerData.u_PvpRandom >= 1 and i <= #self.followerData.u_RefreshCost then
        -- if next(self.locks) then
        if not next(self.locks) then
            self.Text_use:setPositionX(self.Text_use.initX + 80)
            self.Panel_costs[1]:setPositionX(self.Panel_costs[1].initX + 80)
            self.Panel_costs[3]:setPositionX(self.Panel_costs[3].initX - 80)
            self.Panel_costs[2]:hide()
        else
            self.Panel_costs[2]:show()
            self.Text_use:setPositionX(self.Text_use.initX )
            self.Panel_costs[1]:setPositionX(self.Panel_costs[1].initX)
            self.Panel_costs[2]:setPositionX(self.Panel_costs[2].initX)
            self.Panel_costs[3]:setPositionX(self.Panel_costs[3].initX)
        end

        if self.followerData.u_RefreshCost[i] and next(self.followerData.u_RefreshCost[i]) then
            local Image_item = g_seekWidgetByName(self.Panel_costs[use_tab[i]], "Image_item_" .. use_tab[i])
            g_showItemTips(Image_item, { configid = self.followerData.u_RefreshCost[i][1] })
            g_loadTextureByCode(Image_item, "res/icon/Item/item_" .. self.followerData.u_RefreshCost[i][1] .. ".png",
                self)
            local Text_num = g_seekWidgetByName(self.Panel_costs[use_tab[i]], "Text_num_" .. use_tab[i])
            local cost_num = self.followerData.u_RefreshCost[i][2]
            Text_num:setString(g_getBigNumString(ItemCache.getItemCount(self.followerData.u_RefreshCost[i][1])) ..
            "/" .. cost_num)
            if cost_num > ItemCache.getItemCount(self.followerData.u_RefreshCost[i][1]) then
                Text_num:setColor(cc.c3b(255, 0, 0))
            else
                Text_num:setColor(cc.c3b(0, 255, 0))
            end
        else
            local locks = g_tab("TAB_FollowerLock", #self.locks, "u_LockCost")
            local Image_item = g_seekWidgetByName(self.Panel_costs[use_tab[i]], "Image_item_" .. use_tab[i])
            g_showItemTips(Image_item, { configid = locks[1][1] })
            local Text_num = g_seekWidgetByName(self.Panel_costs[use_tab[i]], "Text_num_" .. use_tab[i])
            g_loadTextureByCode(Image_item,
                "res/icon/Item/item_" .. locks[1][1] .. ".png",
                self)
            Text_num:setString(g_getBigNumString(ItemCache.getItemCount(locks[1][1])) ..
            "/" .. locks[1][2])

            if locks[1][2] > ItemCache.getItemCount(locks[1][1]) then
                Text_num:setColor(cc.c3b(255, 0, 0))
            else
                Text_num:setColor(cc.c3b(0, 255, 0))
            end
        end
        -- else
        -- end
    end

    -- 锁定道具消耗
    -- if self.lock_tips then
    --     self.lock_tips:removeFromParent()
    --     self.lock_tips = nil
    -- end
    -- if next(self.locks) then
    --     if ItemCache.getItemCount(g_tab("TAB_FollowerLock", #self.locks, "u_LockCost")[1][1]) <
    --         g_tab("TAB_FollowerLock", #self.locks, "u_LockCost")[1][2] then
    --         self.lock_tips = g_createRichLabelByCopy(self.Text_before_tips, string.format(g_getStrById(4267),
    --         g_tab("TAB_FollowerLock", #self.locks, "u_LockCost")[1][1],
    --         g_getBigNumString(ItemCache.getItemCount(g_tab("TAB_FollowerLock", #self.locks, "u_LockCost")[1][1]))) ..
    --         "/" ..
    --         g_tab("TAB_FollowerLock", #self.locks, "u_LockCost")[1][2])
    --     else
    --         self.lock_tips = g_createRichLabelByCopy(self.Text_before_tips, string.format(g_getStrById(4086),
    --         g_tab("TAB_FollowerLock", #self.locks, "u_LockCost")[1][1],
    --         g_getBigNumString(ItemCache.getItemCount(g_tab("TAB_FollowerLock", #self.locks, "u_LockCost")[1][1]))) ..
    --         "/" ..
    --         g_tab("TAB_FollowerLock", #self.locks, "u_LockCost")[1][2])
    --     end
    -- else
    --     self.Text_before_tips:hide()
    -- end
end

function UIMyHeroFollower:build()
    local cost = self:getFollower().u_RefreshCost
    ---- dump(cost)
    for i, v in ipairs(cost) do
        if ItemCache.getItemCount(cost[i][1]) < cost[i][2] then
            return g_openDlgWithName("UIGetAway", nil, { cost[i][1] })
        end
    end

    -- 锁定道具消耗
    if next(self.locks) then
        local lock_cost = g_tab("TAB_FollowerLock",#self.locks,"u_LockCost")
        -- dump(lock_cost)
        for i, v in ipairs(lock_cost) do
            if ItemCache.getItemCount(v[1]) < v[2] then
                return g_openDlgWithName("UIGetAway", nil, { v[1] })
            end
        end
    end
    local send_msg = function ()
        local reader = hero_pb.MSG_HERO_ATTENDANT_BUILD_REQ()
        reader.hero_id = self.heroData.id
        -- 属性加锁
        for i, v in ipairs(self.locks) do
            -- table.insert(reader.lockindex, v)
            reader.lockindex:append(v)
        end
        NetWorkManager.sendMsg(msg_pb.MSGID_HERO_ATTENDANT_BUILD_REQ, reader)
        self.isBetter = false
        g_gray(self.Button_build)
    end
    -- 高品质提示
    if self.isBetter then
        g_openDlgWithName("UISureAgain"):setData(string.format(g_getStrById(4129)), send_msg)
    else
        send_msg()
    end

end

function UIMyHeroFollower:save()
    local reader = hero_pb.MSG_HERO_ATTENDANT_BUILDSAVE_REQ()
    reader.hero_id = self.heroData.id
    NetWorkManager.sendMsg(msg_pb.MSGID_HERO_ATTENDANT_BUILDSAVE_REQ, reader)
end

function UIMyHeroFollower:jihuo()
    local cost = self:getFollower().u_Cost
    for i, v in ipairs(cost) do
        if ItemCache.getItemCount(cost[i][1]) < cost[i][2] then
            return g_openDlgWithName("UIGetAway", nil, { cost[i][1] })
        end
    end

    local reader = hero_pb.MSG_HERO_ATTENDANT_UP_REQ()
    reader.hero_id = self.heroData.id
    NetWorkManager.sendMsg(msg_pb.MSGID_HERO_ATTENDANT_UP_REQ, reader)

end

function UIMyHeroFollower:getFollower()
    return g_tab("TAB_Follower", self.heroData.attendant.grade + 1)
end

function UIMyHeroFollower:onExit( ... )
    NetWorkManager.sendMsg(msg_pb.MSGID_WORLDRANK_ATTENDANT_LIST_REQ)
end

function UIMyHeroFollower:onMessage(msgId, reader)
    if msgId == msg_pb.MSGID_HERO_ATTENDANT_UP_RESP then
        if reader.returncode == 0 then
            g_openDlgWithName("UIMyHeroFollowerUp", nil, { heroData = self.heroData })
            self:updateHeroInfo()
            self.isSave = true
            self.isBetter = false
        end
    elseif msgId == msg_pb.MSGID_HERO_ATTENDANT_BUILD_RESP then
        if reader.returncode == 0 then
            self.heroData = HeroCache.getHeroInfo(self.heroData.id)
            self.isSave = false
            self.isNew = true
            self:updateAttribute()
            g_disGray(self.Button_build)
        end
    elseif msgId == msg_pb.MSGID_HERO_ATTENDANT_BUILDSAVE_RESP then
        if reader.returncode == 0 then
            self.isSave = true
            self.isNew = false
            self.isBetter = false
            self:updateAttribute()
        end
    elseif msgId == msg_pb.MSGID_HERO_ATTENDANT_RECYCLE_RESP then
        self:updateHeroInfo()
    end


end

return UIMyHeroFollower
