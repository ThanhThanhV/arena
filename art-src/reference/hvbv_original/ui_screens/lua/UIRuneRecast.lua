local UIRuneRecast = class("UIRuneRecast",UIBase)

function UIRuneRecast:onInit()
    self.csbPath = "res/ccs/UIRuneRecast.csb"
    self:createNode()
    self.data = self._args
    dump(self.data)
    g_loadTextureByCode(self.nodes.Image_8,"res/icon/UITitle/title_22.png",self)
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))

    self.Panel_rune_item = g_seekWidgetByName(self._root,"Panel_rune_item")
    self.Button_tips = g_seekWidgetByName(self._root,"Button_tips",handler(self,self.openHelp))
    self.Text_rune_name = g_seekWidgetByName(self._root,"Text_rune_name")

    self.Panel_rune_before = g_seekWidgetByName(self._root,"Panel_rune_before")
    self.Panel_rune_after = g_seekWidgetByName(self._root,"Panel_rune_after")

    self.ListView_rune_base_before = g_seekWidgetByName(self._root,"ListView_rune_base_before")
    self.ListView_rune_skill_before = g_seekWidgetByName(self._root,"ListView_rune_skill_before")

    self.ListView_rune_base_after = g_seekWidgetByName(self._root,"ListView_rune_base_after")
    self.ListView_rune_skill_after = g_seekWidgetByName(self._root,"ListView_rune_skill_after")

    self.Button_recast_start = g_seekWidgetByName(self._root,"Button_recast_start",handler(self,self.recastStart))
    self.Button_save = g_seekWidgetByName(self._root,"Button_save",handler(self,self.save))
    self.Button_up = g_seekWidgetByName(self._root,"Button_up",handler(self,self.runeUp))
    self.Button_recast = g_seekWidgetByName(self._root,"Button_recast",handler(self,self.recast))
    self.Button_recast_start.posX =self.Button_recast_start:getPositionX()
    self.Button_up.posX = self.Button_up:getPositionX()
    self.Panel_recast_cost_2 = g_seekWidgetByName(self._root,"Panel_recast_cost_2")
    self.Panel_recast_cost_2_text = {}
    self.Panel_recast_cost_2_icon = {}
    for i=1,3 do
        local Image_coin_luck_icon = g_seekWidgetByName(self.Panel_recast_cost_2,"Image_coin_luck_icon_"..i)
        local Text_coin_luck_num = g_seekWidgetByName(self.Panel_recast_cost_2,"Text_coin_luck_num_"..i)
        table.insert( self.Panel_recast_cost_2_text, Text_coin_luck_num )
        table.insert( self.Panel_recast_cost_2_icon, Image_coin_luck_icon )
    end

    self.Panel_recast_cost_1 = g_seekWidgetByName(self._root,"Panel_recast_cost_1")
    self.Panel_recast_cost_text = {}
    self.Panel_recast_cost_icon = {}
    for i=1,2 do
        local Text_coin_num = g_seekWidgetByName(self.Panel_recast_cost_1,"Text_coin_num_"..i)
        local Image_coin_icon = g_seekWidgetByName(self.Panel_recast_cost_1,"Image_coin_icon_"..i)
        table.insert( self.Panel_recast_cost_text, Text_coin_num )
        table.insert( self.Panel_recast_cost_icon, Image_coin_icon )
    end

 
    self.LoadingBar_luck = g_seekWidgetByName(self._root,"LoadingBar_luck")
    self.Text_luck_num = g_seekWidgetByName(self._root,"Text_luck_num")

    self.Panel_rare_up = g_seekWidgetByName(self._root,"Panel_rare_up")
    self.Text_rare_up_des = g_seekWidgetByName(self._root,"Text_rare_up_des")
    self.Text_rare_up_go = g_seekWidgetByName(self._root,"Text_rare_up_go",handler(self,self.openSkillShow))

    self.Panel_rare = g_seekWidgetByName(self._root,"Panel_rare")
    self.Text_rare_des = g_seekWidgetByName(self._root,"Text_rare_des")
    self.Text_rare_go = g_seekWidgetByName(self._root,"Text_rare_go",handler(self,self.openSkillShow))

    self.Panel_luck = g_seekWidgetByName(self._root,"Panel_luck")
    self.Text_luck_des = g_seekWidgetByName(self._root,"Text_luck_des")
    self.CheckBox_luck = g_seekWidgetByName(self._root,"CheckBox_luck",handler(self,self.selectLuck))
    self.isSelect = false
    self.CheckBox_luck:setSelected(self.isSelect)
    self.Button_luck_des = g_seekWidgetByName(self._root,"Button_luck_des",handler(self,self.openTipsHelp))

    self.Panel_base = g_seekWidgetByName(self._root,"Panel_base")
    self.Panel_random_base = g_seekWidgetByName(self._root,"Panel_random_base")
    self.Panel_skill = g_seekWidgetByName(self._root,"Panel_skill")
    self.Panel_random_skill = g_seekWidgetByName(self._root,"Panel_random_skill")

    self.Image_luck = g_seekWidgetByName(self._root,"Image_luck")

    g_seekWidgetByName(self._root,"Text_before_word")
    g_seekWidgetByName(self._root,"Text_after_word")


    self.configid = self.data.configid
    self.itemData = g_tab("TAB_Item",self.configid)
    self.quality = self.itemData.Quality
    self.recastData = g_tab("TAB_RuneRecast",self.quality)
    if self.quality <=3 then
        self.recast = 1
        self.chose = 0
    else
        self.recast = 1
    end
    self:drawUp()
    self:drawBefore()
    self:drawAfter()
    self:drawBottom()
