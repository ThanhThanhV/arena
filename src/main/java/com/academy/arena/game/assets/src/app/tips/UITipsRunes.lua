local UITipsRunes = class("UITipsRunes",UIBase)

function UITipsRunes:onInit()
    self.csbPath = "res/ccs/UITipsRunes.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))

    self.data = self._args
    -- dump(self.data)
    
    self.runeAtt = ItemCache.getItemInfo(self.data.data.id)
    -- self.runeAtt = self.data.data
    if self.data.item then
        for k,p in ipairs(self._args.item) do
            if p.id == self.data.data.id then
                self.runeAtt = p
                break
            end
        end
    end
    -- dump(self.runeAtt)
    if not self.runeAtt then
        self.runeAtt = self.data.data
    end
    self.itemData = g_tab("TAB_Item",self.data.configid)
    if self._args.refineData then
        self.itemData = g_tab("TAB_Item",g_tab("TAB_GlobleValue",10257,"Value"))
    end
    if self.data.hero and self.data.hero.heroData then
        self.sunData = ResonanceCache.isSunHero( self.data.hero.heroData.id)
    end
    self.Image_Sure_Gg = g_seekWidgetByName(self._root,"Image_Sure_Gg")
    self.Panel_item = g_seekWidgetByName(self._root,"Panel_item")
    self.Text_runes_name = g_seekWidgetByName(self._root,"Text_runes_name")
    self.Text_runes_type = g_seekWidgetByName(self._root,"Text_runes_type")
    self.Text_type_show = g_seekWidgetByName(self._root,"Text_type_show")
    self.Text_runes_score = g_seekWidgetByName(self._root,"Text_runes_score")
    self.Text_score = g_seekWidgetByName(self._root,"Text_score")
    self.Panel_basic = g_seekWidgetByName(self._root,"Panel_basic")
    self.Panel_runes_skill = g_seekWidgetByName(self._root,"Panel_runes_skill")
    self.Panel_basic_att = g_seekWidgetByName(self._root,"Panel_basic_att")
    self.Panel_skill_att = g_seekWidgetByName(self._root,"Panel_skill_att")
    self.Panel_puton_btn = g_seekWidgetByName(self._root,"Panel_puton_btn")
    self.Panel_unloads_btn = g_seekWidgetByName(self._root,"Panel_unloads_btn")
    self.Image_show_pes = g_seekWidgetByName(self._root,"Image_show_pes")
    self.ListView_show = g_seekWidgetByName(self._root,"ListView_show")
    self.Panel_tips_show = g_seekWidgetByName(self._root,"Panel_tips_show")
    self.initHeight = self.Panel_tips_show:getContentSize().height
    self.Button_compose = g_seekWidgetByName(self.Panel_puton_btn,"Button_compose",handler(self,self.compose))
    self.Button_recast = g_seekWidgetByName(self.Panel_puton_btn,"Button_recast",handler(self,self.recast))
    self.Button_resolve = g_seekWidgetByName(self.Panel_puton_btn,"Button_resolve",handler(self,self.resolve))
    self.Button_puton = g_seekWidgetByName(self.Panel_puton_btn,"Button_puton",handler(self,self.puton))
    

    self.Button_compose_2 = g_seekWidgetByName(self.Panel_unloads_btn,"Button_compose",handler(self,self.compose))

    self.Button_hardening_2 = g_seekWidgetByName(self.Panel_puton_btn,"Button_hardening",handler(self,self.wash))
    self.Button_hardening = g_seekWidgetByName(self.Panel_unloads_btn,"Button_hardening",handler(self,self.wash))
    self.Button_recast = g_seekWidgetByName(self.Panel_unloads_btn,"Button_recast",handler(self,self.recast))
    self.Button_unloads = g_seekWidgetByName(self.Panel_unloads_btn,"Button_unloads",handler(self,self.unloads))
    self.Button_change = g_seekWidgetByName(self.Panel_unloads_btn,"Button_change",handler(self,self.change))


    self.Panel_unloads_btn_1 = g_seekWidgetByName(self._root,"Panel_unloads_btn_1")
    self.Button_unloads_3 = g_seekWidgetByName(self.Panel_unloads_btn_1,"Button_unloads",handler(self,self.unloads))
    self.Button_recast_3 = g_seekWidgetByName(self.Panel_unloads_btn_1,"Button_recast",handler(self,self.recast))
    self.Button_change_3 = g_seekWidgetByName(self.Panel_unloads_btn_1,"Button_change",handler(self,self.change))
    self.Button_hardening_3 = g_seekWidgetByName(self.Panel_unloads_btn_1,"Button_hardening",handler(self,self.wash))

    self.Panel_unloads_btn_2 = g_seekWidgetByName(self._root,"Panel_unloads_btn_2")
    self.Button_resolve_4 = g_seekWidgetByName(self.Panel_unloads_btn_2,"Button_resolve",handler(self,self.resolve))
    self.Button_recast_4 = g_seekWidgetByName(self.Panel_unloads_btn_2,"Button_recast",handler(self,self.recast))
    self.Button_puton_4 = g_seekWidgetByName(self.Panel_unloads_btn_2,"Button_puton",handler(self,self.puton))
    self.Button_hardening_4 = g_seekWidgetByName(self.Panel_unloads_btn_2,"Button_hardening",handler(self,self.wash))
    
    self.height = self.Panel_tips_show:getContentSize().height
    g_seekWidgetByName(self.Button_compose,"Text_compose")
    g_seekWidgetByName(self.Button_recast,"Text_recast")
    g_seekWidgetByName(self.Button_resolve,"Text_resolve")
    g_seekWidgetByName(self.Button_puton,"Text_puton")
    g_seekWidgetByName(self.Button_compose_2,"Text_compose")
    g_seekWidgetByName(self.Button_change,"Text_change")
    g_seekWidgetByName(self.Button_unloads,"Text_unloads")
    g_seekWidgetByName(self.Button_recast,"Text_recast")
    g_seekWidgetByName(self.Button_hardening,"Text_hardening")
    self.initHeight = self.Panel_tips_show:getContentSize().height
    self.initY = self.Panel_tips_show:getPositionY()

    self:DrawUI()
