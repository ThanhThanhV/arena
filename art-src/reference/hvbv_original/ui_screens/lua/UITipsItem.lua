local UITipsItem = class("UITipsItem",UIBase)

function UITipsItem:onInit()
    self.csbPath = "res/ccs/UITipsItem.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.closeUI))

    self.data = self._args
    -- dump(self.data)
    dump(self.data.configid)
    self.itemData = g_tab("TAB_Item",self.data.configid)
    dump(self.itemData)

    self.Panel_item_show = g_seekWidgetByName(self._root,"Panel_item_show")
    self.Text_item_name = g_seekWidgetByName(self._root,"Text_item_name")
    self.Text_shards_type = g_seekWidgetByName(self._root,"Text_shards_type")
    self.Text_shards_type:setString(g_getStrById(239))
    self.Button_shards_soure = g_seekWidgetByName(self._root,"Button_shards_soure",handler(self,self.shardSoure))
    self.ListView_suits = g_seekWidgetByName(self._root,"ListView_suits")
    self.Panel_item = g_seekWidgetByName(self._root,"Panel_item")
    self.Panel_open_item = g_seekWidgetByName(self._root,"Panel_open_item")
    self.Panel_account_des = g_seekWidgetByName(self._root,"Panel_account_des")
    self.Image_Sure_Gg = g_seekWidgetByName(self._root,"Image_Sure_Gg")
    self.Panel_tips_show = g_seekWidgetByName(self._root,"Panel_tips_show")
    self.ListView_1 = g_seekWidgetByName(self._root,"ListView_1")
    self.Text_type_show = g_seekWidgetByName(self._root,"Text_type_show")
    self.Panel_function = g_seekWidgetByName(self._root,"Panel_function")
    --一个使用按钮
    self.Panel_change_btn_use = g_seekWidgetByName(self._root,"Panel_change_btn_use")
    --使用+来源
    self.Panel_change_btn = g_seekWidgetByName(self._root,"Panel_change_btn")
    --一个出售按钮
    self.Panel_change_btn_0 = g_seekWidgetByName(self._root,"Panel_change_btn_0")
    --三个按钮
    self.Panel_change_btn_1 = g_seekWidgetByName(self._root,"Panel_change_btn_1")
    --合成+详情
    self.Panel_shards_btn = g_seekWidgetByName(self._root,"Panel_shards_btn")

    self.Panel_shards_btn_0 = g_seekWidgetByName(self._root,"Panel_shards_btn_0")
    self.ItemType = self.itemData.ItemType
    self.initHeight = self.Panel_tips_show:getContentSize().height
    self.initY = self.Panel_tips_show:getPositionY()

    self:DrawUI()

    self:DrawList()
end




function UITipsItem:closeUI()
    if g_manager:findMore('UITipsItem', 5792421) then
        g_closeMoreDlgWithName('UITipsItem', 5792421)
        return
    end
    g_closeDlgWithName('UITipsItem')
end

