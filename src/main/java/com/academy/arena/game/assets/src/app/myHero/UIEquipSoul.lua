local UIEquipSoul = class("UIEquipSoul",UIBase)

function UIEquipSoul:onInit()
    self.csbPath = "res/ccs/UIEquipSoul.csb"
    self:createNode()
    self.data = self._args.heroData
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_92.png",self)
    dump(self.data)
    self.raceImgs = {
		"common_33.png",
        "common_34.png",
        "common_35.png",
        "common_36.png",
        "common_37.png",
        "common_32.png",
        "common_382.png",
    }
    self.quality = {
        77,78,79,80,81
    }
    local sunData = ResonanceCache.isSunHero(self.data.id)
    self.sunData = sunData
    -- self.heroData = g_tab()
    local starMd = LocalData.getHeroBaseInfo(self.data.configid,self.data.star)
    dump(starMd)
    self.localHeroData = g_tab("TAB_Hero",self.data.configid)
    dump(self.localHeroData)
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.skill = g_tab("TAB_Hero",self.data.configid,"u_SkillID")
    self.Panel_draw = g_seekWidgetByName(self._root,"Panel_draw")
    self.Lock = {}
    for i,v in ipairs(g_tabSrc("TAB_ForgeOpen")) do
        if v.HeroRace == self.localHeroData.HeroRace then
            table.insert( self.Lock,v )
        end
    end
    self.equipPanel = {}
    for i=1,4 do
        local Panel_equip = g_seekWidgetByName(self._root,"Panel_equip_"..i,handler(self,self.selectSkill))
        local equip = g_seekWidgetByName(Panel_equip,"Panel_equip")
        local Button_add = g_seekWidgetByName(Panel_equip,"Button_add",handler(self,self.selectEquip)):hide()
        Button_add:setEnabled(false)
        local Image_select = g_seekWidgetByName(Panel_equip,"Image_select"):hide()
        equip.index = i
        Panel_equip.index = i
        equip.equip = self.data.equip_hole[i]
        if self.data.equip_hole[i] ~= 0 then
            local nitem = G_ItemAll:icon({configid = self.data.equip_hole[i],netData = {star = g_tab("TAB_Item",self.data.equip_hole[i],"Star")}})
            local Text_soul_lv = g_seekWidgetByName(nitem,"Text_soul_lv")
            local Image_soul_bg = g_seekWidgetByName(nitem,"Image_soul_bg")
            if self.data.soul_hole[i]~= -1 then
                Image_soul_bg:show()
                Text_soul_lv:setString(string.format( g_getStrById(1319),self.data.soul_hole[i]))
            end
            equip:addChild(nitem)
        else
            -- local skill = Skill:create({skillId = self.skill[i],lv = 1,isHide = true })
            -- equip:addChild(skill) 
            Button_add:show()
            -- Image_select:show()
        end
        
        table.insert( self.equipPanel,Panel_equip )
    end
    self.Panel_skill = g_seekWidgetByName(self._root,"Panel_skill")
    self.Panel_star_high = g_seekWidgetByName(self._root,"Panel_star_high")
    self.Panel_main_star = g_seekWidgetByName(self._root,"Panel_main_star")
    self.Text_name = g_seekWidgetByName(self._root,"Text_name")
    self.Image_race = g_seekWidgetByName(self._root,"Image_race")
    self.Button_preview = g_seekWidgetByName(self._root,"Button_preview",handler(self,self.openSoulTips))
    self.Text_lv = g_seekWidgetByName(self.Panel_skill,"Text_lv")
    self.Image_draw = g_seekWidgetByName(self._root,"Image_draw")
    self.Button_reset = g_seekWidgetByName(self._root,"Button_reset",handler(self,self.reset))
    self.Image_reset = g_seekWidgetByName(self._root,"Image_reset")
    self.Button_level = g_seekWidgetByName(self._root,"Button_level",handler(self,self.levelUp))
    self.Text_caste_skill = g_seekWidgetByName(self._root,"Text_caste_skill")
    self.Text_next_skill = g_seekWidgetByName(self._root,"Text_next_skill")
    self.Text_casting = g_seekWidgetByName(self._root,"Text_casting")
    self.Button_details = g_seekWidgetByName(self._root,"Button_details",handler(self,self.showTips))

    self.Panel_now_skill = g_seekWidgetByName(self._root,"Panel_now_skill")
    self.Panel_max_skill = g_seekWidgetByName(self._root,"Panel_max_skill")
    self.Panel_next_skill = g_seekWidgetByName(self._root,"Panel_next_skill")

    self.Panel_skill_up = g_seekWidgetByName(self._root,"Panel_skill_up")

    self.Image_diamond = g_seekWidgetByName(self._root,"Image_diamond")
    self.Text_diamond = g_seekWidgetByName(self._root,"Text_diamond")
    self.Image_coin = g_seekWidgetByName(self._root,"Image_coin")
    self.Text_coin = g_seekWidgetByName(self._root,"Text_coin")

    self.Panel_locked = g_seekWidgetByName(self._root,"Panel_locked")
    self.Panel_cost = g_seekWidgetByName(self._root,"Panel_cost")
    self.Text_tips = g_seekWidgetByName(self._root,"Text_tips"):hide()
    self.Image_race_type = g_seekWidgetByName(self.Panel_locked,"Image_race_type")
    self.Panel_addbg = g_seekWidgetByName(self.Panel_locked,"Panel_addbg",handler(self,self.selectHero))

    self.Panel_star = g_seekWidgetByName(self.Panel_addbg,"Panel_star")
    self.Panel_high_star = g_seekWidgetByName(self.Panel_addbg,"Panel_star_high")
    self.Button_lock = g_seekWidgetByName(self.Panel_locked,"Button_lock",handler(self,self.onLock))
    self.Panel_heroitem = g_seekWidgetByName(self.Panel_locked,"Panel_heroitem",handler(self,self.selectHero))
    self.Text_name:setString(self.localHeroData.s_Name)
    self.Text_max = g_seekWidgetByName(self._root,"Text_max")
    self.Text_max:setColor(g_getColorOfRGB("4D4D4D"))
    local modleId = starMd.RoleShapesID
    local icon = starMd.PictureID

    if self.data.skinid > 0 then
        modleId = modleId..g_tab('TAB_Skin', self.data.skinid, 's_ModelId')
        icon = icon..g_tab('TAB_Skin', self.data.skinid, 's_ModelId')

    end
    
    local effect = GameEffect.createEffect(self,0,modleId, nil, nil, false, true)
    effect:setScale(0.6)
    effect:setPosition(cc.p(self.Panel_draw:getContentSize().width / 2, 0))
    effect:setAnimation(0,"holdon",true)
    effect:addTo(self.Panel_draw)
    -- g_loadTextureByCode(self.Image_draw,"res/icon/HeroDraw/herodraw_"..icon ..".png")
    -- self.Image_draw:hide()
    self.Image_race:loadTexture(self.raceImgs[self.localHeroData.HeroRace],1)
    g_setStar(self.Panel_main_star,self.Panel_star_high,self.data.star)
    self.Text_lock = g_seekWidgetByName(self._root,"Text_lock"):hide()

    self:drawLv()
    self.nodes.Panel_reson:hide()
    
    dump(sunData)  
    if sunData  then
        self.Panel_cost:hide()
        self.Panel_locked:hide()
        self.nodes.Panel_reson:show()
        self.Text_max:hide()
    end    
