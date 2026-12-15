local UIForceMain = class("UIForceMain",UIBase)

function UIForceMain:initUI()
    self.csbPath = "res/ccs/UIForceMain.csb"
	self:createNode()
end

function UIForceMain:onInit()
    self:initUI()
    self.selectPage = self._args.selectPage or 1 
    self.jumpId = self._args.jumpId
    self.orbData = g_tabSrc("TAB_Orbment")
    self.isFirst = true
    self.nodes.ListView_show:show()
    self.ListView_show = self.nodes.ListView_show
    self._root = g_seekWidgetByName(self._csbRoot,"Panel_root1")
    g_seekWidgetByName(self._root,"Button_back",handler(self,self.close))
    self.Button_synthetic = g_seekWidgetByName(self._root,"Button_synthetic",handler(self,self.openSynthetic))
    g_seekWidgetByName(self._root,"Button_bonus",handler(self,self.openBonus))
    g_seekWidgetByName(self._root,"Button_ques",handler(self,self.openRule))
    g_seekWidgetByName(self._root,"Button_preview",handler(self,self.openPreview))
    self:addReddot(self.__cname, self.Button_synthetic, -10, -15, orbmentCache.gmesAllComp, 1,"")
    self.Button_base = g_seekWidgetByName(self._root,"Button_base",handler(self,self.changePage),nil,1)
    self.Button_middle = g_seekWidgetByName(self._root,"Button_middle",handler(self,self.changePage),nil,1)
    self.Button_high = g_seekWidgetByName(self._root,"Button_high",handler(self,self.changePage),nil,1)
    self.btns = {self.Button_base,self.Button_middle,self.Button_high}
    self.texts = {self.nodes.Text_base,self.nodes.Text_middle,self.nodes.Text_high}
    local data = {}
    for i, v in ipairs(self.orbData) do
        data[v.Group] = data[v.Group] or {}
        table.insert(data[v.Group],v)
    end
    for i, v in ipairs(self.btns) do
        ExtendGameObject(v)
        v.index = i
        local d = data[i+1]
        local posx = -10
        if i == 3 then
            posx = -65
        end
        self:addReddot(self.__cname, v, posx, -15, orbmentCache.groupReddot, 1,{data = d})
    end
    if self.jumpId and self.jumpId == 1004 then
        self:openSynthetic()
    end
    self.deflectorImage = {
        "ui_forcemain_14.png",
        "ui_forcemain_15.png",
        "ui_forcemain_16.png",
    }
    self.dibanImage = {
        "ui_forcemain_01.png",
        "ui_forcemain_02.png",
        "ui_forcemain_03.png"
    }
    self.nameImage = {
        "ui_forcemain_17.png",
        "ui_forcemain_18.png",
        "ui_forcemain_19.png",
        "ui_forcemain_20.png",
        "ui_forcemain_21.png",
        "ui_forcemain_22.png",
        "ui_forcemain_23.png",
        "ui_forcemain_24.png",
        "ui_forcemain_25.png",
        "ui_forcemain_26.png",
        "ui_forcemain_27.png",
    }
    self.downImage = {
        "ui_forcemain_09.png",
        "ui_forcemain_10.png",
        "ui_forcemain_11.png"
    }
    self.nameColor = {
        "9DD7FF",
        "FECBFE",
        "FFD900",
    }

    self:changePage({index = self.selectPage or 1})
end    

function UIForceMain:changePage(sender)
    if self.isFirst then
    else 
        if self.selectPage == sender.index  then
            return
        end    
    end
    self.selectPage = sender.index
    self.isFirst = false
    self:updateBtns()
    self.showData = {}
    for i, v in ipairs(self.orbData) do
        if v.Group == self.selectPage+1 then
            table.insert(self.showData,v)
        end
    end
    self.itemIndex = 0
    self.removeType = true
    self:initListView_show()
end

function UIForceMain:updateBtns()
    for i, v in ipairs(self.btns) do
        if i == self.selectPage then
            v:setBright(false)
            self.texts[i]:setColor(cc.c3b(113,49,11))
        else
            v:setBright(true)
            self.texts[i]:setColor(cc.c3b(242,226,176 ))
		end
    end
