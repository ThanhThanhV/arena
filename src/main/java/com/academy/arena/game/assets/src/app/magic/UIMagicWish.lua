local UIMagicWish = class("UIMagicWish",UIBase)

function UIMagicWish:initUI()
	self.csbPath = "res/ccs/UIMagicWish.csb"
	self:createNode()
end
function UIMagicWish:onInit()
    self:initUI()
    self.reopen = g_tabSrc("TAB_ArtifactReopen")
    self.blessing = g_tabSrc("TAB_ArtifactBlessing")
    self.circleBar = g_createCircleLoadingBar(self.nodes.Image_shadow,"res/images/UIMagicWish/magicwish_bg_5","res/images/UIMagicWish/magicwish_bg_4")
    self.allMagic = {}
    -- if g_player.lv >= 90 then
	-- 	NetWorkManager.sendMsg(msg_pb.MSGID_ARTIFACT_BLESSING_INFO_REQ)
	-- end
    g_seekWidgetByName(self._root,"Button_skill_show",handler(self,self.openMax))
    self.isFrist = true
    -- ExtendGameObject(self.nodes.Panel_effect_up)
    for i,v in ipairs(g_tabSrc("TAB_Artifact")) do
        local magic = g_seekWidgetByName(self._root,"Panel_magic_"..i,handler(self,self.selectMagic))
        local Text_unseal = g_seekWidgetByName(magic,"Text_unseal")
        Text_unseal:setString(string.format(g_getStrById(14440),0))
        ExtendGameObject(magic)
        magic.index = i
        magic.data = v
        table.insert(self.allMagic,magic)
        if i == 1 then
            self:selectMagic(magic)
        end
        self:drawMagic(magic,v)
    end   
    self.Panel_unseal = g_seekWidgetByName(self._root,"Panel_unseal")
    self.Panel_wish = g_seekWidgetByName(self._root,"Panel_wish")
    self.Button_explain = g_seekWidgetByName(self._root,"Button_explain",handler(self,self.openRule))
    self.Button_back = g_seekWidgetByName(self._root,"Button_back",handler(self,self.close))
    self.Text_max = g_seekWidgetByName(self._root,"Text_max"):hide()
    -- self.Button_wish = g_seekWidgetByName(self._root,"Button_wish",handler(self,self.wish))
    self.isPlaying = false
    self:drawUI()
end    

function UIMagicWish:openMax()
    g_openDlgWithName("UIMagicWishMax",nil,{configid = self.configid})
end