end

   function UIRuneRecast:openHelp( )
        g_openDlgWithName("UIRule",nil,{8})
    end
    
    function UIRuneRecast:openTipsHelp( )
        g_openDlgWithName("UIRule",nil,{13})
    end

function UIRuneRecast:openSkillShow()
    g_openDlgWithName("UIMyHeroSkill")
end

function UIRuneRecast:showTips( )
    g_openDlgWithName("UIRule",nil,{1})
end

function UIRuneRecast:drawUp( ... )
    
    -- local data = {}
    -- data.configid = self.configid
    self.Panel_rune_item:removeAllChildren()
    local nitem = G_ItemAll:icon({configid = self.configid,netData = self.data})
    g_seekWidgetByName(nitem,"Text_num"):hide()
    self.Panel_rune_item:addChild(nitem)
    g_showItemTips(self.Panel_rune_item,{configid = self.configid})
    self.Text_rune_name:setString(self.itemData.s_Name)
end

function UIRuneRecast:drawBefore()
    self.ListView_rune_base_before:removeAllChildren()
    self.ListView_rune_skill_before:removeAllChildren()
    for i,v in ipairs(self.data.prop) do
        local item = self.Panel_base:clone()
        local Image_base_type = g_seekWidgetByName(item,"Image_base_type")
        local Text_base_type = g_seekWidgetByName(item,"Text_base_type")

        g_loadTextureByCode(Image_base_type,"res/icon/UIAttribute/attribute_"..g_tab("TAB_Attribute",v.id,"Icon")..".png",self)
        if g_tab("TAB_Attribute",v.id,"Percent") == 1 then
            Text_base_type:setString(g_tab("TAB_Attribute",v.id,"s_Describe")..":"..v.value)
        else
            -- Text_basic_num:setString(v.value/100 .."%")  
            Text_base_type:setString(g_tab("TAB_Attribute",v.id,"s_Describe")..":"..v.value/100 .. "%")  
        end
        
        self.ListView_rune_base_before:pushBackCustomItem(item)
    end

    for i,v in ipairs(self.data.skill) do
        local item = self.Panel_skill:clone()
        local data = g_tab("TAB_Skill",v)
        local Image_skill_icon = g_seekWidgetByName(item,"Image_skill_icon",handler(self,self.shopSkillTips))
        Image_skill_icon.data = data
        local Text_skill_name = g_seekWidgetByName(item,"Text_skill_name")
        Text_skill_name:setColor(g_getColor(data.Quality))
        local Text_skill_att_des = g_seekWidgetByName(item,"Text_skill_att_des")
        g_loadTextureByCode(Image_skill_icon,"res/icon/Skill/skill_"..data.Icon..".png",self)
        Text_skill_name:setString(data.s_Name)
        Text_skill_att_des:setString(data.s_Describe)
        self.ListView_rune_skill_before:pushBackCustomItem(item)
    end
end

function UIRuneRecast:shopSkillTips(sender)
    g_openDlgWithName("UITipsSkill",DlgManager._border,{sender.data.GroupID,sender.data.Level})
end

