local UIForceEquip = class("UIForceEquip",UIBase)

function UIForceEquip:initUI()
    self.csbPath = "UI/Prefabs/UIForceEquip.prefab"
	self:createNode()
end

function UIForceEquip:onInit()
    self:initUI()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.data = g_tabSrc("TAB_Orbment")
    self.heroData = self._args.heroData
    if not next(self.data) then
        self.nodes.ListView_equip:hide()
        self.nodes.Image_no_list:show()
        return 
    end
    self.nodes.ListView_equip:show()
    self.nodes.Image_no_list:hide()
    self.Button_go = g_seekWidgetByName(self._root,"Button_go",handler(self,self.goForce))
    self.btns = {}
    self.isFirst = true
    for i = 1, 3 do
        local btn = g_seekWidgetByName(self._root,"Button_equip_"..i)
        local Text_btn = g_seekWidgetByName(btn,"Text_btn")
        btn.text = Text_btn
        UIBase:addTouchEventListenerWithType(btn,handler(self,self.changeType))
        ExtendGameObject(btn)
        btn.index = i
        table.insert(self.btns,btn)
    end
    local index = 1
    if self.heroData.orbmentid and self.heroData.orbmentid ~= 0 then
        index = self.data[self.heroData.orbmentid].Group - 1
        self.curHeroPage = index
    end
    self:changeType({index = index})
end

function UIForceEquip:goForce()
    g_openUIBySouceType(386)
end

function UIForceEquip:changeType(sender)
    if self.isFirst then
    else 
        if self.selectPage == sender.index  then
            -- return
        end    
    end
    self.selectIndex = nil
    self.selectPos = nil
    self.selectPage = sender.index
    self.isFirst = false
    self:updateBtns()
    self.showData = {}
    for i, v in ipairs(self.data) do
        if v.Group == self.selectPage+1 then
            table.insert(self.showData,v)
        end
    end
    self:initListView_equip()
    if self.heroData.orbmentid and self.heroData.orbmentid ~= 0 and self.curHeroPage == sender.index then
        local index = 2
        for i,v in ipairs(self.showData) do
            if v.id == self.heroData.orbmentid then
                index = i
                break
            end
        end
        if index > 2 then
            self.nodes.ListView_equip.jumpToIndexFunc(3)
        end
    end
end


function UIForceEquip:updateBtns()
    for i, v in ipairs(self.btns) do
        -- g_setBtnTextColor(i,self.selectPage,v,g_seekWidgetByName(v,"Text_btn"))
        if i ~= self.selectPage then
            -- v:setBright(false)
            v:setEnabled(true)
            g_seekWidgetByName(v,"Text_btn"):setColor(cc.c3b(242,226,176 ))
        else
            v:setEnabled(false)
            g_seekWidgetByName(v,"Text_btn"):setColor(cc.c3b(113,49,11 ))
            
		end
    end
end