function UIMagicWish:drawUI()
    self.reopenData = self.reopen[ArtifactCache.reopen_lv]
    self.blessData = self.blessing[ArtifactCache.bless_lv]

    
    dump(self.blessData)
    dump(ArtifactCache.bless_lv)
    self.nodes.Text_all_lv:setString(string.format(g_getStrById(3759) ,self.blessData.Lv))

    self.currMaxBlessLv = self.reopenData.BlessingMax
    -- if g_play.lv < self.reopenData.NeedRoleLv then
    --     self.Panel_wish:hide()
    --     self.Panel_unseal:show()
    --     self:drawUnseal()
    --     return
    -- end
    if g_player.lv < self.reopenData.NeedRoleLv then
        g_grayCanClick(self.nodes.Button_unseal)
        -- g_grayCanClick(self.nodes.Button_wish)
    end
    if self.currMaxBlessLv == ArtifactCache.bless_lv  then
        self.Panel_wish:hide()
        self.Panel_unseal:show()
        self:drawUnseal()
        self.nodes.Panel_max:hide()
    else
        self.Panel_wish:show()
        self.Panel_unseal:hide()
        self.nodes.Panel_max:hide()
        self:drawWish()    
    end
    self.isMax = false
    if not next(self.blessData.u_Consume[1]) then
        self.isMax = true
        self.Panel_wish:hide()
        self.Panel_unseal:hide()
        self.nodes.Panel_max:show()
        self:drawMax()
    end
    if self.reopenData.Lv ~= 0 then
        local lv = (self.reopenData.Lv)%5
        local showEff = lv + 1
        if showEff > 5 then
            showEff = 5
        end
        if self.isMax then
            lv = 5
            showEff = 6
        end

        for i, v in ipairs(self.allMagic) do
            local Image_no_open = g_seekWidgetByName(v,"Image_no_open"):show()
            local Image_magic_mask_bg = g_seekWidgetByName(v,"Image_magic_mask_bg"):hide()
            local Panel_open_effect = g_seekWidgetByName(v,"Panel_open_effect"):show()
            local Image_magic_bg = g_seekWidgetByName(v,"Image_magic_bg"):hide()
            local Text_unseal = g_seekWidgetByName(v,"Text_unseal")
            local Effect_UIGuildSkill_01 = g_seekWidgetByName(v,"Effect_UIGuildSkill_01"):hide()
            Text_unseal:setString(string.format(g_getStrById(14440),ArtifactCache.artReponLv(i)))
            -- Panel_open_effect:removeAllChildren()
            Panel_open_effect:hide()
            ExtendGameObject(Panel_open_effect)
            
            if lv == 0 then
                if self.currMaxBlessLv == ArtifactCache.bless_lv  then 
                    Image_magic_bg:hide()
                    Image_magic_mask_bg:show()    
                    if i == 1 then
                        self:drawArtModle(v.data,v)
                    end
                else
                    Image_no_open:hide()
                    Image_magic_bg:show()
                    Panel_open_effect:show()
                    if not Panel_open_effect.effect then
                        -- GameEffect.createEffect(self,256,function(obj)
                        --     Panel_open_effect:addChild(obj)
                        --     Panel_open_effect.effect = obj
                        --     GameEffect.setAnimation(obj,0,"animation",true)
                        -- end,true)
                        local gameEffect = GameEffect.createEffect(self,4,277,nil,nil,false,true)
                        gameEffect:setPosition(Panel_open_effect:getContentSize().width/2, Panel_open_effect:getContentSize().height / 2)
                        gameEffect:addTo(Panel_open_effect)
                        gameEffect:setAnimation(0,'animation',true)
                        gameEffect:setScale(0.8)
                        Panel_open_effect.effect = gameEffect
                    end
                            
                    if i == 5 then
                        self:drawArtModle(v.data,v)
                    end    
                end    
            else
                if i == lv then
                    self:drawArtModle(v.data,v)
                end
                if i <= lv then
                    Image_no_open:hide()
                    Image_magic_bg:show()
                    Panel_open_effect:show()
                    if not Panel_open_effect.effect then
                        -- GameEffect.createEffect(self,256,function(obj)
                        --     Panel_open_effect:addChild(obj)
                        --     Panel_open_effect.effect = obj
                        --     GameEffect.setAnimation(obj,0,"animation",true)
                        -- end,true)
                        local gameEffect = GameEffect.createEffect(self,4,277,nil,nil,false,true)
                        gameEffect:setPosition(Panel_open_effect:getContentSize().width/2, Panel_open_effect:getContentSize().height / 2)
                        gameEffect:addTo(Panel_open_effect)
                        gameEffect:setAnimation(0,'animation',true)
                        gameEffect:setScale(0.8)
                        Panel_open_effect.effect = gameEffect
                    end
                else
                    Image_magic_bg:hide()
                    Image_magic_mask_bg:show()    
                end    
            end

            if showEff == i and self.currMaxBlessLv == ArtifactCache.bless_lv then
                Effect_UIGuildSkill_01:show()
                local gameEffect = GameEffect.createEffect(self,4,275,nil,nil,false,true)
                gameEffect:setPosition(Effect_UIGuildSkill_01:getContentSize().width/2, Effect_UIGuildSkill_01:getContentSize().height / 2)
                gameEffect:addTo(Effect_UIGuildSkill_01)
                gameEffect:setAnimation(0,'animation',true)
                gameEffect:setScale(0.8)
                -- delayCall(function()
                    self:drawArtModle(v.data,v)
                -- end,0.1)
                
            end
        
        end
    else
        self:drawArtModle(self.allMagic[1].data,self.allMagic[1])   
        
        g_seekWidgetByName(self.allMagic[1],"Effect_UIGuildSkill_01"):show() 
    end
    
   self:setPer()
end