end

function UIForceMain:initListView_show()
    local data = table.clone(self.showData)
    table.sort( data, function(a,b)
        return a.sort < b.sort
    end )
    if self.removeType then 
        self.nodes.ListView_show:stopAllActions()
        self.nodes.ListView_show:removeAllChildren()
        local args = {
            parentUI = self, -- 父节点
            listView = self.nodes.ListView_show, -- 列表
            num = 1, --每行多少列
            datas = data, --所有数据
            item = self.nodes.Panel_show, -- 需要多次创建的控件
            updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
            maxNum = #data, --最大数据  应该跟datas 长度 一样
            itemAction = nil, -- 控件效果 有默认的
            parentLayer = nil, -- 默认参数 可以不传
            boder = nil, -- 默认参数 可以不传 会自动计算
            index = nil, -- 默认参数 可以不传 默认从1 开始
            haveAction = nil, -- 是否要动画
            showNum = 16 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
        }
        g_createListViewItemNew(args)
    else
        for i,v in ipairs(self.nodes.ListView_show.cells) do
            if v and v ~= "nil" then
                v.allDatas = data
                v.data = data[i]
                dump(v)
                self:updateItem(v)
            end
        end
    end
end

function UIForceMain:getHeroData(data,i)
    for i, v in ipairs(data) do
        if v.key == i then
            return v
        end
    end
end