function UITipsItem:DrawUI(  )
    self.Text_item_name:setString(self.itemData.s_Name)
    self.Text_item_name:setColor(g_convertColor(g_tab("TAB_Color",self.itemData.Quality+1,"s_Color")))

    local data = {}
    data.configid = self.data.configid
    data.count = self.data.count
    if self.itemData.ButtonType == 5 or self.itemData.ButtonType == 3 or self.itemData.ItemType == 1023 then
        data.star = self.data.star or self.itemData.Star
    end
    -- dump(self.itemData)
    local nitem = G_ItemAll:icon({configid = self.data.configid,netData = data})
    if nitem.hideUse then
        nitem:hideUse()
    end
    
    if nitem.Image_floorHide then
        nitem:Image_floorHide()
    end
    if not g_manager:find("UIBag") then
       local user =  g_seekWidgetByName(nitem,"Image_use")
       if   user then
            user:hide()
       end


    end
    if g_seekWidgetByName(nitem,"Text_num") then
        g_seekWidgetByName(nitem,"Text_num"):hide()
    end
    self.Panel_item_show:addChild(nitem)
    local nums = g_getBigNumString(ItemCache.getItemCount(data.configid))
    self.Text_num = g_seekWidgetByName(self._root,"Text_num")
    self.Text_num:setString(nums)
    self.Text_type_show:setString(self.itemData.s_TypeDesc)
    local item1 = self.Panel_function:clone()
    if self.itemData.s_UseDesc and self.itemData.s_UseDesc ~= "" then
        local Text_basic_des_0 = g_seekWidgetByName(item1,"Text_basic_des_0")
        Text_basic_des_0:setString( self.itemData.s_UseDesc)
        local Text_basic_des  = g_seekWidgetByName(item1,"Text_basic_des")
        Text_basic_des:setString(g_getStrById(214))
        local Text_type_show = g_seekWidgetByName(item1,"Text_type_show")
        g_setLabelScale(Text_type_show)
        self.ListView_1:addChild(item1)
    else
    end
    if  #self.itemData.u_SourceID == 0  then
        g_seekWidgetByName(self._root,"Panel_shards_type"):hide()
    end
    local item2 = self.Panel_account_des:clone()
    if self.itemData.s_Describe and self.itemData.s_Describe ~= "" then
        local Text_account = g_seekWidgetByName(item2,"Text_account")
        local des = string.split(self.itemData.s_Describe,"\n")
        local num = 0
        Text_account:getVirtualRenderer():setMaxLineWidth(Text_account:getContentSize().width)
        -- Text_account:setContentSize(Text_account:getContentSize().width,0)
		Text_account:ignoreContentAdaptWithSize(true)
        -- Text_account:setString(self.itemData.s_Describe)
        Text_account:setString(self.itemData.s_Describe)

        dump(Text_account:getContentSize())
        -- for i,v in ipairs(des) do
        --     local width = g_getWigthForFont(v,Text_account:getFontSize())
        --     local widthNum =  width/(Text_account:getContentSize().width) 
        --     dump(widthNum)
        --     print("=======================")
        --     if widthNum > 1 and widthNum <1.02 then
        --         widthNum = math.floor( widthNum )
        --     elseif widthNum >= 1.02  or widthNum < 1 then

        --         if widthNum >0.9 and  widthNum < 1 then
        --             widthNum = 2
        --         else
        --             widthNum = math.ceil( widthNum ) 
        --         end
        --     end
        --     dump(widthNum)
        --     num = num + widthNum
        -- end
        -- local width = g_getWigthForFont(self.itemData.s_Describe,Text_account:getFontSize())
        -- local widthNum = math.ceil( width/Text_account:getContentSize().width )
        -- if num == 1 then
        -- else    
            -- Text_account:setContentSize(Text_account:getContentSize().width,(22  )*num) 
            item2:setContentSize(item2:getContentSize().width,Text_account:getContentSize().height+5   ) 
            dump(item2:getContentSize())
            Text_account:setPositionY(Text_account:getContentSize().height + (item2:getContentSize().height - Text_account:getContentSize().height)/2)

        -- end
        self.ListView_1:addChild(item2)
        
    else
    end

    local item3 = self.ListView_suits:clone()
    if #self.itemData.u_GiftItem ~=0 then
        local canuseitem = {}
        for i,v in ipairs(self.itemData.u_GiftItem) do
            local Heroid = g_tab("TAB_Item",v[1],"u_ComposeID")[1] 
            if v[3] <= g_player.lv and g_player.lv <= v[4] and (HandbookCache.checkHeroIsHave(Heroid) or  not table.indexOf(ActivityCache.gethandbookData(),Heroid)) then
                table.insert(canuseitem, v)
            end
        end
        self.ListView_1:addChild(item3)
        if #canuseitem > 16 then
            item3:setContentSize(item3:getContentSize().width,(self.Panel_item:getContentSize().height + item3:getItemsMargin())*4)
        else
            item3:setContentSize(item3:getContentSize().width,(self.Panel_item:getContentSize().height + item3:getItemsMargin())*math.ceil(#canuseitem/4 ))
        end
        g_createListViewItem(self,item3,4,canuseitem,self.Panel_item,handler(self,self.updateItem), #canuseitem,nil,nil,nil,nil)
    else

    end
    local item4 = self.ListView_suits:clone()
    if self.itemData.DropID ~=0 and self.itemData.ButtonType ~= 3  and self.itemData.ItemType ~= 5001 then
        local dropGroup = {}
        for i,v in ipairs(g_tabSrc("TAB_Drop")) do
            if  v.DropID == self.itemData.DropID then
                table.insert( dropGroup,v)
            end
        end
        if #dropGroup > 6 then
            item4:setContentSize(item4:getContentSize().width,(self.Panel_open_item:getContentSize().height+10)*6.5)
        else
            item4:setContentSize(item4:getContentSize().width,(self.Panel_open_item:getContentSize().height + 10)*#dropGroup)
            local size = item4:getInnerContainerSize()
            -- dump(size)
            size.height = self.Panel_open_item:getContentSize().height
            item4:setInnerContainerSize(size)
        end
        g_createListViewItem(self,item4,1,dropGroup,self.Panel_open_item,handler(self,self.updateItem2), #dropGroup,nil,nil,nil,nil)
        self.ListView_1:addChild(item4)

    else

    end

    local item5 
    if self.itemData.ButtonType ~= 3 then
        if #self.itemData.u_SourceID ~= 0 then
            if not self.data.nogetway then
                self.Button_shards_soure:show()
                self.Text_shards_type :show()  
            else
                self.Button_shards_soure:hide()  
                self.Text_shards_type :hide() 
            end
        else
            self.Button_shards_soure:hide()  
            self.Text_shards_type :hide()  
        end
        if g_player.levelid <=3 then
            self.Button_shards_soure:hide()  
            self.Text_shards_type :hide()  
        end
        dump(self.data.showUse)
        -- if g_manager:find('UIRechargeTitleShop') or g_manager:find('UIBagUse') or  g_manager:find("UITipsSelect") or g_manager:find("UIBagSellHero") or g_manager:find("UIShopCentre") or g_manager:find("UIShop") or g_manager:find("UIMyHero") or g_manager:find("UIReward") or g_manager:find("UIMyHeroBag") or g_manager:find("UICity") or g_manager:find("UIHook") then
        -- else
        --     if g_manager:find("UIBag") and not g_manager:find("UIActivityLimit") and  not  g_manager:find("UIReward") and not g_manager:find("UITipsItem") and not g_manager:find("UIChat") then
            if self.data.showUse then
                if self.itemData.UseID ~= 0 and self.itemData.SellPrice ~= 0 then
                    item5 = self.Panel_change_btn_1:clone()
                    g_seekWidgetByName(item5,"Button_sell",handler(self,self.itemSell))
                    if self.itemData.ItemType == 9001 then
                        g_seekWidgetByName(item5,"Text_sell"):setString(g_getStrById(95))
                    end
                    g_seekWidgetByName(item5,"Button_use",handler(self,self.itemUse))
                    self.ListView_1:addChild(item5)
                elseif  #self.itemData.u_Decompose ~= 0 and  self.itemData.ItemType == 9001 then
                    item5 = self.Panel_change_btn_1:clone()
                    g_seekWidgetByName(item5,"Button_sell",handler(self,self.itemSell))
                    if self.itemData.ItemType == 9001 then
                        g_seekWidgetByName(item5,"Text_sell"):setString(g_getStrById(95))
                    end
                    g_seekWidgetByName(item5,"Button_use",handler(self,self.itemUse))
                    self.ListView_1:addChild(item5)
                elseif #self.itemData.u_Decompose[1] ~= 0 and self.itemData.UseID ~= 0 then
                    item5 = self.Panel_change_btn_1:clone()
                    g_seekWidgetByName(item5,"Button_sell",handler(self,self.itemSell))
                    g_seekWidgetByName(item5,"Text_sell"):setString(g_getStrById(95))
                    g_seekWidgetByName(item5,"Button_use",handler(self,self.itemUse))
                    self.ListView_1:addChild(item5)
                elseif     self.itemData.UseID ~= 0 and  self.itemData.SellPrice == 0 then
                    item5 = self.Panel_change_btn_use:clone()
                    g_seekWidgetByName(item5,"Button_use",handler(self,self.itemUse))
                    self.ListView_1:addChild(item5)
                elseif (self.itemData.SellPrice == 0 and math.floor(self.itemData.ItemType/3000) == 3) or self.itemData.ItemType == 4051 or self.itemData.ItemType == 4052 or self.itemData.ItemType == 3001 or self.itemData.ItemType == 3002 or self.itemData.ItemType == 3004  then
                    item5 = self.Panel_change_btn_use:clone()
                    g_seekWidgetByName(item5,"Button_use",handler(self,self.itemUse))
                    self.ListView_1:addChild(item5)
                elseif  self.itemData.SellPrice ~= 0 and math.floor(self.itemData.ItemType/3000) == 3   then
                    item5 = self.Panel_change_btn_1:clone()
                    g_seekWidgetByName(item5,"Button_sell",handler(self,self.itemSell))
                    if self.itemData.ItemType == 9001 then
                        g_seekWidgetByName(item5,"Text_sell"):setString(g_getStrById(95))
                    end
                    g_seekWidgetByName(item5,"Button_use",handler(self,self.itemUse))
                    self.ListView_1:addChild(item5)
                elseif self.itemData.SellPrice ~= 0 and math.floor(self.itemData.ItemType/3000) ~= 3 and g_manager:find("UIBag") and  not g_manager:find("UIRuneRecast") and   not g_manager:find("UIEquip") then
                    item5 = self.Panel_change_btn_0:clone()
                    g_seekWidgetByName(item5,"Button_sell",handler(self,self.itemSell))
                    self.ListView_1:addChild(item5)    
                elseif #self.itemData.u_ComposeID > 0 then --指定皮肤碎片
                    local u_SkinID = g_tab("TAB_Item", self.itemData.u_ComposeID[1], 'u_SkinID')
                    for i,v in ipairs(SkinCache.skinList) do
                        if v.exist_time == 0 and u_SkinID[1] == v.configid then
                            dump(g_tab("TAB_Skin", u_SkinID[1], 'HeroId'))
                            self.skinHeroId = g_tab('TAB_Skin', v.configid, 'HeroId')
                            break
                        end
                    end
                    if not canUsed then
                        for i,v in ipairs(ItemCache.itemInfo) do
                            local localData = g_tab("TAB_Item", v.configid)
                            if math.floor(localData.ItemType/1000) == 2 and #localData.u_ComposeID == 0 and #localData.u_SkinID > 0 and g_tab("TAB_Skin", localData.u_SkinID[1], 'EffTime') < 0 and u_SkinID[1] == localData.u_SkinID[1] then
                                self.skinHeroId = g_tab('TAB_Skin', localData.u_SkinID[1], 'HeroId')
                                break
                            end
                        end
                    end
                    if self.skinHeroId then
                        item5 = self.Panel_change_btn_use:clone()
                        g_seekWidgetByName(item5,"Button_use",handler(self,self.itemUse))
                        self.ListView_1:addChild(item5)
                    else
                        item5 = self.Panel_shards_btn_0:clone()
                        g_seekWidgetByName(item5,"Button_compose",handler(self,self.compose))
                        self.ListView_1:addChild(item5) 
                    end   
                end
            end
        --     end
            
        -- end    
       
    else
        -- print("_______")
         if ( g_manager:find("UIShopCentre") or g_manager:find("UIShop")) then
            if #self.itemData.u_SourceID ~= 0 then
                if not self.data.nogetway     then
                    self.Button_shards_soure:show()
                    self.Text_shards_type :show()  
                else
                    self.Button_shards_soure:hide()  
                    self.Text_shards_type :hide() 
                end
            else
                self.Button_shards_soure:hide()  
                self.Text_shards_type :hide()  
            end
        else
            if self.itemData.ItemType >= 6001 and  self.itemData.ItemType <= 6009  then
                if self.data.showUse then
                    if (g_manager:find('UITipsSelect') or g_manager:find("UIBag") and g_manager:find("UITipsItem")) and self.itemData.ItemType == 6001 then
                        item5 = self.nodes.Panel_details_btn:clone()
                        self.Button_details = g_seekWidgetByName(item5,"Button_details",handler(self,self.details))
                        self.Button_details:setName("Button_details")
                        self.ListView_1:addChild(item5)   
                    elseif  g_manager:find("UIBag") and not  g_manager:find("UIReward") and not g_manager:find("UITipsItem") and not g_manager:find('UITipsSelect') then
                        --dump(self.itemData.u_ComposeID[1])
                        if g_tab('TAB_Hero', self.itemData.u_ComposeID[1]) then
                            item5 = self.Panel_shards_btn:clone()
                            self.Button_compose = g_seekWidgetByName(item5,"Button_compose",handler(self,self.compose))
                            self.Button_compose:setName("compose")
                            self.Button_details = g_seekWidgetByName(item5,"Button_details",handler(self,self.details))
                            self.Button_details:setName("Button_details")
                            self.ListView_1:addChild(item5)  
                        else
                            item5 = self.Panel_shards_btn_0 :clone()
                            self.Button_compose = g_seekWidgetByName(item5,"Button_compose",handler(self,self.compose))
                            self.Button_compose:setName("compose")
                            self.ListView_1:addChild(item5)  
                        end
                    end
                end
            else
                item5 = self.Panel_shards_btn :clone()
                self.ListView_1:addChild(item5)
            end       
        end
        if g_player.levelid <=3 then
            self.Button_shards_soure:hide()  
            self.Text_shards_type :hide()  
        end
    end
    self.ListView_1:setTouchEnabled(false)
    self.listChild = self.ListView_1:getChildren()
    local height = 0
    local heitab = {}
    for i, v in ipairs(self.listChild) do
        table.insert(heitab, height)
        height = height + v:getContentSize().height
    end
    dump(height)
    self.ListView_1:setContentSize(self.ListView_1:getContentSize().width,height)
    if height>350 then
        self.Panel_tips_show:setContentSize(self.Panel_tips_show:getContentSize().width,150+height)  
        self.Image_Sure_Gg:setContentSize(self.Image_Sure_Gg:getContentSize().width,150+height)
    else
        self.Panel_tips_show:setContentSize(self.Panel_tips_show:getContentSize().width,200+height)  
        self.Image_Sure_Gg:setContentSize(self.Image_Sure_Gg:getContentSize().width,200+height)  
    end

    
    local tipsHeight = self.Panel_tips_show:getContentSize().height
   
        local tipsY = self.Panel_tips_show:getPositionY()
        local moveY = 0
        if tipsHeight > self.initHeight then
            moveY = tipsHeight - self.initHeight
        else
            moveY = self.initHeight - tipsHeight 
        end
      
       
        self.Panel_tips_show:setPositionY( self.nodes.Panel_aciton:getContentSize().height/2 +self.Panel_tips_show:getContentSize().height/2 )
        print(self.nodes.Panel_aciton:getContentSize().height/2,self.Panel_tips_show:getContentSize().height/2,display.height/2)
        self.allChild = self.Panel_tips_show:getChildren()
        for i,v in ipairs(self.allChild) do
           
            v:setPositionY(v:getPositionY() +self.Panel_tips_show:getPositionY() - self.initY + self.Panel_tips_show:getContentSize().height/2 - 185 )
        end
        
end

function UITipsItem:updateItem2(item)
    local data = item.data
    local Text_item_num_have = g_seekWidgetByName(item,"Text_item_num_have")
    local str = ""
    if data.MinDropNum == data.MaxDropNum then
        str = data.MinDropNum
    else
        str = data.MinDropNum.."~"..data.MaxDropNum    
    end
    dump(data.DropItemID)
    Text_item_num_have:setFontSize(26)
    Text_item_num_have:setString(g_tab("TAB_Item",data.DropItemID,"s_Name").."*"..str)
end

function UITipsItem:updateItem(item)
    local configid = item.data
    local data = {}
    data.configid = configid[1]
    data.count = configid[2]
    data.star  = g_tab("TAB_Item",configid[1],"Star")
    -- dump(configid)
    local nitem = G_ItemAll:icon({configid = data.configid,netData = data})
    -- g_seekWidgetByName(nitem,"Text_num"):hide()
    if nitem.hideUse then
        nitem:hideUse()
    end
    if  g_tab("TAB_Item",configid[1],"ItemType") == 5001 then
        -- 
        UIBase:addTouchEventListenerWithType(item,function (  )
            local heroData = {}
            local localData = g_tab("TAB_Item",configid[1])
            for i,v in ipairs(g_tabSrc("TAB_StarModel")) do
                if localData.HeroID == v.HeroId then
                    heroData = v
                    break
                end
            end
            --dump(heroData)
            g_openDlgWithName("UIHeroMessage",DlgManager._tips,{heroData = heroData}, 999) 
        end)
    else
        g_showItemTips(item,{configid = data.configid})
        -- UIBase:addTouchEventListenerWithType(item,function (  )
        --     local heroData = {}
        --     for i,v in ipairs(g_tabSrc("TAB_StarModel")) do
        --         if configid[1] == v.HeroId  then
        --             heroData = v
        --             heroData.StarID =v.HeroId
        --             heroData.StarLevel =v.Star
        --             break
        --         end
        --     end
             
        --     g_openDlgWithName("UIHeroMessage",nil,{heroData = heroData}) 
        -- end)
    end
    item:addChild(nitem)
end

function UITipsItem:DrawList(  )
    
end

function UITipsItem:compose()
    if self.itemData.u_ComposeID[2] > ItemCache.getItemCount(self.data.configid) then
        g_showItemNotEnough(self.data.configid)
        return 
    end
    if math.floor(ItemCache.getItemCount(self.data.configid)/self.itemData.u_ComposeID[2]) > 1 then
        g_openDlgWithName("UITipsCompose",DlgManager._border,{configid = self.data.configid})
        self:close()
        return 
    end
    local reader = item_pb.MSG_ITEM_COMPOSE_REQ()
    reader.item_id = self.data.configid
    reader.num = math.floor(ItemCache.getItemCount(self.data.configid)/self.itemData.u_ComposeID[2])
    reader.guidid = 0
    reader.guidid2 = 0
    NetWorkManager.sendMsg(msg_pb.MSGID_ITEM_COMPOSE_REQ,reader)
end

function UITipsItem:details()
    if g_manager:find('UITipsSelect') or g_manager:find("UIBag") and g_manager:find("UITipsItem")then
        local heroData = {}
        for i,v in ipairs(g_tabSrc("TAB_StarModel")) do
            if self.itemData.u_ComposeID[1] == v.HeroId then
                heroData = v
                dump(heroData)
                break
            end
        end
        g_openDlgWithName("UIHeroMessage",DlgManager._tips,{heroData = heroData}, 999) 
    else
        local herodata = LocalData.getHeroBaseInfo(self.itemData.u_ComposeID[1])
        g_openDlgWithName("UIHandbook",DlgManager._ui,{single = true, selectRaceType = 1, starMod = herodata, isHide = true, allDatas = {herodata}})
        self:close()
    end
end

--来源
function UITipsItem:shardSoure()
    g_openDlgWithName('UIGetAway', DlgManager._tips, {self.data.configid,})
    self:close()
end
--use
function UITipsItem:itemUse()
    if self.itemData.UseID ~= 0 then

        g_openUIBySouceType(self.itemData.UseID)
    else
        if self.itemData.ItemType == 9001  then
            self:close()
            if g_manager:findMore("UIBag") then
                g_closeDlgWithName("UIBag")
            end
            g_openDlgWithName("UIMyHeroBag",DlgManager._ui)
        elseif     self.itemData.ItemType == 4051 then
            self.titleId = 0
            for i,v in ipairs(g_tabSrc("TAB_RoleHeadFrame")) do
                if #v.u_Rule ~= 0 and v.u_Rule[2] == self.data.configid then
                    self.titleId = v.id
                end
            end
            g_openDlgWithName("UISpaceFigure",DlgManager._ui,{selectPage = 2,configid =  self.titleId})
            self:close()
        elseif     self.itemData.ItemType == 4052 then
          
            self.titleId = 0
            for i,v in ipairs(g_tabSrc("TAB_RoleTitle")) do
                if #v.u_Rule ~= 0 and v.u_Rule[2] == self.data.configid then
                    self.titleId = v.id
                end
            end
            local isHave = false
            for i,v in ipairs(HeadCache.haveTitle) do
               if self.titleId == v.configid then
                   isHave = true
               end
            end
            -- if not isHave then
                local reader = player_pb.MSG_PLAYER_UNLOCK_TITLE_REQ()
                reader.titleid = self.titleId
                NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_UNLOCK_TITLE_REQ,reader)
            -- else
            --     g_showTipsById(2183)    
            -- end
        elseif     self.itemData.ItemType == 3004 then   
            local reader = item_pb.MSG_ITEM_USE_REQ()
            reader.item_id = self.data.data.id
            reader.num = 1
            NetWorkManager.sendMsg(msg_pb.MSGID_ITEM_USE_REQ,reader)
    
        elseif     self.itemData.ItemType == 3001 then
            if self.data.data.count == 1 then
                local reader = item_pb.MSG_ITEM_USE_REQ()
                reader.item_id = self.data.data.id
                reader.num = 1
                NetWorkManager.sendMsg(msg_pb.MSGID_ITEM_USE_REQ,reader)
            else
                g_openDlgWithName("UIBagUse",DlgManager._border,{itemData=self.data})   
                self:close()
            end
        elseif self.itemData.ItemType == 3002 then
            g_openDlgWithName("UITipsSelect",DlgManager._border,{data=self.data})    
            self:close()
        elseif self.itemData.ItemType == 2001 then
            dump(self.skinHeroId)
            for i,v in ipairs(HeroCache.heroInfo) do
                if v.configid == self.skinHeroId then
                    g_openDlgWithName('UIMyHeroSkin', nil, {heroData = v})
                    break
                end
            end
            self:close()
        elseif   self.itemData.UseID ~= 0 then
            g_openUIBySouceType(self.itemData.UseID)
        end
    end
   
end

--use
function UITipsItem:itemSell()
    -- g_openDlgWithName("UITipsSell",DlgManager._view,{self._args.configid,self._args})
    -- self:close()
    -- if 95 then
        -- body
    -- end
    if self.itemData.ItemType == 9001 or (next(self.itemData.u_Decompose) and self.itemData.UseID ~= 0) then
        g_openDlgWithName("UITipsSell",DlgManager._border,{self._args.configid,self._args,2})
    else
        g_openDlgWithName("UITipsSell",DlgManager._border,{self._args.configid,self._args})
    end
    self:close()
end

function UITipsItem:onMessage(msgId,reader)
    if  msgId == msg_pb.MSGID_ITEM_COMPOSE_RESP then
        if reader.returncode == 0 then
            self:close()
        end
    elseif msgId == msg_pb.MSGID_ITEM_RESOLVE_RESP then
        if reader.returncode == 0 then
            g_award(reader)
           
            self:close()
        end
    elseif msgId == msg_pb.MSGID_ITEM_USE_RESP then
        if reader.returncode == 0 then
            if self.itemData.ItemType == 3004 then
                local inHearten = HeartenCache.crtInitHearten()
                inHearten.configid = self.itemData.HeroID
                g_openDlgWithName('UISupportLvUp', nil, {hearten = inHearten, activate = true})
            else
                g_award(reader)
            end
            
            -- if self then
            --     self:close()
            -- end
            g_closeDlgWithName('UITipsItem')
        end
    elseif msgId == msg_pb.MSGID_PLAYER_UNLOCK_TITLE_RESP then
        if reader.returncode == 0 then
            g_openDlgWithName("UITempleReward",DlgManager._ui, {data = {configid = self.titleId,appearancetype = 3}})
            self:close()
        end
    end

end


return UITipsItem