function UIMagicWish:drawMax()
    self.nodes.ListView_att_max:removeAllChildren()
    local data = self.blessData
    local isShowAtt = false
    for i, v in ipairs(data.u_Attribute) do
        if  next(v) then
            isShowAtt = true
            local item = self.nodes.Panel_magic_ob_att:clone()
            local Image_magic_att_icon = g_seekWidgetByName(item,"Image_magic_att_icon")
            local Text_magic_att = g_seekWidgetByName(item,"Text_magic_att")
            local Text_magic_name = g_seekWidgetByName(item,"Text_magic_name")
            local att = g_tab("TAB_Attribute",v[1])
            local str = att.s_Describe.." "
            if att.Percent == 1 then
                Text_magic_att:setString("+"..v[2])
            else
                Text_magic_att:setString("+"..v[2]/100 .."%")    
            end
            Text_magic_name:setString(str)
            g_setLabelScale(Text_magic_name)
            self:loadIcon(Image_magic_att_icon,"UIAttribute","attribute_"..att.Icon)
            self.nodes.ListView_att_max:addChild(item)
        end    
    end
   
    self.nodes.Text_skill_des_now_max:setString(data.AttGet/100 .."%")

    self.nodes.Text_skill_des_max:setString(self.reopenData.s_Skill)