function UIForceEquip:initListView_equip()
	self.ListView_equip = self.nodes.ListView_equip
	-- self.ListView_equip:InitGridView( 0, function(gridView, index, row, column)
    --     if index < 0  then
    --         return nil
    --     end

    --     local objItem = gridView:NewListViewItem("Panel_equip")
    --     ExtendGameObject(objItem.gameObject)
    --     objItem.gameObject.data = self.showData[index+1]
    --     objItem.gameObject.index = index+1
    --     self:updateItem(objItem.gameObject,self.showData[index+1],index)

    --     return objItem
    -- end)
    self.nodes.ListView_equip:stopAllActions()
    self.nodes.ListView_equip:removeAllChildren()
    local data = table.clone(self.showData)
    table.sort( data, function(a,b)
        return a.sort < b.sort
    end )
    local args = {
        parentUI = self, -- 父节点
        listView = self.nodes.ListView_equip, -- 列表
        num = 1, --每行多少列
        datas = data, --所有数据
        item = self.nodes.Panel_equip, -- 需要多次创建的控件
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
end

function UIForceEquip:puton(sender)
    local pos = 0
    for i, v in ipairs(sender.orb.heroids) do
        if v.value == 0 then
            pos = v.key
            break
        end    
    end
    if self.selectIndex and self.selectIndex ~= sender.data.id then
        pos = self.selectPos
    end
    if pos == 0 then
        return
    end
    local reader = orbment_pb.MSG_ORBMENT_MOUNTUP_REQ()
    reader.heroid = self.heroData.id
    reader.configid = sender.data.id
    reader.index = pos
    NetWorkManager.sendMsg(msg_pb.MSGID_ORBMENT_MOUNTUP_REQ,reader)
   
end

function UIForceEquip:putoff(sender)
    if (self.selectIndex and self.selectIndex ~= sender.data.id) or not self.selectIndex then
        if self.selectIndex then
            local child = GetChildren(g_seekWidgetByName(self._root,"Content"))
            for i, v in ipairs(child) do
                if v.data.id == self.selectIndex then
                    g_seekWidgetByName(v,"Button_putoff"):hide()
                    g_seekWidgetByName(v,"Button_puton"):hide()
                end
            end
        end
        if self.heroData.orbmentid then
            local reader = orbment_pb.MSG_ORBMENT_MOUNTDOWM_REQ()
            reader.heroid = self.heroData.id
            NetWorkManager.sendMsg(msg_pb.MSGID_ORBMENT_MOUNTDOWM_REQ,reader)
        end  
        for i, v in ipairs(sender.orb.heroids) do
            if v.value == 0 then
                local reader = orbment_pb.MSG_ORBMENT_MOUNTUP_REQ()
                reader.heroid = self.heroData.id
                reader.configid = sender.data.id
                reader.index = v.key
                NetWorkManager.sendMsg(msg_pb.MSGID_ORBMENT_MOUNTUP_REQ,reader)
                break
            end
        end
        return
    end
    if self.heroData.orbmentid then
        local reader = orbment_pb.MSG_ORBMENT_MOUNTDOWM_REQ()
        reader.heroid = self.heroData.id
        NetWorkManager.sendMsg(msg_pb.MSGID_ORBMENT_MOUNTDOWM_REQ,reader)
    end  
    if sender.orb.heroids[self.selectPos].value ~= 0 then
        local reader = orbment_pb.MSG_ORBMENT_MOUNTDOWM_REQ()
        reader.heroid = sender.orb.heroids[self.selectPos].value
        NetWorkManager.sendMsg(msg_pb.MSGID_ORBMENT_MOUNTDOWM_REQ,reader)
    end  
   
    local reader = orbment_pb.MSG_ORBMENT_MOUNTUP_REQ()
    reader.heroid = self.heroData.id
    reader.configid = sender.data.id
    reader.index = self.selectPos
    NetWorkManager.sendMsg(msg_pb.MSGID_ORBMENT_MOUNTUP_REQ,reader)
    
end

function UIForceEquip:updateItem(item)
    local data = item.data
    local Panel_equip_item = g_seekWidgetByName(item,"Panel_equip_item")
    local Text_equip_name = g_seekWidgetByName(item,"Text_equip_name")
    -- local Text_score = g_seekWidgetByName(item,"Text_score")
    local Button_puton = g_seekWidgetByName(item,"Button_puton",handler(self,self.puton))
    local Button_putoff = g_seekWidgetByName(item,"Button_putoff",handler(self,self.putoff))
    local Panel_skill_des = g_seekWidgetByName(item,"Panel_skill_des"):clone()
    local Text_skill_des  = g_seekWidgetByName(Panel_skill_des,"Text_skill_des")
    local ListView_skill_des = g_seekWidgetByName(item,"ListView_skill_des")
    local Text_lock = g_seekWidgetByName(item,"Text_lock")
    local Image_lock = g_seekWidgetByName(item,"Image_lock")
    local Text_use_now = g_seekWidgetByName(item,"Text_use_now"):hide()
    local Panel_force_star = g_seekWidgetByName(item,"Panel_force_star"):hide()
    local Text_force_level = g_seekWidgetByName(item,"Text_force_level")
    local Image_force_level_bg = g_seekWidgetByName(item,"Image_force_level_bg"):hide()
    Panel_force_star.initx = Panel_force_star:getPositionX()
    ListView_skill_des:pushBackCustomItem(Panel_skill_des)
    Text_equip_name:setString(data.s_Name)
    local itemData = g_tab("TAB_Item",data.Icon)
    -- Text_equip_name:setColor(g_convertColor(g_tab("TAB_Color",itemData.Quality,"s_Color")))
    Panel_equip_item:removeAllChildren()
    local nitem = G_ItemAll:icon({configid = data.Icon,netData = {configid = data.Icon,count = 0}})
    Panel_equip_item:addChild(nitem)
   
    local orbData = orbmentCache.info[data.id]
    local isLock = false
    if orbData then
        isLock = true
    end
    local skill
    if orbData then
        skill = self:getSkill(data.Skill,orbData.skill_lv)
        Image_lock:hide()
        Button_puton:show()
        Button_putoff:show()
        Text_lock:hide()
        Panel_force_star:show()
        Image_force_level_bg:show()
        local starData = orbmentCache.getForceAtt(data.StarID)
        local star_1 = g_seekWidgetByName(Panel_force_star,"Image_star_1")
        for i=1,7 do
            local star = g_seekWidgetByName(Panel_force_star,"Image_star_"..i):hide()
            if i <= #starData then
                star:show()
                if i <= orbData.star then
                    star:loadTexture("star_1.png",1)
                else
                    star:loadTexture("star_0.png",1)
                end
            end
        end
        local skillData = g_tab("TAB_Skill",skill)
        Text_force_level:setString(string.format(g_getStrById(3759), skillData.Level))
        Panel_force_star:setPositionX(Panel_force_star.initx - (#starData - 1)* 0.9 * (star_1:getContentSize().width - 15) / 2 + ((Panel_force_star:getContentSize().width - 25) / 2))
        -- Text_score:show()
        local heroName = ""
        for i, v in ipairs(orbData.heroids) do
            if tonumber(v.value) ~= 0 then
                local heroData = HeroCache.getHeroInfo(tonumber(v.value))
                heroData.heroInfo = g_tab("TAB_Hero",heroData.configid)
                heroName = heroData.heroInfo.s_Name .." "
            end
        end
        ExtendGameObject(Button_puton)
        ExtendGameObject(Button_putoff)
        Button_puton.orb = orbData
        Button_puton.data = data
        Button_putoff.orb = orbData
        Button_putoff.data = data
        if heroName == "" then
            -- Text_score:hide()
        else
            -- Text_score:setString(heroName)     
        end
        if tonumber(self.heroData.orbmentid) == 0 then
            Button_puton:show()
            Button_putoff:hide()
            local isKong = false
            for i, v in ipairs(orbData.heroids) do
                if v.value == 0 then
                    isKong = true
                end
            end
            if not isKong then
                Button_puton:hide()
            end   
        else
            local isKong = false
            for i, v in ipairs(orbData.heroids) do
                if v.value == 0 then
                    isKong = true
                end
            end
            Button_puton:hide()
            Button_putoff:show() 
            if not isKong then
                Button_putoff:hide()
            end   
        end
    else
        skill = self:getSkill(data.Skill,1)     
        Image_lock:show()
        Button_puton:hide()
        Button_putoff:hide()
        Text_lock:show()
        -- Text_score:hide()
    end
    if self.heroData.orbmentid == data.id then
        Button_putoff:hide()
    end
    local skillData = g_tab("TAB_Skill",skill)
    Text_skill_des:getVirtualRenderer():setMaxLineWidth(Panel_skill_des:getContentSize().width)
    Text_skill_des:ignoreContentAdaptWithSize(true)
    Text_skill_des:setString(skillData.s_Describe)
    
    dump(Text_skill_des:getAutoRenderSize())
    local ListView_hero = g_seekWidgetByName(item,"ListView_hero")
    ListView_hero:removeAllChildren()
    local heros = data.Pos + data.ExtraPos
    for i = 1, heros do
        local hero = self.nodes.Panel_hero:clone()
        local Image_Select = g_seekWidgetByName(hero,"Image_select"):hide()
        local Panel_root = g_seekWidgetByName(hero,"Panel_root",handler(self,self.addHero)):hide()
        local Image_bg = g_seekWidgetByName(hero,"Image_bg")
        Image_bg:loadTexture("quality_bg_0.png",1)
        ExtendGameObject(Panel_root)
        Panel_root.index = data.id
        Panel_root.pos = i
        Panel_root.Button_puton = Button_puton
        Panel_root.Button_putoff = Button_putoff
        Panel_root.orb = orbData
        Panel_root.Image_Select = Image_Select
        local Button_add = g_seekWidgetByName(hero,"Button_add"):hide()
        ExtendGameObject(Button_add)
        Button_add.index = data.id
        Button_add.pos = i
        Button_add.Button_puton = Button_puton
        Button_add.Button_putoff = Button_putoff
        Button_add.orb = orbData
        Button_add.Image_Select = Image_Select

        local Image_lock = g_seekWidgetByName(hero,"Image_lock",handler(self,self.lockHero)):hide()
        ExtendGameObject(Image_lock)
        Image_lock.data = data
        Image_lock.pos = i
        Image_lock.isLock = isLock
        local Text_name = g_seekWidgetByName(hero,"Text_name"):hide()
        local isCanLock = false
        if orbData then
            local heroconfigid = orbData.heroids[i]
            if heroconfigid then
                Image_lock:hide()
                if tonumber(heroconfigid.value) == 0 then
                    Panel_root:hide()
                    Button_add:show()
                else
                    Panel_root:show()
                    Button_add:hide()  
                    local heroData = HeroCache.getHeroInfo(heroconfigid.value)  
                    local Image_icon = g_seekWidgetByName(Panel_root,"Image_icon")
                    local Image_race_type = g_seekWidgetByName(Panel_root,"Image_race_type")
                    local Text_lv = g_seekWidgetByName(Panel_root,"Text_lv")
                    local Panel_star = g_seekWidgetByName(Panel_root,"Panel_star")
                    local Panel_star_high = g_seekWidgetByName(Panel_root,"Panel_star_high")
                    Panel_root.heroData = heroData
                    Text_name:show()
                    Text_lv:setString(heroData.lv)
                    local baseInfo = LocalData.getHeroBaseInfo(heroData.configid,heroData.star)
                    Text_name:setString(heroData.heroInfo.s_Name)
                    if heroData.id == self.heroData.id then
                        Text_use_now:show()
                    end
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
                if #orbmentCache.getForceAtt(data.StarID) <= orbData.star then
                    isCanLock = true
                end
                Image_lock.isCanLock = isCanLock
                Image_lock.star = #orbmentCache.getForceAtt(data.StarID)
                Image_lock:show()
                Button_add:hide()
            end
        else
            Image_lock:show()
            Button_add:hide()    
        end    
        ListView_hero:addChild(hero)
    end

end
function UIForceEquip:getSkill(id,lv)
    local lv = lv
    local data = g_tabSrc("TAB_OrbmentSkill")
    local skillLevel = 1
    if lv == 0 then
        lv = 1
    end
    for i, v in ipairs(data) do
        if tonumber(v.SkillGroup) == tonumber(id) and tonumber(v.Level) == lv then
            return v.SkillGroup*10 + lv
        end
    end
    return skillLevel
end
function UIForceEquip:onMessage(msgid,reader)
    if msgid == msg_pb.MSGID_ORBMENT_MOUNTUP_RESP then
        self:close()
    elseif msgid == msg_pb.MSGID_ORBMENT_MOUNTDOWM_RESP then
        -- self:close()
        self.heroData = HeroCache.getHeroInfo(self.heroData.id)
        self:changeType({index = self.selectPage})
    end    
end

-- function UIForceEquip:

function UIForceEquip:addHero(sender)
    if true then
        if sender.heroData and sender.heroData.id then
            local reader = orbment_pb.MSG_ORBMENT_MOUNTDOWM_REQ()
            reader.heroid = sender.heroData.id
            NetWorkManager.sendMsg(msg_pb.MSGID_ORBMENT_MOUNTDOWM_REQ,reader)
        end
        return
    end
    if self.selectIndex and self.selectIndex == sender.index and self.selectPos  == sender.pos then
        return
    end
    if self.selectIndex then
        local child = self.nodes.ListView_equip.cells
        for i, v in ipairs(child) do
            if v.data.id == self.selectIndex then
                g_seekWidgetByName(v,"Button_putoff"):hide()
                g_seekWidgetByName(v,"Button_puton"):hide()
                local childs = g_seekWidgetByName(v,"ListView_hero")
                for i_, v_ in ipairs(childs:getChildren()) do
                    g_seekWidgetByName(v_,"Image_select"):hide()
                end                    
            end
        end
    else
        local child = self.nodes.ListView_equip.cells
        for i, v in ipairs(child) do
            if v.data.id ~= sender.index then
                g_seekWidgetByName(v,"Button_putoff"):hide()
                g_seekWidgetByName(v,"Button_puton"):hide()
                local childs = g_seekWidgetByName(v,"ListView_hero")
                for i_, v_ in ipairs(childs:getChildren()) do
                    g_seekWidgetByName(v_,"Image_select"):hide()
                end
            end
        end   
    end
    self.selectIndex = sender.index
    self.selectPos = sender.pos
    if  sender.orb.configid == self.heroData.orbmentid then
        return
    end
    sender.Image_Select:show()
    if sender.orb.heroids[self.selectPos].value ~= 0 then
        sender.Button_putoff:show()
        sender.Button_puton:hide()
    else
        sender.Button_putoff:hide()
        sender.Button_puton:show()    
    end  
    -- g_openDlgWithName("UIForceSet",DlgManager._tips,{index = sender.index,pos = sender.pos,hero = orbmentCache.info[sender.index].heroids[sender.pos]})
end

function UIForceEquip:lockHero(sender)
    if not sender.isLock then
        return g_showTipsById(4692)
    end
    if not sender.isCanLock then
        local str = string.format(g_getStrById(23),sender.star)
        return g_openTips(str)
    end 
end
return UIForceEquip