function UIRuneRecast:drawAfter()
    self.ListView_rune_base_after:removeAllChildren()
    self.ListView_rune_skill_after:removeAllChildren()
    if #self.data.ready_prop == 0 then
        for i,v in ipairs(self.data.prop) do
            local item = self.Panel_random_base:clone()
            
            self.ListView_rune_base_after:pushBackCustomItem(item)
        end
    
        for i=1,#self.data.skill do
            local item = self.Panel_random_skill:clone()
            local Text_random_skill_des = g_seekWidgetByName(item,"Text_random_skill_des")
            Text_random_skill_des:setString(g_getStrById(847))
            self.ListView_rune_skill_after:pushBackCustomItem(item)
        end
    else
       

        for i,v in ipairs(self.data.ready_prop) do
            local item = self.Panel_base:clone()
            local Image_base_type = g_seekWidgetByName(item,"Image_base_type")
            local Text_base_type = g_seekWidgetByName(item,"Text_base_type")
    
            g_loadTextureByCode(Image_base_type,"res/icon/UIAttribute/attribute_"..g_tab("TAB_Attribute",v.id,"Icon")..".png",self)
            if g_tab("TAB_Attribute",v.id,"Percent") == 1 then
                Text_base_type:setString(g_tab("TAB_Attribute",v.id,"s_Describe")..":"..v.value)
            else
                Text_base_type:setString(g_tab("TAB_Attribute",v.id,"s_Describe")..":"..(v.value / 100)..'%')
            end
            self.ListView_rune_base_after:pushBackCustomItem(item)
        end
    
        for i,v in ipairs(self.data.ready_skill) do
            local item = self.Panel_skill:clone()
            local data = g_tab("TAB_Skill",v)
            local Image_skill_icon = g_seekWidgetByName(item,"Image_skill_icon",handler(self,self.shopSkillTips))
            Image_skill_icon.data = data
            local Text_skill_name = g_seekWidgetByName(item,"Text_skill_name")
            Text_skill_name:setColor(g_getColor(data.Quality))
            local Text_skill_att_des = g_seekWidgetByName(item,"Text_skill_att_des")
            g_loadTextureByCode(Image_skill_icon,"res/icon/Skill/skill_"..data.Icon..".png",self)
            Text_skill_name:setString(data.s_Name)
            Text_skill_att_des:setString(data.s_Describe)
            self.ListView_rune_skill_after:pushBackCustomItem(item)
        end
    end
    
end

function UIRuneRecast:upData(index)
    self.chose = index
    self.recast = self.recast + 2
    print("self.chose",self.recast)
    self:recastStart()
end

function UIRuneRecast:drawBottom()
    if self.quality <=3 then
        self.Panel_recast_cost_2 :hide()
        self.Button_up:hide()
        self.Button_save:hide()
        self.Button_recast:hide()
        self.Panel_rare_up:hide()
        self.Panel_luck:hide()
        self.Image_luck:hide()
        self.Panel_rare:hide()

        for i,v in ipairs(self.recastData.u_Normal) do
            self.Panel_recast_cost_text[i]:setString(g_getBigNumString(ItemCache.getItemCount(v[1])) .."/"..v[2])
            -- print(ItemCache.getItemCount(v[1]),v[2])
            if ItemCache.getItemCount(v[1]) < v[2] then
                self.Panel_recast_cost_text[i]:setColor(cc.c3b(255,0,0 ))
            end
            g_showItemTips(self.Panel_recast_cost_icon[i],{configid = v[1]})
            g_loadTextureByCode(self.Panel_recast_cost_icon[i],"res/icon/Item/item_"..v[1]..".png",self)
        end
        if #self.data.ready_prop ~=0 then
            self.Button_save:show()
            self.Button_recast_start:setPositionX(self.Button_up:getPositionX())
           
            self.Button_recast_start:show()
             
        else
            self.Button_save:hide()
            self.Button_recast_start:setPositionX(self.Button_recast_start.posX)
            
            self.Button_recast_start:show()
              
        end
    elseif self.quality >3 then
        self.Panel_recast_cost_2 :hide()
        self.Button_up:hide()
        self.Button_save:hide()
        self.Button_recast:hide()
        self.Panel_rare_up:hide()
        self.Button_recast_start:show()
        self.Text_rare_des:setString(string.format( g_getStrById(378),self.recastData.NeedTime - g_player.recast_count[self.quality] ))
        self.LoadingBar_luck:setPercent(100 *g_player.recast_count[self.quality]/self.recastData.NeedTime)
        self.Text_luck_num:setString(g_player.recast_count[self.quality] .."/".. self.recastData.NeedTime)
        self.Panel_luck:hide()
        if self.quality >=5  then
            self.Panel_luck:show()
        end
        
        if self.isSelect  then
            self.Panel_rare_up:show()
            self.Panel_rare:hide()
            self.Panel_recast_cost_1 :hide()
            self.Panel_recast_cost_2 :show()
            -- dump(self.Panel_recast_cost_2_icon[2])
            self.Text_rare_up_des:setString(string.format( g_getStrById(377),self.recastData.NeedTime - g_player.recast_count[self.quality] ) )
            for i,v in ipairs(self.recastData.u_Luck) do
                self.Panel_recast_cost_2_text[i]:setString(g_getBigNumString(ItemCache.getItemCount(v[1]) ) .."/"..g_getBigNumString(v[2]))
                g_showItemTips(self.Panel_recast_cost_2_icon[i],{configid = v[1]})
                if ItemCache.getItemCount(v[1]) < v[2] then
                    self.Panel_recast_cost_2_text[i]:setColor(cc.c3b(255,0,0 ))
                end
                g_loadTextureByCode(self.Panel_recast_cost_2_icon[i],"res/icon/Item/item_"..v[1]..".png",self)
            end
        else
            self.Panel_rare_up:hide()
            self.Panel_rare:show()
            self.Panel_recast_cost_2 :hide()
            self.Panel_recast_cost_1 :show()
            for i,v in ipairs(self.recastData.u_Normal) do
                self.Panel_recast_cost_text[i]:setString(g_getBigNumString(ItemCache.getItemCount(v[1]) ) .."/"..g_getBigNumString(v[2]))
                g_showItemTips(self.Panel_recast_cost_icon[i],{configid = v[1]})
                if ItemCache.getItemCount(v[1]) < v[2] then
                    self.Panel_recast_cost_text[i]:setColor(cc.c3b(255,0,0 ))
                end
                g_loadTextureByCode(self.Panel_recast_cost_icon[i],"res/icon/Item/item_"..v[1]..".png",self)           
            end

        end
       
        if #self.data.ready_prop ~=0 then
            self.Button_save:show()
            self.Button_recast_start:setPositionX(self.Button_up.posX)
            if g_player.recast_count[self.quality] >=self.recastData.NeedTime then
                self.Button_up:show()
                self.Button_recast_start:hide()
                -- self.recast = 3
            end
        else
            self.Button_save:hide()
            self.Button_recast_start:setPositionX(self.Button_recast_start.posX)
            if g_player.recast_count[self.quality] >=self.recastData.NeedTime then
                self.Button_up:show()
                self.Button_recast_start:hide()
                self.Button_up:setPositionX(self.Button_recast_start.posX)
                -- self.recast = 3
            end
        end
    end