function UIForceMain:updateItem(item)
    self.itemIndex = self.itemIndex +1
    local data = item.data
    local orbmentData = orbmentCache.getOrbmentByConfigid(data.id)
    local starData = orbmentCache.getForceAtt(data.StarID)
    local isLock = true
    self:remReddot(item)
    if not orbmentData then
        self:addReddot(self.__cname, item, -5, -30, orbmentCache.reddotLock, 1,data)
        isLock = false
    else
        self:addReddot(self.__cname, item, -5, -30, orbmentCache.reddotCanGmt, 1,{data = data ,starData = starData[orbmentData.star],orbData = orbmentData})
    end
    local Image_mission_bg = g_seekWidgetByName(item,"Image_mission_bg")
    local Image_up = g_seekWidgetByName(item,"Image_up")
    local Text_name = g_seekWidgetByName(item,"Text_name")
    local Text_see = g_seekWidgetByName(item,"Text_see",handler(self,self.openHigh))
    local Button_see = g_seekWidgetByName(item,"Button_see",handler(self,self.openHigh))
    local Image_down = g_seekWidgetByName(item,"Image_down")
    local Image_diban = g_seekWidgetByName(item,"Image_diban")
    local Image_xiahua = g_seekWidgetByName(item,"Image_xiahua")
    local Text_crystal_lv = g_seekWidgetByName(item,"Text_crystal_lv")
    local Text_skill_max = g_seekWidgetByName(item,"Text_skill_max")
    local Image_skill_maxbg = g_seekWidgetByName(item,"Image_skill_maxbg"):hide()
    if orbmentData then
        Image_skill_maxbg:show()
        Text_skill_max:setString(string.format(g_getStrById(3759),orbmentData.skill_lv))
    end
    Text_see.data = data
    Button_see.data = data
    Image_mission_bg:loadTexture('ui_forcemain_0'..(data.Group + 2)..'.png',1)
    Image_up:loadTexture(self.deflectorImage[self.selectPage],1)
    Text_name:setString(data.s_Name)
    -- Image_name:loadTexture(self.nameImage[data.id],1)
    Image_diban:loadTexture(self.dibanImage[self.selectPage],1)
    Image_down:loadTexture(self.downImage[self.selectPage],1)
    self:addTouchEventListenerWithType(item,handler(self,self.actCry))
    local panel_force
    local Image_force
    for i = 1, 3 do
        if i+1 == data.Group then
            panel_force = g_seekWidgetByName(item,"panel_force_"..i):show()
            Image_force = g_seekWidgetByName(item,"Image_force_"..i)
        else
            g_seekWidgetByName(item,"panel_force_"..i):hide()    
        end
    end
    dump(data.Icon)
    Image_force:loadTexture('ui_forcemain_'..(data.Icon)..'.png',1)
    local allLevel = 0
    for i = 1, data.GemLimit do
        local panel_crystal = g_seekWidgetByName(panel_force,"panel_crystal_"..i)
        ExtendGameObject(panel_crystal)
        panel_crystal.index = data.id
        panel_crystal.pos = i
        local Image_crystal_item = g_seekWidgetByName(panel_crystal,"Image_crystal_item")
        ExtendGameObject(Image_crystal_item)
        Image_crystal_item.index = data.id
        Image_crystal_item.pos = i
        Image_crystal_item.data = data
        local Image_lv = g_seekWidgetByName(panel_crystal,"Image_lv")
        -- local Text_crystal_lv = g_seekWidgetByName(panel_crystal,"Text_crystal_lv")
        local Button_add = g_seekWidgetByName(panel_crystal,"Button_add",handler(self,self.addCrystal))
        ExtendGameObject(Button_add)
        Button_add.index = data.id
        Button_add.pos = i
        Button_add.data = data
        local Image_lock = g_seekWidgetByName(panel_crystal,"Image_lock")
        if not isLock then
            Image_lock:show()
            Image_crystal_item:hide()
            -- Image_lv:hide()
            Button_add:hide()
        else
            local holes = orbmentData.grid[i]
            if holes  then
                Image_lock:hide()
                -- Text_lock_star:hide()
                local grid = orbmentData.grid[i]
                -- self:addReddot(self.__cname, panel_crystal, -10, -15, orbmentCache.reddotGmtIndex, 1,{grid = grid,starData = starData[orbmentData.star],index = i})
                if tonumber(grid.value) == 0 then
                    -- orbmentCache.reddotGmtIndex(starData,index)
                    Button_add:show()
                    Image_crystal_item:hide()
                    -- Image_lv:hide()
                else
                    
                    Button_add:hide()  
                    Image_crystal_item:show()
                    -- Image_lv:show()
                    local gridData = orbmentCache.getOrbData(grid.value)
                    self:addTouchEventListenerWithType(Image_crystal_item,handler(self,self.openCrystal))
                    Image_crystal_item.parm = {data = data,index = i,orb = orbmentData,grid = gridData}
                    self:loadIcon(Image_crystal_item,"Item","item_"..gridData.info.Icon)
                    -- Text_crystal_lv:setString(gridData.Level)
                    allLevel = allLevel + gridData.Level
                end
            else
                Image_lock:show()
                Image_crystal_item:hide()
                -- Image_lv:hide()
                Button_add:hide()    
            end   
        end
    end
    item.isLock = isLock

    ExtendGameObject(item)
    local Panel_force_effect = g_seekWidgetByName(panel_force,"Panel_force_effect")
    -- ExtendGameObject(Panel_force_effect)
    Panel_force_effect:removeAllChildren()
    local gameEffect = GameEffect.createEffect(self,4,282,nil,nil,false,false)
    gameEffect:setPosition(Panel_force_effect:getContentSize().width/2, Panel_force_effect:getContentSize().height/2)
    gameEffect:addTo(Panel_force_effect)
    gameEffect:setScale(0.5)
    gameEffect:setAnimation(0,"animation_"..data.id,true)
    item.effect = gameEffect
    local Text_force_name = g_seekWidgetByName(item,"Text_force_name")
    local Text_skill_des = g_seekWidgetByName(item,"Text_skill_des")
    -- local Text_crystal_lv = g_seekWidgetByName(item,"Text_crystal_lv")
    local Image_mission_mask = g_seekWidgetByName(item,"Image_mission_mask"):hide()
    local Panel_star_main = g_seekWidgetByName(item,"Panel_star")
    if not item.Panel_star_main then
        item.Panel_star_main = Panel_star_main
    end
    Panel_star_main = item.Panel_star_main
    local ListView_hero = g_seekWidgetByName(item,"ListView_hero")
    ListView_hero:removeAllChildren()
    local heros = data.Pos + data.ExtraPos
    if heros <= 1 then
        local hero = self.nodes.Panel_hero:clone()
        hero:hide() 
        ListView_hero:addChild(hero)
    end
    for i = 1, heros do
        local hero = self.nodes.Panel_hero:clone()
        local Panel_root = g_seekWidgetByName(hero,"Panel_root",handler(self,self.addHero)):hide()
        local Image_bg = g_seekWidgetByName(hero,"Image_bg")
        Image_bg:loadTexture("quality_bg_0.png",1)
        Panel_root:setPosition(0,0)
        ExtendGameObject(Panel_root)
        Panel_root.index = data.id
        Panel_root.pos = i
        local Button_add = g_seekWidgetByName(hero,"Button_add",handler(self,self.addHero)):hide()
        ExtendGameObject(Button_add)
        Button_add.index = data.id
        Button_add.pos = i
        local Image_lock = g_seekWidgetByName(hero,"Image_lock",handler(self,self.lockHero)):hide()
        ExtendGameObject(Image_lock)
        Image_lock.data = data
        Image_lock.pos = i
        local isCanLock = false
        if not isLock then
            isCanLock = false
            Image_lock:show()
            Button_add:hide()
        else
            self:remReddot(hero)
            local heroconfigid = orbmentData.heroids[i]
            if heroconfigid then
                Image_lock:hide()
                self:addReddot(self.__cname, hero, -10, -15, orbmentCache.reddothero, 1,heroconfigid)
                if tonumber(heroconfigid.value) == 0 then
                    Panel_root:hide()
                    Button_add:show()

                else
                    Panel_root:show()
                    Button_add:hide()  
                    local heroData = HeroCache.getHeroInfo(heroconfigid.value)  
                    heroData.heroInfo = g_tab("TAB_Hero",heroData.configid)
                    local Image_icon = g_seekWidgetByName(Panel_root,"Image_icon")
                    local Image_race_type = g_seekWidgetByName(Panel_root,"Image_race_type")
                    local Text_lv = g_seekWidgetByName(Panel_root,"Text_lv")
                    local Panel_star = g_seekWidgetByName(Panel_root,"Panel_star")
                    local Panel_star_high = g_seekWidgetByName(Panel_root,"Panel_star_high")
                    Text_lv:setString(heroData.lv)
                    local baseInfo = LocalData.getHeroBaseInfo(heroData.configid,heroData.star)
                    if heroData and heroData.skinid and heroData.skinid > 0 then
                        self:loadIcon(Image_icon,"HeroHead","herohead_"..baseInfo.Icon..g_tab('TAB_Skin', heroData.skinid, 's_ModelId'))
                    else
                        if baseInfo then
                            self:loadIcon(Image_icon,"HeroHead","herohead_"..baseInfo.Icon)
                        end
                    end
                    Image_bg:loadTexture("quality_bg_" .. baseInfo.Quality .. ".png",1)
                    ExtendGameObject(Image_race_type)
                    Image_race_type:loadTexture(GameConst.RaceImage[heroData.heroInfo.HeroRace],1)
                    g_setStar(Panel_star,Panel_star_high,heroData.star)
                end
            else
                
                if #starData <= orbmentData.star then
                    isCanLock = true
                    self:addReddot(self.__cname, hero, -10, -15,  orbmentCache.lockHero, 1,{data = data})
                end
                
                Image_lock:show()
                Button_add:hide()
            end
        end
        Image_lock.isLock = isLock
        Image_lock.isCanLock = isCanLock
        Image_lock.star = #starData
        ListView_hero:addChild(hero)
    end
    for i = 1 ,7 do
        local star = g_seekWidgetByName(Panel_star_main,"Image_star_"..i):show()
        local star_light = g_seekWidgetByName(star,"Image_light"):show()
        if i > #starData then
            star:hide()
        elseif i == #starData and self.removeType then
            Panel_star_main:setPositionX(Panel_star_main:getPositionX() + (star:getContentSize().width / 2 * ( 7 - i )))
        end
        if not isLock then
            star_light:hide()
        else
            
            if i> orbmentData.star then
                star_light:hide()
            end    
        end
    end
    if not isLock then
        Image_mission_mask:show()
        ExtendGameObject(Image_mission_mask)
        Image_mission_mask.data = data
        Text_crystal_lv:hide()
        Image_down:hide()
    else
        Image_mission_mask:hide()
        Image_down:show()
        Text_crystal_lv:show()
        Text_crystal_lv:setString(string.format(g_getStrById(14162),allLevel))
    end
    -- Text_force_name:setString(data.s_Name)
    local itemData = g_tab("TAB_Item",data.Icon)
    -- Text_force_name:setColor(g_convertColor(g_tab("TAB_Color",itemData.Quality+1,"s_Color")))
    local lv = 1
    if isLock then
        lv = orbmentData.skill_lv
    end
    local skill = self:getSkill(data.Skill,lv)
    local skillData = g_tab("TAB_Skill",skill)
    Text_skill_des:setString(skillData.s_Describe)
    -- Text_name:setColor(g_convertColor(g_tab("TAB_Color",itemData.Quality + 1,"s_Color")))
    if self.selectPage == 3 then
        Text_skill_des:setColor(g_convertColor("AF4E01"))
        Text_crystal_lv:setColor(g_convertColor("AF4E01"))
        Text_see:setColor(g_convertColor("AF4E01"))
        Image_xiahua:loadTexture('ui_forcemain_08.png',1)
    end
    if item.index == #self.showData then
        self:showReddot()
    end
