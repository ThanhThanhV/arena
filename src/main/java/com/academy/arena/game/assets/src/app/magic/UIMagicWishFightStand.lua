local UIMagicWishFightStand = class("UIMagicWishFightStand", UIBase)

function UIMagicWishFightStand:initUI()
    self.csbPath = "res/ccs/UIMagicWishFightStand.csb"
    self:createNode()
end

function UIMagicWishFightStand:onInit()
    self:initUI()
    g_seekWidgetByName(self._root, "Panel_touch", handler(self, self.close))
    self.Button_fight = g_seekWidgetByName(self._root,"Button_fight",handler(self,self.openFight))
    self.data = self._args.data
    if GameUserDefault.getString('magicFight'..g_player.id) ~= "" and GameUserDefault.getString('magicFight'..g_player.id) == "1" then
        self.isJump = true
    end
    self.nodes.Image_di.initwidth = self.nodes.Image_di:getContentSize().width
    self.nodes.Image_guan.initwidth = self.nodes.Image_guan:getContentSize().width
    self.CheckBox_skip = g_seekWidgetByName(self._root,"CheckBox_skip",handler(self,self.jump))
    self.CheckBox_skip:setSelected(self.isJump)
    self:drawUI()
end

function UIMagicWishFightStand:jump()
    self.isJump = not self.isJump
    self:delayFunc(function ()
        self.nodes.CheckBox_skip:setSelected(self.isJump) 
    end)
    if self.isJump then
        GameUserDefault.setString('magicFight'..g_player.id,"1")
    else
        GameUserDefault.setString('magicFight'..g_player.id,"0")    
    end
end

function UIMagicWishFightStand:drawUI()
    self.nodes.Text_level_num:setString(self.data.Level)
    self.nodes.Image_guan:setPositionX(self.nodes.Text_level_num:getPositionX() + self.nodes.Text_level_num:getContentSize().width - 10)
    self.nodes.Image_di:setContentSize(self.nodes.Image_di.initwidth - 50 + self.nodes.Text_level_num:getContentSize().width,self.nodes.Image_di:getContentSize().height)
    self.nodes.Text_myteam:setString(string.format(g_getStrById(4680),g_getStrById(3133)))
    local award = g_getRewardByDropId(self.data.NromalDrop)
    self.Button_left = g_seekWidgetByName(self._root,"Button_left",handler(self,self.change))
    self.Button_right = g_seekWidgetByName(self._root,"Button_right",handler(self,self.change))
    local cotent = self.nodes.ListView_sweep_reward
    if #award <= 5 then
        local layout = ccui.Layout:create()
        local margin = (cotent:getContentSize().width - 5*self.nodes.Panel_item:getContentSize().width) / (5 - 1)
        layout:setContentSize(cotent:getContentSize().width,cotent:getContentSize().height)
        local startPos = cotent:getContentSize().width / 2 - (#award / 2) * self.nodes.Panel_item:getContentSize().width - margin
        for i,v in ipairs(award) do
            local item = self.nodes.Panel_item:clone()
            item:setAnchorPoint(0,0)
            self:drawItem(item,v)
            item:setPosition(startPos + item:getContentSize().width * (i - 1) + margin * ( i - 1) ,0)
            layout:addChild(item)
        end
        cotent:pushBackCustomItem(layout)
    else
        for i, v in ipairs(award) do
            local item = self.nodes.Panel_item:clone()
            self:drawItem(item,v)
            cotent:addChild(item)
        end
    end
    local awardFrist = g_getRewardByDropId(self.data.FirstProgressDrop)
    local cotentFrist = self.nodes.ListView_first_reward
    for i, v in ipairs(awardFrist) do
        local item = self.nodes.Panel_item:clone()
        self:drawItem(item,v)
        cotentFrist:addChild(item)
    end
    self.nodes.Text_level:setString(self.data.s_Name)
    self.allMos = {self.data.u_Monster}
    local num = 1
    if #self.data.u_Monster2 ~= 0 then
        num = num + 1
        table.insert(self.allMos,self.data.u_Monster2)
    end 
    if #self.data.u_Monster3 ~= 0 then
        num = num + 1
        table.insert(self.allMos,self.data.u_Monster3)
    end 
    if num <= 1 then
        self.Button_left:hide()
        self.Button_right:hide()
    else
            
    end
    self.teams = {
        g_getStrById(3133),g_getStrById(3134),g_getStrById(3135),g_getStrById(3136)
    }

    self.num = 1
    self.maxnum = num
    self.nodes.Text_team:setString(string.format(g_getStrById(4681),num))
    -- self.nodes.Text_fight:setString(string.format(g_getStrById(4680),g_getStrById(3133)))
    self.mos = self.data.u_Monster
    self:drawMos()
    
    -- for k, v in pairs(self.data) do
    --     if string.find(k,"Monster") and #v >0 and type(v) == "table" then
    --         print("-------------->",k)
    --         table.insert(self.allMos,v)
    --     end
    -- end
    -- dump(self.allMos)
end

function UIMagicWishFightStand:change(sender)
    if sender == self.nodes.Button_left then
        self.num = self.num -1
        if self.num == 0 then
            self.num = #self.allMos
        end
    else
        self.num = self.num +1
        if self.num >  #self.allMos then
            self.num = 1
        end 
    end
    self.mos = self.allMos[self.num]
    self.nodes.Text_myteam:setString(string.format(g_getStrById(4680),self.teams[self.num]))
    self:drawMos()
end

function UIMagicWishFightStand:drawMos()
    local heroContent = self.nodes.ListView_heros
    heroContent:removeAllChildren()
    for i, v in ipairs(self.mos ) do
        local item = self.nodes.Panel_hero:clone()
        local Panel_hero_hold = g_seekWidgetByName(item,"Panel_hero_hold")
        local Image_type = g_seekWidgetByName(item,"Image_type")
        local Text_hero_lv = g_seekWidgetByName(item,"Text_hero_lv")
        local mostData = table.clone(g_tab('TAB_MonsterEX', v[1]))
        Text_hero_lv:setString(mostData.Level)
        ExtendGameObject(Image_type)
        Image_type:loadTexture(GameConst.RaceImage[mostData.HeroRace],1)
        local hero = GameEffect.createEffect(self,0,mostData.RoleShapesID,nil,nil,false)
        hero:addTo(Panel_hero_hold)
        hero:setScale(0.3)
        hero:setPosition(Panel_hero_hold:getContentSize().width/2,0)
        hero:setAnimation(0,"holdon",true)
        heroContent:addChild(item)
    end
end

function UIMagicWishFightStand:drawItem(item,data)
    local nitem = G_ItemAll:icon({configid = data.configid,netData = data.netData})
    g_showItemTips(item,{configid = data.configid,netData = data.netData})
    item:addChild(nitem)
end

function UIMagicWishFightStand:openFight()
    AinGrandeCache.currFightData = self.data
    if self.isJump then
        local args = {
            _type = GameConst.FIGHT_TYPE_5006,
            line_type = 39,
            floorData = self.data,
            rightname = self.data.s_Name,
            monster = self.data.u_Monster
        }
        g_openDlgWithNameMore("UILine",DlgManager._ui,args):changeFunc()
    else
        g_openDlgWithNameMore("UILine",DlgManager._ui,{
            _type = GameConst.FIGHT_TYPE_5006,
            line_type = 39,
            floorData = self.data,
            rightname = self.data.s_Name,
            monster = self.data.u_Monster
        })  
    end    
    self:close() 
end

return UIMagicWishFightStand