end

function UITipsRunes:DrawUI()
    dump(self.runeAtt)
    if self.runeAtt.refinelv == 0 or self.itemData.Quality ~= 5 or not self.runeAtt.refinelv then
        self.Text_runes_name:setString(self.itemData.s_Name)
    else
        self.Text_runes_name:setString(self.itemData.s_Name.."+"..self.runeAtt.refinelv)    
    end
    self.Text_runes_name:setColor(g_convertColor(g_tab("TAB_Color",self.itemData.Quality+1,"s_Color")))
    local data = {}
    data.configid = self.data.configid
    local nitem = G_ItemAll:icon({configid = self.data.configid,netData = data})
    if self._args.refineData then
        nitem = G_ItemAll:icon({configid = g_tab("TAB_GlobleValue",10257,"Value"),netData = data})
    end
    g_seekWidgetByName(nitem,"Text_num"):hide()
    self.Panel_item:addChild(nitem)
    g_loadTextureByCode(self.Image_show_pes,"res/icon/TipsQuality/tipsquality_"..(self.itemData.Quality + 1)..".png",self)

    self.Text_type_show:setString(self.itemData.s_TypeDesc)
    if self._args.score then
        self.Text_score:setString(self._args.score)
    else
        self.Text_score:setString(self.runeAtt.score)    
    end
    
    self.att = {}
    
    local Panel_basic = self.Panel_basic:clone()
    local Text_basic_des = g_seekWidgetByName(Panel_basic,"Text_basic_des")
    local ListView_basic = g_seekWidgetByName(Panel_basic,"ListView_basic")
    Text_basic_des:setString(g_getStrById(202))

    local Panel_basic_attHieght = self.nodes.Panel_basic_att:getContentSize().height
    local proplen = math.ceil(#self.runeAtt.prop / 2)
    local prop = self.runeAtt.prop
    if self._args.refineData  then
        for i,v in ipairs(prop) do
            if g_tab("TAB_Attribute",v.id,"Percent") == 1 then
                dump(v.id)
                for k,p in ipairs(g_tab("TAB_RuneRefine",1,"u_Attribute")) do
                    if v.id == p[1] then
                        v.value = p[2]
                        v.isNew = true
                    end
                end
            end
            if i == 3 then
                v.isNew = true
            end
        end
    end
    if self._args.refineData then
        g_createListViewItem(self, ListView_basic, 2, prop, self.nodes.Panel_basic_att, handler(self, self.drawAttItem), #prop+1)
        proplen = math.ceil((#self.runeAtt.prop + 1) / 2)
    else
        g_createListViewItem(self, ListView_basic, 2, prop, self.nodes.Panel_basic_att, handler(self, self.drawAttItem), #prop)

    end
    
    -- dump(proplen)
    -- dump(Panel_basic:getContentSize().height)

    Panel_basic:setAnchorPoint(0, 1)
    ListView_basic:setContentSize(ListView_basic:getContentSize().width, Panel_basic_attHieght * proplen)
    Panel_basic:setContentSize(Panel_basic:getContentSize().width, Panel_basic:getContentSize().height + Panel_basic_attHieght * (proplen - 1))
    self.ListView_show:addChild(Panel_basic)
    if self._args.refineData and #self.runeAtt.prop ~= 3 then
        local text = self.nodes.Panel_basic_att_add:clone()
        g_seekWidgetByName(text,"Text_basic_add"):setString(g_getStrById(2920))
        Panel_basic:addChild(text)
        -- ListView_basic:pushBackCustomItem(text)
        -- ListView_basic:setContentSize(ListView_basic:getContentSize().width, Panel_basic_attHieght * proplen + text:getContentSize().height)
        text:setPosition(6,0)
    end
    -- dump(Panel_basic:getContentSize().height)
    dump(self.runeAtt.skill)
    for i,v in ipairs(self.runeAtt.skill) do
        local Panel_runes_skill = self.Panel_runes_skill:clone()
        local btn =  g_seekWidgetByName(Panel_runes_skill,"Button_runes_show",handler(self,self.openSkillShow)):hide()
        if i == 1 then
            btn:show()
        end
        local Panel_skill_att = self.Panel_skill_att:clone()
        local ListView_runes_skill = g_seekWidgetByName(Panel_runes_skill,"ListView_runes_skill")
        ListView_runes_skill:pushBackCustomItem(Panel_skill_att)
        local Image_skill = g_seekWidgetByName(Panel_skill_att,"Image_skill")
        local Text_runeskill_name = g_seekWidgetByName(Panel_skill_att,"Text_runeskill_name")
        local Text_runeskill_des = g_seekWidgetByName(Panel_skill_att,"Text_runeskill_des")
        local Text_reson_1 = g_seekWidgetByName(Panel_runes_skill,"Text_reson_1"):hide()
        local data = g_tab("TAB_Skill",v)
        if self.data.hero and ResonanceCache.isSunHero(self.data.hero.heroData.id) and self.sunData and not g_isFinishByIndex(self.sunData.Rune,self.data.hero.runeIndex) then
            local lastData = data
            data = g_tab("TAB_Skill",ResonanceCache.getChildSkill( self.data.hero.heroData.id,v ))
            if data ~= lastData then
                Text_reson_1:show()
            end
        end     
        if self._args.refineData  then
            data = self:nextSkill(data)
        end
        -- dump(data)
        g_loadTextureByCode(Image_skill,"res/icon/Skill/skill_"..data.Icon..".png",self)
        Text_runeskill_name:setString(data.s_Name)
        Text_runeskill_des:setString(data.s_Describe)
        UIBase:addTouchEventListenerWithType(Image_skill,function()
            g_openDlgWithName("UITipsSkill",DlgManager._tips,{data.GroupID,data.Level})
        end)
        Panel_runes_skill:setAnchorPoint(0, 1)
        self.ListView_show:addChild(Panel_runes_skill)
    end

    if self.data.showownner then
        local text = self.nodes.Panel_hero_own_add:clone()
        local Text_hero_own = g_seekWidgetByName(text,"Text_hero_own")
        self.ListView_show:addChild(text)
        if self.runeAtt.heroid and self.runeAtt.heroid > 0 then
            Text_hero_own:setString(string.format(g_getStrById(2946), g_tab("TAB_Hero", HeroCache.getHeroInfo(self.runeAtt.heroid).configid, 's_Name')))
        else
            Text_hero_own:setString(string.format(g_getStrById(2946), g_getStrById(517)))
        end
    end
    if g_manager:find("UIEquipRuneList") or g_manager:find("UISpaceHeroMessage") or g_manager:find("UIReward") or g_manager:find("UIEquipRuneSelect") or self.data.isNotShowBtn or g_manager:find("UIChat") then

    elseif self.data.notuse then
    elseif self.sunData and not g_isFinishByIndex(self.sunData.Rune,self.data.hero.runeIndex) then  
        local  item3 = self.nodes.Panel_reson:clone()
        -- print(tolua.isnull(item3),tolua.isnull(self.nodes.Panel_reson))
        self.ListView_show:addChild(item3)  
    else
        if g_manager:find("UIBag") then
           
            if (self.itemData.Quality ==5 and self.runeAtt.refinelv == 0) or self.itemData.Quality < 5 then
                local Panel_puton_btn = self.Panel_puton_btn:clone()
                Panel_puton_btn:setAnchorPoint(0, 1)
                self.ListView_show:addChild(Panel_puton_btn)
                --萃取
               
                if self.itemData.Quality < 5 then
                    g_seekWidgetByName(Panel_puton_btn, "Button_hardening"):hide()
                    g_seekWidgetByName(Panel_puton_btn, "Button_compose"):show()
                else
                    g_seekWidgetByName(Panel_puton_btn, "Button_hardening"):show()
                    g_seekWidgetByName(Panel_puton_btn, "Button_compose"):hide()    
                end
                if self.runeAtt.refinelv ~= 0 then
                    g_gray( g_seekWidgetByName(Panel_puton_btn, "Button_recast"))
                end
            end

            if self.itemData.Quality > 5 or  self.runeAtt.refinelv ~= 0 then
                local Panel_puton_btn = self.Panel_unloads_btn_2:clone()
                Panel_puton_btn:setAnchorPoint(0, 1)
                self.ListView_show:addChild(Panel_puton_btn)
                if self.runeAtt.refinelv ~= 0 then
                    -- self.Button_recast_3:hide()
                    g_seekWidgetByName(Panel_puton_btn,"Button_recast"):hide()
                    g_seekWidgetByName(Panel_puton_btn,"Button_resolve"):hide()
                end
            end
        elseif g_manager:find("UIMyHero") or g_manager:find("UIResonanceShow") then
            local sunData = ResonanceCache.isSunHero(self.data.hero.heroData.id)
               
            if sunData and not g_isFinishByIndex(sunData.Rune,self.data.hero.runeIndex) then
                local  item3 = self.nodes.Panel_reson:clone()
                self.ListView_show:addChild(item3)
            else 
                if (self.itemData.Quality ==5 and self.runeAtt.refinelv == 0) or self.itemData.Quality < 5 then
                    --萃取
                    local Panel_unloads_btn = self.Panel_unloads_btn:clone()
                    Panel_unloads_btn:setAnchorPoint(0, 1)
                    self.ListView_show:addChild(Panel_unloads_btn)
                   
                    -- g_gray( g_seekWidgetByName(Panel_unloads_btn, "Button_hardening"))
                    if self.runeAtt.refinelv ~= 0  or  self.runeAtt.refinelv ~= 0 then
                        g_gray( g_seekWidgetByName(Panel_unloads_btn, "Button_recast"))
                    end
                    if self.itemData.Quality < 5 then
                        g_seekWidgetByName(Panel_unloads_btn, "Button_compose"):show() 
                        g_seekWidgetByName(Panel_unloads_btn, "Button_hardening"):hide()
                    else
                        g_seekWidgetByName(Panel_unloads_btn, "Button_hardening"):show()
                        g_seekWidgetByName(Panel_unloads_btn, "Button_compose"):hide()    
                    end
                end
                if self.itemData.Quality > 5 or self.runeAtt.refinelv ~= 0 then
                    local Panel_puton_btn = self.Panel_unloads_btn_1:clone()
                    Panel_puton_btn:setAnchorPoint(0, 1)
                    self.ListView_show:addChild(Panel_puton_btn)
                    if self.runeAtt.refinelv ~= 0 then
                        -- self.Button_recast_3:hide()
                        g_seekWidgetByName(Panel_puton_btn,"Button_recast"):hide()
                    end
                end
             end   
        end
    end
    self.listChild = self.ListView_show:getChildren()
    local height = 0
    local heitab = {}
    for i, v in ipairs(self.listChild) do
        table.insert(heitab, height)
        height = height + v:getContentSize().height
        -- dump(v:getContentSize().height)
    end
    
    -- self.ListView_show:refreshView()
    -- self.ListView_show:setContentSize(self.ListView_show:getContentSize().width,height)
    -- self.Image_Sure_Gg:setContentSize(self.Image_Sure_Gg:getContentSize().width,170+height)

    for i,v in ipairs(self.listChild) do
        if i == 1 then
            if proplen > 1 then
                v:setPosition(0, height - heitab[i] + Panel_basic_attHieght)
            else
                v:setPosition(0, height - heitab[i])
            end        
        else
            v:setPosition(0, height - heitab[i])
        end
        -- else
        --     -- v:setPosition(0, height - heitab[i])
        -- end
        -- dump(height - heitab[i])
    end

    -- -- self.Panel_tips_show:setContentSize(self.Panel_tips_show:getContentSize().width,170+self.ListView_show:getContentSize().height)
    -- -- -- if g_manager:find("UIBag") then
    -- -- self.Panel_tips_show:setPositionY(self.Panel_tips_show:getPositionY() +self.Panel_tips_show:getContentSize().height/2 -self.initHeight/2  )
    self.ListView_show:setContentSize(self.ListView_show:getContentSize().width,height)
    self.Panel_tips_show:setContentSize(self.Panel_tips_show:getContentSize().width,200+self.ListView_show:getContentSize().height)
    self.Image_Sure_Gg:setContentSize(self.Image_Sure_Gg:getContentSize().width,200+self.ListView_show:getContentSize().height)

    -- for i,v in ipairs(self.ListView_show:getChildren()) do
    --     dump(v:getName())
    --     v:setPositionX(0)
    --     print(v:getPositionY(),v:getPositionX())

    -- end
    local tipsHeight = self.Panel_tips_show:getContentSize().height
    -- for i,v in ipairs(self.listChild) do
    --     -- v:setPosition(0, 0)
    --     if i == 1 then
    --         if proplen > 1 then
    --             -- v:setPosition(0, height - heitab[i] + Panel_basic_attHieght)
                
    --         else
    --             v:setPosition(0, height - heitab[i])
    --         end
    --     else
    --         -- v:setPosition(0, height - heitab[i])
    --     end
    --     -- dump(height - heitab[i])
    -- end
    self.Panel_tips_show:setPositionY( self._root:getContentSize().height/2+self.Panel_tips_show:getContentSize().height/2   )
    local tipsY = self.Panel_tips_show:getPositionY()
    local moveY = 0
    if tipsHeight > self.initHeight then
        moveY = tipsHeight - self.initHeight
    else
        moveY = self.initHeight - tipsHeight 
    end
   
    print(moveY,tipsY,self.initY)
   
    self.allChild = self.Panel_tips_show:getChildren()
    for i,v in ipairs(self.allChild) do
        print(v:getName())
        if self.Panel_tips_show:getContentSize().height > self._root:getContentSize().height/2 then
            v:setPositionY(v:getPositionY() +moveY )
        else
            v:setPositionY(v:getPositionY()  -moveY  )

        end
    end
end

function UITipsRunes:nextSkill(data)
    local skill = {}
    local lv = 0
    for i,v in ipairs(g_tabSrc("TAB_Skill")) do
        if data.GroupID == v.GroupID then
            table.insert( skill, v )
        end
    end
    for i,v in ipairs(skill) do
        if data.id == v.id then
            lv = i
            break
        end
    end
    if skill[lv+1] then
        return skill[lv+1]
    else
        print("没有下一级技能")
        return data    
    end
end

function UITipsRunes:drawAttItem(item)
    local v = item.data
    if not v  then
        item:hide()
        return 
    end
     local Panel_basic_att = item
    local Image_att_type = g_seekWidgetByName(Panel_basic_att,"Image_att_type")
    local Text_basic_name = g_seekWidgetByName(Panel_basic_att,"Text_basic_name")
    local Text_basic_num = g_seekWidgetByName(Panel_basic_att,"Text_basic_num")
    g_loadTextureByCode(Image_att_type,"res/icon/UIAttribute/attribute_"..g_tab("TAB_Attribute",v.id,"Icon")..".png",self)
    Text_basic_name:setString(g_tab("TAB_Attribute",v.id,"s_Describe"))
    if g_tab("TAB_Attribute",v.id,"Percent") == 1 then
        Text_basic_num:setString(v.value)
    else
        Text_basic_num:setString(v.value/100 .."%")    
    end
    Text_basic_num:setColor(g_convertColor("5E4324"))
    if v.isNew then
        Text_basic_num:setColor(g_convertColor("358223"))
    else
        Text_basic_num:setColor(g_convertColor("5E4324"))
    end
    -- dump(item.data)
end

function UITipsRunes:openSkillShow( )
    g_openDlgWithName("UIMyHeroSkill", DlgManager._tips)
end

function UITipsRunes:wash()
    local runeAtt = self.runeAtt
    local canjump, open = g_checkCanJump(149)
    if canjump then
        g_openDlgWithName("UIEquipRune",DlgManager._ui):DrawRunes(runeAtt)
        g_closeDlgWithName('UITipsRunes')
    end
end

function UITipsRunes:compose()
    self:close()
    -- if g_manager:find("UIBag") then
    --     g_closeDlgWithName("UIBag")
    -- end
    g_openDlgWithName("UIEquip",DlgManager._ui,{2})
end
function UITipsRunes:recast()
    g_openDlgWithName("UIRuneRecast",nil,self.runeAtt)
    self:close()
end
function UITipsRunes:resolve()
    -- g_showFloatText(161)
    local func = function()
        -- g_showFloatText(161)
        local reader = item_pb.MSG_ITEM_RESOLVE_REQ()
        dump(self.data.data.id)
        reader.itemid = self.data.data.id
        reader.count = 1
        NetWorkManager.sendMsg(msg_pb.MSGID_ITEM_RESOLVE_REQ,reader)
    end
    g_openDlgWithName("UISureAgain",nil,{_type = 1}):setData(string.format(g_getStrById(813),self.itemData.u_Decompose[1][1], self.itemData.u_Decompose[1][2] ),function ()
       if self.itemData.Quality >=4 then
            g_openDlgWithName("UISureAgain"):setData(g_getStrById(1359),function ()
                func()    
            end,nil,1)    
        else
            func()    
       end
    end,nil,1)
end
function UITipsRunes:puton()
    self:close()
    if g_manager:find("UIBag") then
        g_closeDlgWithName("UIBag")
    end
    g_openDlgWithName("UIMyHeroBag",DlgManager._ui)
end

function UITipsRunes:hardening()

end
function UITipsRunes:unloads()
    
    local reader = hero_pb.MSG_HERO_DETTACH_RUNE_REQ()
    reader.heroid = self.data.hero.heroData.id
	reader.index = self.data.hero.runeIndex
    NetWorkManager.sendMsg(msg_pb.MSGID_HERO_DETTACH_RUNE_REQ,reader)
    self:close()
end
function UITipsRunes:change()
    g_openDlgWithName("UIMyHeroRune",DlgManager._ui,self._args.hero)
    self:close()
end
function UITipsRunes:onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_ITEM_RESOLVE_RESP then
        if reader.returncode == 0 then
            printLog(reader)
            g_award(reader)
            self:close()
        end
    end
end

return UITipsRunes