end

function UIEquipSoul:selectEquip()
    -- body
end

function UIEquipSoul:showTips( ... )
    g_openDlgWithName("UIRule",nil,{36})
end

function UIEquipSoul:drawLv( ... )
    for i,v in ipairs(self.equipPanel) do
        -- 
        local equip = g_seekWidgetByName(v,"Panel_equip")
        local Button_add = g_seekWidgetByName(v,"Button_add",handler(self,self.selectEquip)):hide()
        local Image_select = g_seekWidgetByName(v,"Image_select"):hide()
        equip:removeAllChildren()
        equip.index = i
        v.index = i
        equip.equip = self.data.equip_hole[i]
        -- UIBase:addTouchEventListenerWithType(v,handler(self,self.selectSkill))

        if self.data.equip_hole[i] ~= 0 then
            local nitem = G_ItemAll:icon({configid = self.data.equip_hole[i],netData = {star = g_tab("TAB_Item",self.data.equip_hole[i],"Star")}})
            local Text_soul_lv = g_seekWidgetByName(nitem,"Text_soul_lv")
            local Image_soul_bg = g_seekWidgetByName(nitem,"Image_soul_bg")
            if self.data.soul_hole[i]~= -1 and self.data.soul_hole[i] ~= 0 then
                Image_soul_bg:show()
                Text_soul_lv:setString(string.format( g_getStrById(1319),self.data.soul_hole[i]))
            end
            equip:addChild(nitem)
        else
            -- local skill = Skill:create({skillId = self.skill[i],lv = 1,isHide = true })
            -- equip:addChild(skill)
            Button_add:show()
        end
       
    end
    local index = self.selectIndex or 1
    self.selectItem = nil
    self:selectSkill(self.equipPanel[index])
    self:equipPanelRedDot()
end