end
function UIMagicWish:drawMaxSkill(id)
    local data = self.reopen[#self.reopen-5+id]
    self.nodes.Text_skill_des_max:setString(data.s_Skill)
end
function UIMagicWish:setPer()
    local par = 0

        local currPar = self.reopen[ArtifactCache.reopen_lv]
        local lastPar = self.reopen[ArtifactCache.reopen_lv-1]    
        local nextPar = self.reopen[ArtifactCache.reopen_lv+1]
        local tab = {}
        for i, v in ipairs(self.reopen) do
            if v.NeedRoleLv == self.reopenData.NeedRoleLv  then
                if v.id <= ArtifactCache.reopen_lv then
                    table.insert(tab,v)
                end
            end
        end 
        local mod = (self.reopenData.Lv)%5
        if mod == 0 then
            mod = 5
        end
        if next(tab) then
            if not nextPar then
                par = ((mod - 1)*20) +(ArtifactCache.bless_lv - lastPar.BlessingMax)/(4)  *20
            else
                if not lastPar then
                    par = 0
                else
                    
                    par = ((mod - 1)*20)  + (ArtifactCache.bless_lv - lastPar.BlessingMax)/(nextPar.BlessingMax - currPar.BlessingMax) *20
                end    
            end    
        else
            if not lastPar then
                par = 0
            else
                if not nextPar then
                    par = ((mod - 1)*20) +(ArtifactCache.bless_lv - lastPar.BlessingMax)/(4)  *20
                else
                    par = (ArtifactCache.bless_lv - lastPar.BlessingMax)/(nextPar.BlessingMax - currPar.BlessingMax)  *20
                end
            end    
        end
    -- end
    local lv =  self.reopenData.Lv%5
    if lv == 0 and self.reopenData.Lv ~= 0 and ArtifactCache.bless_lv == self.reopenData.BlessingMax  then
        par = 0
    end    
    if self.isMax then
        par = 100
    end
    -- g_openTips(par)
    if self.isPlaying then
        self:playeAction(par)
    else
        self.circleBar:setPercentage(par)
    end
end

function UIMagicWish:drawUnseal()
    if not self.Panel_item then
        self.Panel_item = g_seekWidgetByName(self.Panel_unseal,"Panel_item")
        self.Text_skill_des = g_seekWidgetByName(self.Panel_unseal,"Text_skill_des")
        self.Text_skill_att_name = g_seekWidgetByName(self.Panel_unseal,"Text_skill_att_name")
        self.Text_skill_cost = g_seekWidgetByName(self.Panel_unseal,"Text_skill_cost")
        self.Button_unseal = g_seekWidgetByName(self._root,"Button_unseal",handler(self,self.unseal))
        
    end

    local data = self.reopenData.u_Consume[1]
    if next(data) then
        self.Text_max:hide()
        -- for i, v in ipairs(self.reopenData.u_Consume) do
        for i = 1, 2 do
            local v = self.reopenData.u_Consume[i]
            local item = g_seekWidgetByName(self._root,"Panel_item_show"..i):hide()
            if v and next(v) then
                item:show()
                local itemData = g_tab("TAB_Item",v[1])
                local Panel_item = g_seekWidgetByName(self.Panel_unseal,"Panel_item"..i)
                Panel_item:removeAllChildren()
                local nitem = G_ItemAll:icon({configid = v[1],netData = {count = 0,configid = v[1]}})
                Panel_item:addChild(nitem)
                g_showItemTips(Panel_item,{configid = v[1]})
                local Text_skill_att_name = g_seekWidgetByName(self.Panel_unseal,"Text_skill_att_name"..i)
                Text_skill_att_name:setString(itemData.s_Name)
                Text_skill_att_name:setColor(g_convertColor(g_tab("TAB_Color", itemData.Quality + 1, "s_Color")))
                local Text_skill_cost = g_seekWidgetByName(self.Panel_unseal,"Text_skill_cost"..i)
                Text_skill_cost:setString(g_getBigNumString( ItemCache.getItemCount(v[1])).."/"..g_getBigNumString(v[2]))
                if ItemCache.getItemCount(v[1]) < v[2] then
                    Text_skill_cost:setColor(cc.c3b(255,68,68))
                else
                    Text_skill_cost:setColor(cc.c3b(73,255,90))  
                end
            end    
        end
    else
        self.Button_unseal:hide()
        self.Text_max:show()  
    end    
    local data = self.reopen[ArtifactCache.reopen_lv+1]
    if data then
        self.Text_skill_des:setString(data.s_Skill)
    else
        self.Text_skill_des:setString(self.reopenData.s_Skill)    
    end    
end

function UIMagicWish:drawWish()
    if not self.Text_skill_des_now then
        self.Text_skill_des_now = g_seekWidgetByName(self.Panel_wish,"Text_skill_des_now")
        self.Text_skill_des_next = g_seekWidgetByName(self.Panel_wish,"Text_skill_des_next")
        self.ListView_att = g_seekWidgetByName(self.Panel_wish,"ListView_att")
        self.Panel_refine_cost = g_seekWidgetByName(self.Panel_wish,"Panel_refine_cost")
        self.Button_wish = g_seekWidgetByName(self.Panel_wish,"Button_wish",handler(self,self.wish))
        self.Text_skill_des_now = g_seekWidgetByName(self.Panel_wish,"Text_skill_des_now")
    end

    self.ListView_att:removeAllChildren()
    local data = self.blessData
    local nextData = self.blessing[ArtifactCache.bless_lv+1]
    local isShowAtt = false
    for i, v in ipairs(data.u_Attribute) do
        if  next(v) then
            isShowAtt = true
            local item = self.nodes.Panel_magic_ob_att:clone()
            local Image_magic_att_icon = g_seekWidgetByName(item,"Image_magic_att_icon")
            local Text_magic_name = g_seekWidgetByName(item,"Text_magic_name")
            local Text_magic_att = g_seekWidgetByName(item,"Text_magic_att")
            local att = g_tab("TAB_Attribute",v[1])
            local str = att.s_Describe.." "
            if att.Percent == 1 then
                Text_magic_att:setString(v[2])
            else
                Text_magic_att:setString(v[2]/100 .."%")    
            end
            Text_magic_name:setString(str)
            g_setLabelScale(Text_magic_name)
            -- Text_magic_att:setContentSize(item:getContentSize().width,Text_magic_att:getContentSize().height)
            self:loadIcon(Image_magic_att_icon,"UIAttribute","attribute_"..att.Icon)
            self.ListView_att:addChild(item)
        end    
    end
    self.nodes.Text_no_skill:hide()
    if not isShowAtt then
        self.nodes.Text_no_skill:show()
    end
    if not nextData then
        for i = 1, 2 do
            local item = self.nodes["Image_cost_coin_bg_"..i]:hide()
        end   
        self.Text_skill_des_now:setString(data.AttGet/100 .."%")
        self.Text_skill_des_next:setString(data.AttGet/100 .."%") 
        self.nodes.Text_max:show()
        self.nodes.Button_wish:hide()
        return
    end
    self.Text_skill_des_now:setString(data.AttGet/100 .."%")
    self.Text_skill_des_next:setString(nextData.AttGet/100 .."%")
    
    

    local cost = data.u_Consume
    for i = 1, 2 do
        local item = self.nodes["Image_cost_coin_bg_"..i]:hide()
        if  cost[i] and next(cost[i])  then
            item:show()
            local Image_cost_coin = g_seekWidgetByName(item,"Image_cost_coin")
            -- g_loadTextureByCode(Image_cost_coin, 'res/icon/ItemSmall/itemsmall_'..  ..'.png',self)
            self:loadIcon(Image_cost_coin,"Item","item_"..g_tab("TAB_Item",cost[i][1],"Icon"))
            g_showItemTips(Image_cost_coin,{configid = cost[i][1]})
            local Text_cost_coin = g_seekWidgetByName(item,"Text_cost_coin")
            Text_cost_coin:setString(g_getBigNumString( ItemCache.getItemCount(cost[i][1])).."/"..g_getBigNumString(cost[i][2]))
            g_setLabelScale(Text_cost_coin)
            if ItemCache.getItemCount(cost[i][1]) < cost[i][2] then
                Text_cost_coin:setColor(cc.c3b(255,68,68))
            else
                Text_cost_coin:setColor(cc.c3b(73,255,90))  
            end
            local   Button_add = g_seekWidgetByName(item,"Button_add")
            self:addTouchEventListenerWithType(Button_add,function ()
                g_showItemNotEnough(cost[i][1])
            end)  
        end

    end
end

function UIMagicWish:drawMagic(node,data)
    local Image_magic_mask_bg = g_seekWidgetByName(node,"Image_magic_mask_bg")
    local Image_magic_bg = g_seekWidgetByName(node,"Image_magic_bg")
    local Image_magic_show = g_seekWidgetByName(node,"Image_magic_show")
    local Panel_magic_effect = g_seekWidgetByName(node,"Panel_magic_effect")
    local Image_no_open = g_seekWidgetByName(node,"Image_no_open")
    local Text_no_open = g_seekWidgetByName(node,"Text_no_open")
    local Image_open = g_seekWidgetByName(node,"Image_open")
    local Text_open = g_seekWidgetByName(node,"Text_open")

    local RoleShapesID = data.RoleShapesID
    -- local open = false
    -- for art,artifact in ipairs(ArtifactCache.artifact) do
    --     if artifact.configid == data.id then
    --         open = true
    --         if artifact.skinid > 0 then
    --             RoleShapesID = g_tab('TAB_ArtifactTrans',artifact.skinid,'RoleShapesID')
    --         end
    --     end
    -- end

    -- self:loadSprite(Image_magic_show,"UI/IconAtlas/Magic/magic_" .. RoleShapesID .. ".png")
    self:loadIcon(Image_magic_show,"Magic","magic_" .. RoleShapesID)

    
   

end

function UIMagicWish:drawArtModle(data,item)
    -- if item and self.currMaxBlessLv == ArtifactCache.bless_lv then
    --     g_seekWidgetByName(item,"Effect_UIGuildSkill_01"):show()
    -- end
    self.configid = data.id 
    local RoleShapesID = data.OpenEffect
    -- for art,artifact in ipairs(ArtifactCache.artifact) do
    --     if artifact.configid == data.id then
    --         if artifact.skinid > 0 then
    --             RoleShapesID = g_tab('TAB_ArtifactTrans',artifact.skinid,'OpenEffect')
    --         end
    --     end
    -- end
    if not self.RoleShapesID or self.RoleShapesID ~= data.OpenEffect then
        self.nodes.Panel_effect_up:removeAllChildren()
        self.RoleShapesID = RoleShapesID
        -- GameEffect.createEffect(self,RoleShapesID,function(obj)
        --     self.nodes.Panel_effect_up:addChild(obj)
        --     GameEffect.setAnimation(obj,0,"animation",true)
        -- end,true)
        -- local gameEffect = GameEffect.createEffect(self,4,278,nil,nil,true,false)
        --     gameEffect:setPosition(self.nodes.Panel_effect_up:getContentSize().width/2, 0)
        --     gameEffect:addTo(self.nodes.Panel_effect_up)
        --     gameEffect:setAnimation(0,'animation',false)
        --     gameEffect:setScale(0.5)

        local skinId = g_tab('TAB_Artifact', data.id, 'RoleShapesID')
        local effect = GameEffect:create(self,3,skinId,nil,nil,false,false)
        effect:setAnimation(0, 'holdon', true)
        effect:setPosition(self.nodes.Panel_effect_up:getContentSize().width/2,self.nodes.Panel_effect_up:getContentSize().height/2)
        self.nodes.Panel_effect_up:addChild(effect)
        UIBase:addTouchEventListenerWithType(self.nodes.Panel_effect_up,function()
            local skill = ArtifactCache.reopen[ArtifactCache.reopen_lv].u_AttGetSkillGroup[data.id]
            local lv = 1
            for i,v in ipairs(ArtifactCache.artifact) do
                if v.configid == data.id then
                    lv = v.skilllv
                end
            end
            local skillData = LocalData.skillModel[skill][lv]
            local artInfo = {}
            artInfo.configid = data.id
            artInfo.reopen_lv = ArtifactCache.reopen_lv
            artInfo.bless_lv = ArtifactCache.bless_lv
            artInfo.create_time = ArtifactCache.create_time
            local param = {
                artifactblessreopen = artInfo
            }
            g_openDlgWithName("UITipsSkill",DlgManager._border,{skillData.GroupID,skillData.Level,nil,nil,nil,nil,nil,param})
        end)
    end    
end

function UIMagicWish:selectMagic(sender)
    local data = sender.data
    if ArtifactCache.artReponLv(data.id) <= 0 then
        return
    end
    local skill = ArtifactCache.reopen[ArtifactCache.reopen_lv].u_AttGetSkillGroup[data.id]
    local lv = 1
    for i,v in ipairs(ArtifactCache.artifact) do
        if v.configid == data.id then
            lv = v.skilllv
        end
    end
    local skillData = LocalData.skillModel[skill][lv]
    local artInfo = {}
    artInfo.configid = data.id
    artInfo.reopen_lv = ArtifactCache.reopen_lv
    artInfo.bless_lv = ArtifactCache.bless_lv
    artInfo.create_time = ArtifactCache.create_time
    local param = {
        artifactblessreopen = artInfo
    }
    if self.selectData and self.selectData == data then
        -- g_openDlgWithName("UITipsMagicWish",nil,{data = data,reopen = self.reopenData,bless = self.blessData})
        g_openDlgWithName("UITipsSkill",DlgManager._border,{skillData.GroupID,skillData.Level,nil,nil,nil,nil,nil,param})
        return
    end
    self.selectData = data
   
    if not self.isFrist then
        -- g_openDlgWithName("UITipsMagicWish",nil,{data = data,reopen = self.reopenData,bless = self.blessData})
        g_openDlgWithName("UITipsSkill",DlgManager._border,{skillData.GroupID,skillData.Level,nil,nil,nil,nil,nil,param})
    end
    self.isFrist = false

    if self.isMax then
        self:drawArtModle(data)
        self:drawMaxSkill(data.id)
    end    
end

function UIMagicWish:openRule()
    g_openDlgWithName("UIRule",nil,{116})
end
function UIMagicWish:wish()
    -- if g_player.lv < self.reopenData.NeedRoleLv then
    --     return g_openTips(string.format(g_getStrById(4528),self.reopenData.NeedRoleLv)) 
    -- end 
    if self.isPlaying then
        return
    end
    for i, v in ipairs(self.blessData.u_Consume) do
        if ItemCache.getItemCount(v[1]) <v[2] then
            return g_showItemNotEnough(v[1])
        end
    end
    NetWorkManager.sendMsg(msg_pb.MSGID_ARTIFACT_BLESSING_UP_REQ)

end
function UIMagicWish:unseal()
    if self.isPlaying then
        return
    end
    if g_player.lv < self.reopenData.NeedRoleLv then
        return g_openTips(string.format(g_getStrById(14528),self.reopenData.NeedRoleLv))
    end    
    for i, v in ipairs(self.reopenData.u_Consume) do
        if ItemCache.getItemCount(v[1]) <v[2] then
            return g_showItemNotEnough(v[1])
        end
    end
    NetWorkManager.sendMsg(msg_pb.MSGID_ARTIFACT_REOPEN_UP_REQ)
end

function UIMagicWish:effect(effectid,func)
    self.reopenData = self.reopen[ArtifactCache.reopen_lv]
    self.blessData = self.blessing[ArtifactCache.bless_lv]
    local lv =  self.reopenData.Lv%5
    
    local node = nil
    if lv == 0 and self.reopenData.Lv ~= 0 and ArtifactCache.bless_lv == self.reopenData.BlessingMax  then
        -- GameEffect.createEffect(self,257,function(obj)
        --     self.nodes.Panel_model:addChild(obj)
        --     GameEffect.setAnimation(obj,0,"animation",false)
        -- end,true)
        self.nodes.Panel_model:stopAllActions()
        self.nodes.Panel_model:removeAllChildren()
        local gameEffect = GameEffect.createEffect(self,4,278,nil,nil,false,false)
        gameEffect:setPosition(self.nodes.Panel_model:getContentSize().width/2, self.nodes.Panel_model:getContentSize().height/2)
        gameEffect:addTo(self.nodes.Panel_model)
        gameEffect:setAnimation(0,'animation',false)
    end
    if lv == 0 then
        node = self.allMagic[5]
    else
        node = self.allMagic[lv]    
    end
    local Panel_magic_effect = g_seekWidgetByName(node,"Panel_magic_effect")
    Panel_magic_effect:removeAllChildren()
    -- GameEffect.createEffect(self,effectid,function(obj)
    --     Panel_magic_effect:addChild(obj)
    --     GameEffect.setAnimation(obj,0,"animation",false,func)
    -- end,true)
    if effectid then
        local gameEffect = GameEffect.createEffect(self,4,effectid,nil,nil,false,false)
        gameEffect:setPosition(Panel_magic_effect:getContentSize().width/2, Panel_magic_effect:getContentSize().height/2)
        gameEffect:addTo(Panel_magic_effect)
        gameEffect:setAnimation(0,'animation',false)
    end
end

function UIMagicWish:playeAction(par)
    local count = self.circleBar:getPercentage()
    local endCount = par
    if par == 0 then
        endCount = 100
    end
    local time = 0.05
    local func = function(Opacity)
        for i,v in ipairs(self.allMagic) do
            -- v:setOpacity(OpacityNum)
            if Opacity then
                v:setOpacity(255/3)
                -- v:runAction(cc.Sequence:create(cc.FadeOut:create(1)))
            else
                local cal1 = cc.CallFunc:create(function()
                    self.isPlaying = false
                end)
                v:runAction(cc.Sequence:create(cc.FadeIn:create(0.25),cal1))
            end
        end
    end
    func(true)
    local delay = cc.DelayTime:create(time)
    local cal2 = cc.CallFunc:create(function()
        count = count + 1
        self.circleBar:setPercentage(count)
        if count < endCount then
        else
            func(false)
            if par == 0 then
                self.circleBar:setPercentage(par)
            end
            self.circleBar:stopAllActions()
        end
    end)
    local seq1 = cc.Sequence:create(delay,cal2)
    local repet = cc.RepeatForever:create(seq1)
    self.circleBar:runAction(repet)
end

function UIMagicWish:onMessage(msgid,reader)
    if msgid == msg_pb.MSGID_ARTIFACT_REOPEN_UP_RESP then 
        if reader.returncode == 0 then
            -- self.isPlaying = false
            self:effect(276,self:drawUI())
        end
    elseif msgid == msg_pb.MSGID_ARTIFACT_BLESSING_UP_RESP then 
        if reader.returncode == 0 then
            self.isPlaying = true
            local lv =  self.reopenData.Lv%5
            self:effect(nil,self:drawUI())
        end
    elseif msgid == msg_pb.MSGID_ARTIFACT_BLESSING_INFO_RESP then
        printLog(reader)
    end
end

return UIMagicWish