end
function UIForceMain:getSkill(id,lv)
    local lv = lv
    local data = g_tabSrc("TAB_OrbmentSkill")
    if lv == 0 then
        lv = 1
    end
    for i, v in ipairs(data) do
        if tonumber(v.SkillGroup) == tonumber(id) and tonumber(v.Level) == lv then
            return v.SkillGroup*10 + lv
        end
    end
end
function UIForceMain:lockHero(sender)
    if not sender.isLock then
        return g_showTipsById(4692)
    end
    if not sender.isCanLock then
        local str = string.format(g_getStrById(23),sender.star)
        return g_openTips(str)
    end 
    g_openDlgWithName('UISureAgainCost', nil, {from = 'UIForceMain', u_ClearKey = sender.data.u_ExtraCost[1],pos = sender.pos,data = sender.data})
end

function UIForceMain:actCry(sender,data)
    -- g_openDlgWithName("UIForce",nil,{data = data[1],index = data[2]})
    if sender.isLock then
        g_openDlgWithName("UIForce",nil,{data = sender.data})
    else
        g_openDlgWithName("UIForceUnlock",nil,{data = sender.data})
    end
end

function UIForceMain:openSynthetic()
    g_openDlgWithName("UIForceSynthetic")
end

function UIForceMain:openBonus()
    g_openDlgWithName("UIForceTipsAtt")