function UIEquipSoul:onLock()
    if not self.lockHero then
        g_showTipsById(1561)
        return 
    end
    if self.lockHero and ((self.data.equip_hole[self.selectIndex] == 0) or g_tab("TAB_Item",self.data.equip_hole[self.selectIndex],"Quality") < 5 ) then
        g_showTipsById(1562)
        return
    end    
    local reader = hero_pb.MSG_HERO_OPEN_SOUL_REQ()
    reader.heroid = self.data.id
    reader.position = self.selectIndex
    local cost = reader.cost:add() -- 数组中的元素是对象，用add来添加
			-- for k,m in ipairs(v) do
    local costdata = cost.costdata:add()
    if self.lockHero._type == 1 then
        costdata.ctype = 1
    else
        costdata.ctype = 0    
    end
    costdata.id = self.lockHero.id
    
    NetWorkManager.sendMsg(msg_pb.MSGID_HERO_OPEN_SOUL_REQ,reader)
end

function UIEquipSoul:levelUp( ... )
    
    if self.data.equip_hole[self.selectIndex]==0 or g_tab("TAB_Item",self.data.equip_hole[self.selectIndex],"Quality") < 5 then
        -- g_openTips(string.format( g_getStrById(),1 ))
        g_showTipsById(1599)
        return 
    end
    local soul = self.data.soul_hole[self.selectIndex]
    local skillLv = self.data.fixed_skill[self.selectIndex].lv
        local costdata = {}
        for i,v in ipairs(g_tabSrc("TAB_ForgeLevel")) do
        if self.selectIndex == v.Position and v.Level  == soul + 1 then
            costdata = v
            break
        end
    end
    if not next(costdata) then
        return
    end
    dump(costdata)
    dump(g_tab("TAB_Item",self.data.equip_hole[self.selectIndex]))
    local needCostdata = {}
    for i,v in ipairs(g_tabSrc("TAB_ForgeLevel")) do
        if self.selectIndex == v.Position and v.Level  == soul then
            needCostdata = v
            break
        end
    end
    local itemData = g_tab("TAB_Item",self.data.equip_hole[self.selectIndex])
    if  costdata and (itemData.Star < costdata.EffStar or itemData.Quality < costdata.EffQuality)   then
        g_openTips(string.format( g_getStrById(1598),costdata.EffStar ))
        return 
    end
    -- dump(costdata)
    for i,v in ipairs(needCostdata.u_Cost) do
        if ItemCache.getItemCount(v[1]) < v[2] then
            g_showItemNotEnough(v[1])
            return 
        end
    end
    local reader = hero_pb.MSG_HERO_UPLEVEL_SOUL_REQ()
    reader.heroid = self.data.id
    reader.position = self.selectIndex
    NetWorkManager.sendMsg(msg_pb.MSGID_HERO_UPLEVEL_SOUL_REQ,reader)
end

function UIEquipSoul:reset()
    print("=============")
    if self.data.soul_hole[self.selectIndex] == -1 then
        g_showTipsById(169)
        return 
    end
    local needCostData = {}
    for i,v in ipairs(g_tabSrc("TAB_ForgeLevel")) do
        if self.selectIndex == v.Position and v.Level == self.data.soul_hole[self.selectIndex] then
            needCostData = v
            break
        end
    end
    g_openDlgWithName("UISureAgain"):setData(string.format( g_getStrById(4229),needCostData.u_Recast[1],needCostData.u_Recast[2] ),function ()
        if ItemCache.getItemCount(needCostData.u_Recast[1]) < needCostData.u_Recast[2] then
            g_showItemNotEnough(needCostData.u_Recast[1])
            return 
        end
        local reader = hero_pb.MSG_HERO_RESET_SOUL_REQ()
        reader.heroid = self.data.id
        reader.position = self.selectIndex
        
        NetWorkManager.sendMsg(msg_pb.MSGID_HERO_RESET_SOUL_REQ,reader)
    end,nil,1,3)
    
end

function UIEquipSoul:selectHero()
    -- dump(self.Lock)
    -- dump(self.selectIndex)
    g_openDlgWithName("UIEquilSoulSelect",DlgManager._border,{data = self.Lock[self.selectIndex].u_Cost[1],lockHero = self.lockHero,id = self.data.id})
end

function UIEquipSoul:choseLockHero(data)
	-- dump(data)
	self.lockHero = data
	self:drawLockHero()
end