end

function UIRuneRecast:recastStart()


    if not self.isSelect then
        for i,v in ipairs(self.recastData.u_Normal) do
            if i == 1 then
                if g_player.rune_elite  < v[2] then
                    g_showItemNotEnough(v[1])
                    return 
                end
            else
                if ItemCache.getItemCount(v[1])  < v[2] then
                    g_showItemNotEnough(v[1])
                    return 
                end    
            end
           
        end
    else
        for i,v in ipairs(self.recastData.u_Luck) do
            if i == 1 then
                if g_player.rune_elite  < v[2] then
                    g_showItemNotEnough(v[1])
                    return 
                end
            else
                if ItemCache.getItemCount(v[1])  < v[2] then
                    g_showItemNotEnough(v[1])
                    return 
                end    
            end
        end
    end

    -- if  g_player.recast_count[self.quality] >= 15 then
    --     g_openDlgWithName("UIRuneSkillSelect")
    -- else
        self.chose = self.chose or 0
        local reader = item_pb.MSG_ITEM_RUNE_RECAST_REQ()
        reader.itemid = self.data.id
        print(self.recast,"============")
        reader.recast = self.recast
        reader.chose = self.chose
        print(self.data.id,self.recast,self.chose)
        NetWorkManager.sendMsg(msg_pb.MSGID_ITEM_RUNE_RECAST_REQ,reader)
    -- end    
    
end

function UIRuneRecast:recast()
   

end

function UIRuneRecast:save()
    local reader = item_pb.MSG_ITEM_RUNE_REPLACE_REQ()
    reader.itemid = self.data.id
    NetWorkManager.sendMsg(msg_pb.MSGID_ITEM_RUNE_REPLACE_REQ,reader)
end

function UIRuneRecast:runeUp()
    g_openDlgWithName("UIRuneSkillSelect",nil,self.recastData)
end

function UIRuneRecast:selectLuck()
    self.isSelect = not self.isSelect
    -- self.CheckBox_luck:setSelected(self.isSelect)
    
    self:drawBottom()
    if self.isSelect then
        self.recast = 2
    else
        self.recast = 1    
    end
end

function UIRuneRecast:onMessage(msgId,reader)

    if msgId == msg_pb.MSGID_ITEM_RUNE_RECAST_RESP then
        self.data  =    ItemCache.getItemInfo(self.data.id)
        dump(self.data)    
        print(self.recast,self.chose)
        -- if self.recast == 3 then
        --     self.recast = 1
        -- end
        if self.recast == 4 then
            self.recast = 2
        elseif self.recast == 3 then
            self.recast = 1
        end
        self.chose = 0
        self:drawUp()
        self:drawAfter()
        self:drawBottom()
    elseif msgId == msg_pb.MSGID_ITEM_RUNE_REPLACE_RESP then
        self.data  =    ItemCache.getItemInfo(self.data.id)
        dump(self.data)    
        self:drawUp()
        self:drawBefore()
        self:drawAfter()
        self:drawBottom()
    elseif msgId == msg_pb.MSGID_ITEM_UPDATE_RESP then 
		-- ItemCache.updateInfo(reader)
        -- printLog  
        
    end    
end

return UIRuneRecast