end

function UIForceMain:openRule()
    g_openDlgWithName("UIRule",nil,{114}) 
end

function UIForceMain:openHigh(sender)
    g_openDlgWithName("UIForcehigh",nil,{data = sender.data})
end

function UIForceMain:onMessage(msgid,reader)
    if msgid == msg_pb.MSGID_ORBMENT_ACTIVATE_RESP  then
        if reader.returncode == 0 then
            self.removeType = false
            self:initListView_show()
        end
    elseif msgid == msg_pb.MSGID_ORBMENT_UPSTAR_RESP then
        if reader.returncode == 0 then
            self.removeType = false
            self:initListView_show()
        end
    elseif msgid == msg_pb.MSGID_ORBMENT_MOUNTUP_RESP then
        if reader.returncode == 0 then
            self.removeType = false
            self:initListView_show()
        end
    elseif msgid == msg_pb.MSGID_ORBMENT_MOUNTDOWM_RESP then   
        if reader.returncode == 0 then
            self.removeType = false
            self:initListView_show()
        end
    elseif msgid == msg_pb.MSGID_ORBMENT_GEMUP_RESP then   
        if reader.returncode == 0 then
            local orb = {}
            for i, v in ipairs(reader.orbment) do
                orb = orbmentCache.info[v.configid]
            end
            local orbData = {}
            for i, v in ipairs(self.showData) do
                if v.id == orb.configid then
                    orbData = v
                    break
                end
            end
            self.removeType = false
            self:initListView_show()
            local allItem = self.nodes.ListView_show.cells
            for i, v in ipairs(allItem) do
                if v.data.id == orb.configid then
                    local panel_force = g_seekWidgetByName(v,"panel_force_"..(orbData.Group-1))
                    local Panel_on_effect = g_seekWidgetByName(panel_force,"Panel_on_effect")
                    Panel_on_effect:removeAllChildren()
                    local func = function()
                        local orbmentData = orbmentCache.getOrbmentByConfigid(v.data.id)
                        local starData = orbmentCache.getForceAtt(v.data.StarID)
                        local isLock = true
                        local panel_force
                        for i = 1, 3 do
                            if i+1 == v.data.Group then
                                panel_force = g_seekWidgetByName(v,"panel_force_"..i):show()
                            else
                                g_seekWidgetByName(v,"panel_force_"..i):hide()    
                            end
                        end
                        for i = 1, v.data.GemLimit do
                            local panel_crystal = g_seekWidgetByName(panel_force,"panel_crystal_"..i)
                            local Image_crystal_item = g_seekWidgetByName(panel_crystal,"Image_crystal_item")
                            self:remReddot(panel_crystal)
                            -- local Image_lv = g_seekWidgetByName(panel_crystal,"Image_lv")
                            -- local Text_crystal_lv = g_seekWidgetByName(panel_crystal,"Text_crystal_lv")
                            local Button_add = g_seekWidgetByName(panel_crystal,"Button_add",handler(self,self.addCrystal))
                            local Image_lock = g_seekWidgetByName(panel_crystal,"Image_lock")
                            if not isLock then
                                Image_lock:show()
                                Image_crystal_item:hide()
                                -- Image_lv:hide()
                                Button_add:hide()
                            else
                                local holes = starData[orbmentData.star].u_Holes
                                if holes[i]  then
                                    Image_lock:hide()
                                    local grid = orbmentData.grid[i]
                                    if tonumber(grid.value) == 0 then
                                        Button_add:show()
                                        Image_crystal_item:hide()
                                        -- Image_lv:hide()
                                    else
                                        Button_add:hide()  
                                        Image_crystal_item:show()
                                        -- Image_lv:show()
                                        local gridData = orbmentCache.getOrbData(grid.value)
                                        self:loadIcon(Image_crystal_item,"Item","item_"..gridData.info.Icon)
                                        -- Text_crystal_lv:setString(gridData.Level)
                                    end
                                else
                                    Image_lock:show()
                                    Image_crystal_item:hide()
                                    -- Image_lv:hide()
                                    Button_add:hide()    
                                end   
                            end
                        end

                    end
                    -- func()
                    -- GameEffect.createEffect(self,247,function(obj)
                    --     Panel_on_effect:addChild(obj)
                    --     -- GameEffect.setAnimation(obj,0,"animation_2",false,function ()
                    --     --     self:initListView_show()
                    --     --     -- local orbmentData = orbmentCache.getOrbmentByConfigid(v.data.id)
                    --     --     -- local starData = orbmentCache.getForceAtt(v.data.StarID)
                    --     --     -- local isLock = true
                    --     --     -- local panel_force
                    --     --     -- for i = 1, 3 do
                    --     --     --     if i+1 == v.data.Group then
                    --     --     --         panel_force = g_seekWidgetByName(v,"panel_force_"..i):show()
                    --     --     --     else
                    --     --     --         g_seekWidgetByName(v,"panel_force_"..i):hide()    
                    --     --     --     end
                    --     --     -- end
                    --     --     -- for i = 1, v.data.GemLimit do
                    --     --     --     local panel_crystal = g_seekWidgetByName(panel_force,"panel_crystal_"..i)
                    --     --     --     local Image_crystal_item = g_seekWidgetByName(panel_crystal,"Image_crystal_item")
                    --     --     --     self:remReddot(panel_crystal)
                    --     --     --     local Image_lv = g_seekWidgetByName(panel_crystal,"Image_lv")
                    --     --         -- local Text_crystal_lv = g_seekWidgetByName(panel_crystal,"Text_crystal_lv")
                    --     --     --     local Button_add = g_seekWidgetByName(panel_crystal,"Button_add",handler(self,self.addCrystal))
                               
                    --     --     --     local Image_lock = g_seekWidgetByName(panel_crystal,"Image_lock")
                                
                    --     --     --     if not isLock then
                    --     --     --         Image_lock:show()
                    --     --     --         Image_crystal_item:hide()
                    --     --     --         Image_lv:hide()
                    --     --     --         Button_add:hide()
                    --     --     --     else
                        
                    --     --     --         local holes = starData[orbmentData.star].u_Holes
                    --     --     --         if holes[i]  then
                    --     --     --             Image_lock:hide()
                    --     --     --             local grid = orbmentData.grid[i]
                    --     --     --             if tonumber(grid.value) == 0 then
                    --     --     --                 Button_add:show()
                    --     --     --                 Image_crystal_item:hide()
                    --     --     --                 Image_lv:hide()
                    --     --     --             else
                    --     --     --                 Button_add:hide()  
                    --     --     --                 Image_crystal_item:show()
                    --     --     --                 Image_lv:show()
                    --     --     --                 local gridData = orbmentCache.getOrbData(grid.value)
                    --     --     --                 self:loadIcon(Image_crystal_item,"Item","item_"..gridData.info.Icon)
                    --     --                     -- Text_crystal_lv:setString(gridData.Level)
                    --     --     --             end
                    --     --     --         else
                    --     --     --             Image_lock:show()
                    --     --     --             Image_crystal_item:hide()
                    --     --     --             Image_lv:hide()
                    --     --     --             Button_add:hide()    
                    --     --     --         end   
                    --     --     --     end
                    --     --     -- end
                    --     -- end)
                    -- end)
                    -- for i_ = 1, orbData.GemLimit do
                    --     if i_ == self.selectPos then
                    --         local force = g_seekWidgetByName(panel_force,"panel_crystal_"..i_)
                    --         local effect = g_seekWidgetByName(force,"Panel_crystal_effect")
                    --         effect:removeAllChildren()
                    --         -- GameEffect.createEffect(self,247,function(obj)
                    --         --     effect:addChild(obj)
                           
                    --         --     GameEffect.setAnimation(obj,0,"animation_1",false)
                    --         -- end)
                    --     end
                    -- end
                end
            end
           
        end
    elseif msgid == msg_pb.MSGID_ORBMENT_GEMDOWN_RESP then   
        if reader.returncode == 0 then
            self.removeType = false
            self:initListView_show()
        end
    elseif msgid == msg_pb.MSGID_ORBMENT_GRIDOPEN_RESP then  
        if reader.returncode == 0 then
            self.removeType = false
            self:initListView_show()
        end 
    elseif msgid == msg_pb.MSGID_ORBMENT_GETINFO_RESP then
        printLog(reader)
    end                         
end

function UIForceMain:openCrystal(sender,parm)
    -- g_openDlgWithName("UIForceMosaic",nil,{data = sender.data ,pos = sender.pos,orb = orbmentCache.info[sender.index]})
    g_openDlgWithName("UITipsGems",DlgManager._tips,sender.parm)
end

function UIForceMain:addCrystal(sender)
    self.selectPos = sender.pos
    g_openDlgWithName("UIForceMosaic",nil,{data = sender.data ,pos = sender.pos,orb = orbmentCache.info[sender.index]})
end
function UIForceMain:addHero(sender)
    g_openDlgWithName("UIForceSet",nil,{index = sender.index,pos = sender.pos,hero = orbmentCache.info[sender.index].heroids[sender.pos]})
end

function UIForceMain:openPreview()
    g_openDlgWithName("UIForcePreview")
end    

return UIForceMain