function UIEquipSoul:drawLockHero()
    self:remReddot(self.Button_lock)
    self:remReddot(self.Panel_addbg)
    self.Panel_heroitem:removeAllChildren()
    print("-=-=-=-=-=-=-=")
	if self.lockHero then
		self.Panel_addbg:hide()
        local netData = table.clone(self.lockHero)
        netData.count = 1
		local nitem = G_ItemAll:icon({configid = self.lockHero.configid,netData = netData})
		self.Panel_heroitem:addChild(nitem)
        -- self:addReddot(self.__cname, self.Button_lock, -6, -6, nil, 1, nil, nil, 'noinsert')
        if self.data.equip_hole[self.selectIndex] ~= 0 and g_tab("TAB_Item",self.data.equip_hole[self.selectIndex],"Quality") >=5 then
            if not self.sunData then
                self:addReddot(self.__cname, self.Button_lock, -6, -6, nil, 1, nil, nil, 'noinsert')
            end    
        end
        for i,v in ipairs(self.equipPanel)  do
            if i == self.selectIndex and self.data.equip_hole[i] ~= 0 and g_tab("TAB_Item",self.data.equip_hole[i],"Quality") >=5 then
                self:remReddot(v)
                if not self.sunData then
                    self:addReddot(self.__cname, v, -6, -6, HeroCache.checkRaceHeroRedDot, 1,{configid = self.data.configid,index = i})
                    self:showReddot()
                end    
            end
            -- self:remReddot(v)
            -- self:addReddot(self.__cname, v, -6, -6, HeroCache.checkRaceHeroRedDot, 1,{configid = self.data.configid})
            -- self:showReddot()
        end
	else
        self.Panel_addbg:show()
        g_gray(self.nodes.Image_icon)
        -- dump(self:checkRaceHeroRedDot())
        for i,v in ipairs(self.equipPanel) do
            if i == self.selectIndex and  self.data.equip_hole[i] ~= 0 and g_tab("TAB_Item",self.data.equip_hole[i],"Quality") >=5 then
                -- self:remReddot(v)
                -- self:addReddot(self.__cname, v, -6, -6, HeroCache.checkRaceHeroRedDot, 1,{configid = self.data.configid,index = i})
                -- self:showReddot()
                -- v.imagePush:setVisible(true)
                
                self:remReddot(self.Panel_addbg)
                if not self.sunData then
                    self:addReddot(self.__cname, self.Panel_addbg, -6, -6, HeroCache.checkRaceHeroRedDot, 1,{configid = self.data.configid,index = i})
                    self:showReddot()
                end    
            end
        end
	end
end

function UIEquipSoul:equipReddot()
    return true
end


function UIEquipSoul:equipPanelRedDot( ... )
    
    for i,v in ipairs(self.equipPanel) do
        self:remReddot(v)
        if not self.sunData then
            self:addReddot(self.__cname, v, -6, -6, HeroCache.reddotDoSoul, 1, {id= self.data.id, index = i})
            self:showReddot()
        end    
        -- v.isHaveRedDot = false
        -- local equipdata = g_tab("TAB_Item",self.data.equip_hole[i])
        
        -- if self.data.equip_hole[i] ~= 0 and g_tab("TAB_Item",self.data.equip_hole[i],"Quality") >=5 then
        --     if self.data.soul_hole[i] ~= -1 then
        --         for i_,v_ in ipairs(g_tabSrc("TAB_ForgeLevel")) do
        --             if i == v_.Position and v_.Level == self.data.soul_hole[i]  then
                        -- local isTrue = true
                        -- print(v_.Level,self.data.soul_hole[i] )
                        -- if #v_.u_Cost == 0  then
                        --     return 
                        -- end
                        -- for _i,_v in ipairs(v_.u_Cost) do
                        --     -- print(ItemCache.getItemCount(_v[1]),_v[2])
                        --     if ItemCache.getItemCount(_v[1]) < _v[2] then
                        --         print("11111")
                        --         return false
                        --     end
                        -- end
                        -- -- local cost = {}
                        -- -- for i,v in ipairs(g_tabSrc("TAB_ForgeLevel")) do
                        -- --     if self.selectIndex == v.Position and v.Level == self.data.soul_hole[i] + 1 then
                        -- --         cos = v
                        -- --         break
                        -- --     end
                        -- -- end
                        -- dump(v_.u_Cost )
                        -- -- dump(isTrue)
                        -- if v_.u_Cost  and next(v_.u_Cost ) then
                        --     if g_tab("TAB_Item",self.data.equip_hole[i],"Star") < v_ .EffStar then
                        --         print("22222")
                        --         return false
                        --     end
                        -- else
                        --     print("33333")
                        --     return  false
                        -- end
                        -- print(isTrue)
                        -- if isTrue then
                            -- self:addReddot(self.__cname, v, -6, -6, HeroCache.reddotDoSoul, 1, {id= self.data.id, index = i})
                            -- self:showReddot()
                        -- end
        --             end
        --         end
        --     else
        --         for i_,v_ in ipairs(HeroCache.heroInfo) do
        --             if g_tab("TAB_Hero",v_.configid,"HeroRace") == g_tab("TAB_Hero",self.data.configid,"HeroRace") then
        --                 self:addReddot(self.__cname, v, -6, -6, HeroCache.reddotDoSoul, 1, {id= self.data.id, index = i})
        --                 self:showReddot()
        --             end
        --         end    
        --     end
        -- end
        -- end
       
        
        
    end 
end

function UIEquipSoul:selectSkill(sender)

    self:remReddot(self.Button_level)
    self.Button_level:setBright(true)
    if self.selectItem then
        g_seekWidgetByName(self.selectItem,"Image_select"):hide()    
    end
    g_seekWidgetByName(sender,"Image_select"):show()
   
    if self.selectItem == sender and self.data.equip_hole[self.selectIndex] == 0 then
        -- g_openDlgWithName("UIMyHeroEquip",)
        if not self.sunData then
            g_openDlgWithName("UIMyHeroEquip",nil,{equipIndex = self.selectIndex,heroData = self.data})
        end
    end
    if self.selectItem == sender and self.data.equip_hole[self.selectIndex] ~= 0 then
        g_openDlgWithName("UITipsEquip",nil,{configid =self.data.equip_hole[self.selectIndex],score = 0 ,hero = {equipIndex = self.selectIndex,heroData = self.data} })
    end
    self.selectItem = sender
    self.selectIndex = sender.index
    self.lockHero = nil
    
    -- dump(self.selectIndex)
    -- dump(self.skill)
    g_disGray(self.Image_reset)
    local soul = self.data.soul_hole[self.selectIndex]
    local skillLv = self.data.fixed_skill[self.selectIndex].lv
    local skill = self.skill[self.selectIndex]
    local nSkill
    if  soul~=-1 then
         nSkill = Skill:create({skillId = skill,lv = skillLv , leftLv = true})
    else
         nSkill = Skill:create({skillId = skill,lv = skillLv , leftLv = true})    
    end
    local all = self:getSkill(skill)
    print(soul,skill,skillLv,#all)
    local equilData = nil
    local nextData = {}
    if self.data.equip_hole[self.selectIndex] ~= 0 then
        equilData = g_tab("TAB_Item",self.data.equip_hole[self.selectIndex])
        for i,v in ipairs(g_tabSrc("TAB_ForgeLevel")) do
            if self.selectIndex == v.Position and v.Level == self.data.soul_hole[self.selectIndex]+1 then
                nextData = v
                break
            end
        end
    end
    dump(skillLv )
    dump(#all)
    dump(self.data.soul_hole[self.selectIndex])
    if   skillLv>= #all or self.data.soul_hole[self.selectIndex] == #all - 3 then
        self.Panel_locked:hide()
        self.Panel_cost:hide()
        self.Panel_skill_up:hide()
        self.Panel_max_skill:show()
        self.Text_max:show()
        self.Panel_max_skill:addChild(nSkill)
        self.Text_lv:show()
        self.Text_casting:show()
        self.Text_caste_skill:hide()
        self.Text_next_skill:hide()
        
        if  self.text1 then
            self.text1:removeFromParent()
            self.text1 = nil
        end    
        if  self.text2 then
            self.text2:removeFromParent()
            self.text2 = nil
        end 
        if  self.text3 then
            self.text3:removeFromParent()
            self.text3 = nil
        end 
        self.costdata = {}
        for i,v in ipairs(g_tabSrc("TAB_ForgeLevel")) do
            if self.selectIndex == v.Position and v.Level == soul then
                self.costdata = v
                break
            end
        end
        dump(self.costdata)
        if self.data.soul_hole[self.selectIndex] == #all - 3 then
            self.text3 = g_createRichLabelByCopy(self.Text_casting,string.format(g_getStrById(1321),all[skillLv].s_Name,#all ))
        else
            self.text3 = g_createRichLabelByCopy(self.Text_casting,string.format(g_getStrById(1321),all[skillLv].s_Name,skillLv))
        end   
        self.Text_lv:setString(string.format( g_getStrById(1319),soul))
        if not equilData or not next(self.costdata) or (equilData.Quality<self.costdata.EffQuality and equilData.Star < self.costdata.EffStar) then
            self.Text_lock:show()

            self.Text_tips:show()
            if not equilData or equilData.Quality < 5 then
                self.Text_tips:setString(g_getStrById(1599)) 
            end
            local soul = self.data.soul_hole[self.selectIndex]
            local skillLv = self.data.fixed_skill[self.selectIndex].lv
                local costdata = {}
                for i,v in ipairs(g_tabSrc("TAB_ForgeLevel")) do
                if self.selectIndex == v.Position and v.Level == soul+1 then
                    costdata = v
                    break
                end
            end
            if  costdata and equilData and equilData.Quality >= 5 and equilData.Star < costdata.EffStar then
                self.Text_tips:setString(string.format( g_getStrById(1598),costdata.EffStar ))
            end
            if equilData then
                g_disGray(self.Button_reset)
                g_disGray(self.Image_reset)
            else
                -- g_gray(self.Button_reset)
                -- g_gray(self.Image_reset)
            end
            -- g_gray(self.Button_reset)
            -- g_gray(self.Image_reset)
            -- self.Text_lock:setString(string.format(g_getStrById(1320),g_getStrById(self.quality[self.costdata.EffQuality]),self.costdata.EffStar))
            self.Text_lock:setString(string.format(g_getStrById(1320),g_getStrById(self.quality[self.costdata.EffQuality]),math.max( 1,self.costdata.EffStar )))

            
        else
            self.Text_lock:hide()
            self.Text_tips:hide()
            -- g_disGray(self.Button_reset)
            g_disGray(self.Image_reset)
        end
    else
        if  soul == -1  then
            self.Panel_locked:show()
            self.Panel_cost:hide()
            self.Panel_skill_up:hide()
            self.Panel_max_skill:show()
            self.Text_max:hide()
            self.Panel_max_skill:addChild(nSkill)
            self.Text_lock:hide()
            g_seekWidgetByName(nSkill,"Image_selected"):show()
            g_gray(self.Panel_max_skill)
            -- self.Text_lv:hide()
            local data = self.Lock[sender.index]
           
            self.Image_race_type:loadTexture(self.raceImgs[self.localHeroData.HeroRace],1)
            g_setStar(self.Panel_star,self.Panel_high_star,data.u_Cost[1][2])
            self.Text_caste_skill:hide()
            self.Text_next_skill:hide()
            if  self.text1 then
                self.text1:removeFromParent()
                self.text1 = nil
            end    
            if  self.text2 then
                self.text2:removeFromParent()
                self.text2 = nil
            end 
            if  self.text3 then
                self.text3:removeFromParent()
                self.text3 = nil
            end 
            self.Text_casting:removeAllChildren()
            self.Text_lv:setString( g_getStrById(169))
            self.text3,self.width3 = g_createRichLabelByCopy(self.Text_casting,g_getStrById(1560))
            self.Text_casting:setString("")
            self.Text_casting:show()
            self:drawLockHero()
            -- g_gray(self.Button_reset)
            local costdata = {}
            dump(self.data.soul_hole[self.selectIndex])
            for i,v in ipairs(g_tabSrc("TAB_ForgeLevel")) do
                if self.selectIndex == v.Position and v.Level == 0 then
                    costdata = v
                    break
                end
            end
            if not equilData or equilData.Quality < costdata.EffQuality then
                self.Button_lock:setBright(false)
            else
                self.Button_lock:setBright(true)
            end
        else 
            self.Panel_locked:hide()
            self.Panel_cost:show()
            self.Panel_skill_up:show()
            self.Panel_max_skill:hide()  
            self.Panel_now_skill:addChild(nSkill)
            self.Text_caste_skill:show()
            self.Text_next_skill:show()
            
            local nextSkill = Skill:create({skillId = skill,lv = skillLv + 1 , leftLv = true})
            self.Panel_next_skill:addChild(nextSkill)
            self.Text_max:hide()
            -- local soulLv = skillLv - 3
            dump(soul)
            if  self.text1 then
                self.text1:removeFromParent()
                self.text1 = nil
            end    
            if  self.text2 then
                self.text2:removeFromParent()
                self.text2 = nil
            end 
            if  self.text3 then
                self.text3:removeFromParent()
                self.text3 = nil
            end
            if soul == 0 then 
                self.Text_casting:show()
                self.Text_caste_skill:hide()
                self.Text_next_skill:hide()
                -- self.Panel_skill_up:hide()
                -- self.Panel_max_skill:show()
                self.Text_lv:setString(g_getStrById(1593))
                self.text3 = g_createRichLabelByCopy(self.Text_casting,string.format(g_getStrById(1594),all[skillLv].s_Name,skillLv + 1))
                -- self.Panel_max_skill:addChild(Skill:create({skillId = skill,lv = skillLv + soul }))                
            else
                self.Text_casting:hide()
                self.Text_next_skill:show()
                self.Text_caste_skill:show()
                self.Panel_skill_up:show()
                self.Panel_max_skill:hide()
                self.Text_lv:setString(string.format( g_getStrById(1319),soul ))

                self.Text_caste_skill:setString("")
                self.Text_next_skill:setString("")
                
                self.Text_caste_skill:removeAllChildren()
                self.Text_next_skill:removeAllChildren()
                self.text1 ,self.width1= g_createRichLabelByCopy(self.Text_caste_skill,string.format(g_getStrById(1321),all[skillLv].s_Name, skillLv))
                self.text2 ,self.width2= g_createRichLabelByCopy(self.Text_next_skill,string.format(g_getStrById(1322),all[skillLv].s_Name,math.min( skillLv+1,#all)))
            end    
            
            self.Text_lv:show()
            self.costdata = {}
            dump(self.data.soul_hole[self.selectIndex])
            for i,v in ipairs(g_tabSrc("TAB_ForgeLevel")) do
                if self.selectIndex == v.Position and v.Level == self.data.soul_hole[self.selectIndex]+1 then
                    self.costdata = v
                    break
                end
            end
            
            -- self.Text_caste_skill:setString(all[skillLv].s_Describe)
            -- self.Text_next_skill:setString(all[skillLv+1].s_Describe)
            
            g_disGray(self.Button_level)
            dump(self.costdata)
            if next(self.costdata) and (not equilData or equilData.Quality<=self.costdata.EffQuality)   then
                self.Text_lock:hide()
                self.Text_tips:hide()
                local costdata = {}
                for i,v in ipairs(g_tabSrc("TAB_ForgeLevel")) do
                    if self.selectIndex == v.Position and v.Level == soul then
                        costdata = v
                        break
                    end
                end    
                local nextCostdata = {}
                for i,v in ipairs(g_tabSrc("TAB_ForgeLevel")) do
                    if self.selectIndex == v.Position and v.Level == soul+1 then
                        nextCostdata = v
                        break
                    end
                end  
                g_disGray(self.Button_level)
                if equilData then
                    if equilData.Quality > self.costdata.EffQuality then
                        self.Text_lock:hide()
                        g_disGray(self.Button_level)
                        self.Text_tips:hide()
                    elseif equilData.Quality < self.costdata.EffQuality or (equilData.Quality == self.costdata.EffQuality and  equilData.Star < costdata.EffStar) then
                        self.Text_lock:show()
                        self.Text_tips:show()
                   
                    end
                    if equilData.Quality > nextCostdata.EffQuality then
                        g_disGray(self.Button_level)
                        self.Text_tips:hide()
                    elseif equilData.Quality < nextCostdata.EffQuality or (equilData.Quality == nextCostdata.EffQuality and  equilData.Star < nextCostdata.EffStar) then
                       
                        self.Text_tips:show()
                   
                    end
                else
                    self.Text_lock:show()
                    -- g_gray(self.Button_level)
                    self.Button_level:setBright(false)
                    self.Text_tips:show()
                end
                if soul == 0 then
                    self.Text_lock:hide()
                    g_disGray(self.Button_level)
                    -- self.Text_tips:hide()
                end
                if not equilData or equilData.Quality < 5 then
                    self.Text_tips:setString(g_getStrById(1599)) 
                end
                local soul = self.data.soul_hole[self.selectIndex]
                self.Text_lock:setString(string.format(g_getStrById(1320),g_getStrById(self.quality[self.costdata.EffQuality]),math.max( 1,costdata.EffStar )))
                local skillLv = self.data.fixed_skill[self.selectIndex].lv
                    local costdata = {}
                    for i,v in ipairs(g_tabSrc("TAB_ForgeLevel")) do
                    if self.selectIndex == v.Position and v.Level == soul+1 then
                        costdata = v
                        break
                    end
                end
                if  costdata and equilData and equilData.Quality >= 5 and equilData.Star < costdata.EffStar then
                    self.Text_tips:setString(string.format( g_getStrById(1598),costdata.EffStar ))
                end
                -- g_gray(self.Button_reset)
                -- g_gray(self.Image_reset)
                -- self.Button_reset:hide()
            else
                self.Text_lock:hide()
                self.Text_tips:hide()
                g_disGray(self.Button_reset)
                g_disGray(self.Image_reset)
                -- self:addReddot(self.__cname, self.Button_level, -6, -6, HeroCache.reddotDoSoul, 1, {id= self.data.id, index = self.selectIndex})
                self:showReddot()
            end
            local needCostData = {}
            for i,v in ipairs(g_tabSrc("TAB_ForgeLevel")) do
                if self.selectIndex == v.Position and v.Level == self.data.soul_hole[self.selectIndex] then
                    needCostData = v
                    break
                end
            end
            dump(needCostData)
            if next(needCostData) then
                for i,v in ipairs(needCostData.u_Cost) do
                    if i == 1 then
                        g_loadTextureByCode(self.Image_diamond,"res/icon/Item/item_"..g_tab("TAB_Item",v[1],"Icon") .. ".png",self)
                        g_showItemTips(self.Image_diamond,{configid =v[1] })
                        self.Text_diamond:setString(g_getBigNumString(ItemCache.getItemCount(v[1])).."/"..v[2])
                        if ItemCache.getItemCount(v[1])<v[2] then
                            self.Text_diamond:setColor(cc.c3b(255,96,96))
                        else
                            self.Text_diamond:setColor(cc.c3b(49,218,104))
                        end   
                    else
                        
                        g_loadTextureByCode(self.Image_coin,"res/icon/Item/item_"..g_tab("TAB_Item",v[1],"Icon") .. ".png",self)
                        g_showItemTips(self.Image_coin,{configid =v[1] })
                        self.Text_coin:setString( g_getBigNumString(ItemCache.getItemCount(v[1])).."/"..v[2])  
                         
                        if ItemCache.getItemCount(v[1])<v[2] then
                            self.Text_coin:setColor(cc.c3b(255,96,96))
                        else
                            self.Text_coin:setColor(cc.c3b(49,218,104))
                        end    
                    end
                    
                end
            end
            
            
        end    
    end
    

    if self.data.soul_hole[self.selectIndex] >= 0 then
        self.Button_reset:show()
    else
        self.Button_reset:hide()    
    end

    if self.sunData then
        self.Button_reset:hide() 
        self.Panel_cost:hide()
        self.Text_max:hide()
        self.nodes.Panel_reson:show()
        self.Panel_locked:hide()
    end    
    -- if self.data.equip_hole[self.selectIndex] == 0 then
    --     self.Button_reset:hide()
    -- else
    --     self.Button_reset:show()  
    -- end

end

function UIEquipSoul:getSkill(skillId)
    local data = {}
    for i,v in ipairs(g_tabSrc("TAB_Skill")) do
        if v.GroupID == skillId then
            table.insert( data,v )
        end
    end

    return data
end

function UIEquipSoul:openSoulTips( ... )
    -- body
    g_openDlgWithName("UIEquipSoulTip",DlgManager._border,{data = self:getSkill(self.skill[self.selectIndex]),lv = self.data.soul_hole[self.selectIndex] })
end

function UIEquipSoul:onMessage( msgId,reader )
    if msgId == msg_pb.MSGID_HERO_OPEN_SOUL_RESP then
        printLog(reader)
        if reader.returncode == 0 then
            self.data = HeroCache.getHeroInfo(self.data.id)
            -- self:selectSkill(self.equipPanel[self.selectIndex])
            self:drawLv()
            self:equipPanelRedDot()
            self.skillInfo = self:getSkill(self.skill[self.selectIndex])[self.data.soul_hole[self.selectIndex]+1]
            -- self.skillInfo.
            g_award(reader)
            g_openDlgWithName("UISkillActivate",nil,{skillInfo = self.skillInfo,_type = 1,data = self.Lock[self.selectIndex]})
        end
    elseif msgId == msg_pb.MSGID_HERO_UPLEVEL_SOUL_RESP then
        if reader.returncode == 0 then
            self.data = HeroCache.getHeroInfo(self.data.id)
            -- self:selectSkill(self.equipPanel[self.selectIndex])
            local lv = self.data.fixed_skill[self.selectIndex].lv
            g_openDlgWithName("UIEquipSoulUp",DlgManager._border,{data = self.data,index = self.selectIndex,_type = 1})
            self:drawLv()
            self:equipPanelRedDot()
        end
    elseif msgId == msg_pb.MSGID_HERO_RESET_SOUL_RESP then    
        if reader.returncode == 0 then
            self.data = HeroCache.getHeroInfo(self.data.id)
            -- self:selectSkill(self.equipPanel[self.selectIndex])
            self:drawLv()
            self:equipPanelRedDot()
            g_award(reader)
        end 
    elseif msgId == msg_pb.MSGID_HERO_ATTACH_EQUIPMENT_RESP then
        if reader.returncode == 0 then
            self.data = HeroCache.getHeroInfo(self.data.id)
            self:drawLv()
            self:equipPanelRedDot()
		end
	elseif msgId == msg_pb.MSGID_HERO_ATTACH_RUNE_RESP then
		if reader.returncode == 0 then
            self:drawLv()
            self:equipPanelRedDot()
		end
	elseif msgId == msg_pb.MSGID_HERO_DETTACH_RUNE_RESP then	
		if reader.returncode == 0 then
            self:drawLv()
            self:equipPanelRedDot()
        end  
    elseif msgId == msg_pb.MSGID_HERO_DETTACH_EQUIPMENT_RESP then       
        -- if reader.returncode == 0 then
            self:drawLv()
            self:equipPanelRedDot()
        -- end    
    end
end

return UIEquipSoul