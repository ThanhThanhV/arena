local UIStronger = class("UIStronger",UIBase)

function UIStronger:onInit()
    self.csbPath = "res/ccs/UIStronger.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Button_back",handler(self,self.closeUI))
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.closeUI))

    self.btns = {}
    for i=1,4 do
        local btn = g_seekWidgetByName(self._root,"Button_stronger_"..i,handler(self,self.changeType), nil, 1.0)
        btn.index = i
        table.insert( self.btns, btn )
    end

    self.Panel_stronger_show = g_seekWidgetByName(self._root,"Panel_stronger_show")
    self.Panel_hero_select = g_seekWidgetByName(self._root,"Panel_hero_select")
    self.Panel_resources_show = g_seekWidgetByName(self._root,"Panel_resources_show")
    self.Panel_unfurl = g_seekWidgetByName(self._root,"Panel_unfurl")
    self.Panel_resources_go = g_seekWidgetByName(self._root,"Panel_resources_go")
    self.Panel_hero_show = g_seekWidgetByName(self._root,"Panel_hero_show")
    self.Panel_analysis = g_seekWidgetByName(self._root,"Panel_analysis")
    self.Panel_questions_show = g_seekWidgetByName(self._root,"Panel_questions_show")
    self.Panel_questions = g_seekWidgetByName(self._root,"Panel_questions")

    self.ListView_myhero = g_seekWidgetByName(self._root,"ListView_myhero")

    self.Panel_stronger_1 = g_seekWidgetByName(self._root,"Panel_stronger_1")
    self.Panel_stronger_2 = g_seekWidgetByName(self._root,"Panel_stronger_2")
    self.ListView_stronger = g_seekWidgetByName(self._root,"ListView_stronger")
    self.Text_name_now = g_seekWidgetByName(self._root,"Text_name_now")
    self.Text_now_score = g_seekWidgetByName(self._root,"Text_now_score")
    self.LoadingBar_now_score = g_seekWidgetByName(self._root,"LoadingBar_now_score")
    self.Text_now_score_text = g_seekWidgetByName(self._root,"Text_now_score_text")
    self.storngeData = {}
    for i,v in ipairs(g_tabSrc("TAB_Stronger")) do
        self.storngeData[v.Type] = self.storngeData[v.Type] or {}
        table.insert( self.storngeData[v.Type], v )
    end
    self.ListView_show = g_seekWidgetByName(self._root,"ListView_show")
    self.isFirstIn = true
    self.isOpen = false
    self.selectPage = 1

    NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_STRONG_REQ)
    self:changeType({index = 1})

    
end

function UIStronger:changeType(sender)
    
    self.isOpen = false
    self.insertIndex = 0
    self.selectOpenItem = nil
    self:stopAllActions()
    if self.isFirstIn then
        
    else
        if self.selectPage == sender.index then
            return
        end
    end
    self.isFirstIn = false
    self.selectPage = sender.index 
    self.openBtn = nil
    self:updatePageBtns()
    if self.selectPage == 2 then
        self.Panel_stronger_1:show()
        self.Panel_stronger_2:hide()
        g_checkLearnTaskEnd(true)
        self.selectItem = nil
        self:setMyheroStronge()
    else
        self.Panel_stronger_1:hide()
        self.Panel_stronger_2:show()
        self:setOtherUI()
    end         
end

function UIStronger:setOtherUI()
    self.ListView_show:removeAllChildren()
    if self.selectPage == 1 then
        self:lineupPanel()    
    elseif self.selectPage == 3 then
        self:resourcesPanel()
    elseif self.selectPage == 4 then
        self:questionPanel()
    end
end

function UIStronger:setMyheroStronge()
    -- body
    self.ListView_myhero:removeAllChildren()
    local heroItem = {}
    local line = g_player.lineups[1][1]
    local hero = {}
    for i,v in ipairs(line.heroid) do
        if v~=0 then
            local data = HeroCache.getHeroInfo(v)
            table.insert( hero,data )
        end
    end
    table.sort(hero,function ( a,b )
        return g_sort_table_max(a,b,{"star","fight","configid"})
    end  )
    if line.relieferid > 0 then
        table.insert( hero,HeroCache.getHeroInfo(line.relieferid) )
    end
    for i,v in ipairs(hero) do
        -- if v~=0 then
            local hero = self.Panel_hero_select:clone()
            hero.index = i
            local Image_select = g_seekWidgetByName(hero,"Image_select"):hide()
            local Panel_hero = g_seekWidgetByName(hero,"Panel_hero")
            UIBase:addTouchEventListenerWithType(hero,handler(self,self.selectHero))
            -- local item = HeroCache.getHeroInfo(v)
            Panel_hero.data = v
            hero.data = v
            table.insert( heroItem,hero )
            local nitem 
            if v.id == line.relieferid then
                nitem = G_ItemAll:icon({configid = v.configid,netData = v,reliefer = true})
            else
                nitem = G_ItemAll:icon({configid = v.configid,netData = v})
            end
            Panel_hero:addChild(nitem)
            self.ListView_myhero:pushBackCustomItem(hero)
        -- end
    end
    g_seekWidgetByName(heroItem[1],"Image_select"):show()
    self:selectHero(heroItem[1])
end

function UIStronger:selectHero(sender)
    g_seekWidgetByName(sender,"Image_select"):show()
    if self.selectItem then
        g_seekWidgetByName(self.selectItem,"Image_select"):hide()
    end
    self.selectItem = sender
    local data = sender.data
    local heroData = {}
    for i,v in ipairs(self.heroScore) do
        if v.configid == data.configid then
            heroData = v
        end 
    end
    self.Text_name_now:setString(string.format( g_getStrById(1253), g_tab("TAB_Hero",data.configid,"s_Name")) )
    self.Text_now_score:setString(heroData.myScore.."/"..heroData.otherScore)
    self.LoadingBar_now_score:setPercent(heroData.myScore/heroData.otherScore*100)
    self.ListView_stronger:removeAllChildren()
    for i,v in ipairs(self.storngeData) do
        local item = self.Panel_stronger_show:clone()
        local data = v[1]
        local Image_sys = g_seekWidgetByName(item,"Image_sys")
        local Text_name = g_seekWidgetByName(item,"Text_name")
        local Text_power = g_seekWidgetByName(item,"Text_power")
        local Text_score_title = g_seekWidgetByName(item,"Text_score_title")
        local Text_score = g_seekWidgetByName(item,"Text_score")
        local LoadingBar_score = g_seekWidgetByName(item,"LoadingBar_score")
        local Button_go = g_seekWidgetByName(item,"Button_go",handler(self,self.goToHero))
        Button_go.data = data
        
        Text_score:setString(heroData.hero_score[i].."/"..heroData.max_score[i])
        if heroData.hero_score[i] == 0 then
            LoadingBar_score:setPercent(0)
        end
        if heroData.hero_score[i] ~= 0 and heroData.max_score[i] == 0 then
            LoadingBar_score:setPercent(100)
        end
        if heroData.hero_score[i] ~= 0 and heroData.max_score[i] ~= 0 then
            LoadingBar_score:setPercent(heroData.hero_score[i]/heroData.max_score[i] *100)
        end
        g_loadTextureByCode(Image_sys,"res/icon/Stronger/stronger_"..data.Icon..".png",self)
        Text_name:setString(data.s_Name)
        Text_power:setString(data.s_Des)

        if g_player.lv >= data.OpenLv then
            self.ListView_stronger:pushBackCustomItem(item)
        end
    end
end

function UIStronger:goToHero(sender)
    -- dump(self.selectItem.data)
    local heroData = self.selectItem.data
    if sender.data.SourceId == 16 then
        local line = g_player.lineups[1][1]
        local datas = table.clone(HeroCache.heroInfo)
        for i,v in ipairs(datas) do
            if table.indexOf(line.heroid,v.id) then
                v.isLine = 1
            else
                v.isLine = 0	
            end
        end
        table.sort( datas, function (a,b)
            return g_sort_table_max(a,b,{"isLine","Star","fight"})
        end )
        -- if  g_manager:find("UIGuildTask") and heroData.lv >=30 then
        --     for i,v in ipairs(datas) do
        --         if v.lv < 30 then
        --             heroData = v
        --             break
        --         end
        --     end
        -- end
        self.allDatas = datas
        -- g_manager:find("UIMainHome"):setBtnStage("Button_btn_func7")
        for i,v in ipairs(g_manager:find("UIMainHome").btnFuncs) do
            if v:getName() == "Button_btn_func7"  then
                g_manager:find("UIMainHome"):touchBtnFunc(v)
                break
            end
        end
        g_openDlgWithName("UIMyHero",DlgManager._ui,{allDatas = datas,heroData = heroData,selectRaceType = 6 })
    else
        g_openUIBySouceType(sender.data.SourceId)
    end
    
    -- self:close()
end

function UIStronger:lineupPanel()
    local data = g_tabSrc("TAB_StrongerHero")
    for i,v in ipairs(data) do
        -- self:delayFunc(function (  )
        --     local item = self.Panel_hero_show:clone()
        --     item.index = i
        --     item.data = v
            
        --     self:drawHeroItem(item)
        -- end,0.*(i-1))
        -- g_delayTrigger(0.1*(i-1),function ( ... )
            local item = self.Panel_hero_show:clone()
            item.index = i
            item.data = v
            
            self:drawHeroItem(item)
        -- end)
    end
    -- g_createListViewItem(self, self.ListView_show, 1, data, self.Panel_hero_show, handler(self,self.drawHeroItem), #data)
end

function UIStronger:drawHeroItem(item)
    local data = item.data
    local Text_hero_group = g_seekWidgetByName(item,"Text_hero_group")
    local ListView_group = g_seekWidgetByName(item,"ListView_group")
    local Button_look = g_seekWidgetByName(item,"Button_look",handler(self,self.lookLine))
    local Image_unfurl = g_seekWidgetByName(item,"Image_unfurl"):hide()
    Button_look.data = data
    Button_look.index = item.index
    Text_hero_group:setString(data.s_Name)
    if GAME_NAME == "xiyou" then
        Button_look:setRotation(270)
    end

    local function actionfunction()
        local scale1 = cc.ScaleTo:create(0.15,1.05)
        local scale2 = cc.ScaleTo:create(0.1,1)
        local itemAction = cc.Sequence:create(scale1,scale2)
        return itemAction
    end 
    for i,v in ipairs(data.u_TeamHero) do
        -- self:delayFunc(function (  ) 
            local hero = self.Panel_hero_select:clone()
            local Image_select = g_seekWidgetByName(hero,"Image_select"):hide()
            local Panel_hero = g_seekWidgetByName(hero,"Panel_hero",handler(self,self.showHeroAtt))
            Panel_hero.configid = v[1]
            Panel_hero.star = v[2]
            local heroData = {}
            heroData.configid = v[1]
            
            heroData.star = v[2]
            local nitem = G_ItemAll:icon({configid = v[1],netData = heroData})
            Panel_hero:addChild(nitem)
            ListView_group:pushBackCustomItem(hero)
            -- hero:setScale(0.2)
    
            -- hero:runAction(actionfunction())
        -- end,0.1*(i-1))
    end
    -- item:setScale(0.2)
    
    -- item:runAction(actionfunction())
    self.ListView_show:pushBackCustomItem(item)
end

function UIStronger:lookLine(sender)
    if GAME_NAME == "xiyou" then
        for i,v in ipairs(self.ListView_show:getItems()) do
            local Button_look = g_seekWidgetByName(v,"Button_look")
            if Button_look then
                Button_look:setRotation(270)
            end
        end
        sender:setRotation(90)
    end
    if not self.isOpen then
        self.insertIndex = sender.index
        local node = self.Panel_analysis:clone()
        local Text_core_hero = g_seekWidgetByName(node,"Text_core_hero")
        local Text_chat_info_content1 , calWidth = g_createRichLabelByCopy(Text_core_hero,sender.data.s_Des1)
        local width = math.min(Text_core_hero:getContentSize().width,calWidth + 20)
        Text_chat_info_content1:setContentSize(width,0)
        Text_chat_info_content1:ignoreContentAdaptWithSize(false)
        Text_chat_info_content1:formatText()
        local Text_lineup = g_seekWidgetByName(node,"Text_lineup")
        -- Text_lineup:setString(sender.data.s_Des2)
        local Text_chat_info_content , calWidth = g_createRichLabelByCopy(Text_lineup,sender.data.s_Des2)
        local width = math.min(Text_lineup:getContentSize().width,calWidth + 20)
        Text_chat_info_content:setContentSize(width,0)
        Text_chat_info_content:ignoreContentAdaptWithSize(false)
        Text_chat_info_content:formatText()
        self.index = sender.index
        self.isOpen = true
        self:updateInsertItem(self.ListView_show,node)
    else
        self:removeItem(self.ListView_show)
        if sender.index ~= self.insertIndex then
            self.insertIndex = sender.index
            local node = self.Panel_analysis:clone()
            local Text_core_hero = g_seekWidgetByName(node,"Text_core_hero")
            local Text_chat_info_content1 , calWidth = g_createRichLabelByCopy(Text_core_hero,sender.data.s_Des1)
            local width = math.min(Text_core_hero:getContentSize().width,calWidth + 20)
            Text_chat_info_content1:setContentSize(width,0)
            Text_chat_info_content1:ignoreContentAdaptWithSize(false)
            Text_chat_info_content1:formatText()
            local Text_lineup = g_seekWidgetByName(node,"Text_lineup")
            -- Text_lineup:setString(sender.data.s_Des2)
            local Text_chat_info_content , calWidth = g_createRichLabelByCopy(Text_lineup,sender.data.s_Des2)
            local width = math.min(Text_lineup:getContentSize().width,calWidth + 20)
            Text_chat_info_content:setContentSize(width,0)
            Text_chat_info_content:ignoreContentAdaptWithSize(false)
            Text_chat_info_content:formatText()
            self.index = sender.index
            self.isOpen = true
            self:updateInsertItem(self.ListView_show,node)
        end
        
    end
    -- self.ListView_show:jumpToPercentVertical(self.insertIndex+1/(#g_tabSrc("TAB_StrongerHero") + 1)*100)

    if self.selectOpenItem  then
        g_seekWidgetByName(self.selectOpenItem,"Image_unfurl"):hide()
    end
    if self.selectOpenItem == self.ListView_show:getItems()[sender.index] then
        g_seekWidgetByName(self.selectOpenItem,"Image_unfurl"):hide()
        self.selectOpenItem = nil

        if GAME_NAME == "xiyou" then
            sender:setRotation(270)
        end
    else
        print("self.insertIndex",self.insertIndex)
        if self.insertIndex ~= 0   then
            self.selectOpenItem = self.ListView_show:getItems()[sender.index]
            g_seekWidgetByName(self.selectOpenItem,"Image_unfurl"):show()    
       
        end
        
    end
end

function UIStronger:updateInsertItem(listview,item)
    
    print(self.insertIndex,"_________")
    listview:insertCustomItem(item,self.insertIndex)
    -- listview:refreshView()
    -- self.ListView_show.posY = self.ListView_show:getInnerContainer():getPositionY()
    -- for i,v in ipairs(self.ListView_show:getItems()) do
    --     if i>self.insertIndex+1 then
    --         v:setPositionY(v:getPositionY() -item:getContentSize().height )
    --     end
    -- end
    if self.selectPage == 1 then
       
        if self.insertIndex >4 then
            self.ListView_show:jumpToPercentVertical(((self.insertIndex)/(#g_tabSrc("TAB_StrongerHero")))*100)    
        end
    else
       
        if self.insertIndex >4 then
            self.ListView_show:jumpToPercentVertical(((self.insertIndex)/(#g_tabSrc("TAB_StrongerIntroduction")))*100)    
        end
    end
   
    

    -- local posY = self.ListView_show:getInnerContainer():setPositionY(self.ListView_show:getInnerContainer():getPositionY() - item:getContentSize().height/2)

    -- self.ListView_show:jumpToItem(self.insertIndex,cc.p(0.5,0.5),cc.p(item:getAnchorPoint()))
end
function UIStronger:removeItem(listview)
    local item = self.ListView_show:getItems()[self.insertIndex]
    listview:removeItem(self.insertIndex)
    -- listview:refreshView()
    self.isOpen = false
    
    if self.insertIndex >4 then
        self.ListView_show:jumpToPercentVertical(((self.insertIndex+1)/(#g_tabSrc("TAB_StrongerHero")))*100)
    end    
    -- self.ListView_show:jumpToItem(self.insertIndex,cc.p(0.5,0.5),cc.p(item:getAnchorPoint()))
    -- local posY = self.ListView_show:getInnerContainer():setPositionY(self.ListView_show:getInnerContainer():getPositionY() + item:getContentSize().height )
end
function UIStronger:showHeroAtt(sender)
    local data = {}
    for i,v in ipairs(g_tabSrc("TAB_StarModel")) do
        if sender.configid == v.HeroId and sender.star == v.Star then
            data = v
            data.StarID =v.HeroId
            data.StarLevel =v.Star-1
            break
        end
    end
    g_openDlgWithName("UIHeroMessage",nil,{heroData = data})
end

function UIStronger:resourcesPanel()
    local data = g_tabSrc("TAB_StrongerItem")
    for i,v in ipairs(data) do
        self:delayFunc(function (  )
            local item = self.Panel_resources_show:clone()
            item.index = i
            item.data = v
            self:drawResItem(item)
        end,0.1*(i-1))
        
    end
end

function UIStronger:drawResItem(item)
    local data = item.data
    local function actionfunction()
        local scale1 = cc.ScaleTo:create(0.15,1.05)
        local scale2 = cc.ScaleTo:create(0.1,1)
        local itemAction = cc.Sequence:create(scale1,scale2)
        return itemAction
    end 
    local Text_item_name = g_seekWidgetByName(item,"Text_item_name")
    local Text_item_tips = g_seekWidgetByName(item,"Text_item_tips")
    local Button_unfurl = g_seekWidgetByName(item,"Button_unfurl",handler(self,self.showRes))
    g_seekWidgetByName(item,"Image_unfurl"):hide()
    Button_unfurl.data = data
    Button_unfurl.index = item.index
    local Panel_item = g_seekWidgetByName(item,"Panel_item")
    local Image_item_icon = g_seekWidgetByName(item,"Image_item_icon")
    g_loadTextureByCode(Image_item_icon,"res/icon/Item/item_"..data.Icon..".png",self)
    Text_item_name:setString(data.s_Name)
    Text_item_tips:setString(data.s_Des)
    if GAME_NAME == "xiyou" then
        Button_unfurl:setRotation(270)
    end
    -- item:setScale(0.2)
    
    -- item:runAction(actionfunction())
    self.ListView_show:pushBackCustomItem(item)
end

function UIStronger:showRes(sender)
    -- print("self.isOpen========",self.isOpen)
    -- g_seekWidgetByName(sender,"Text_unfurl"):setString(g_getStrById(1259))

    if GAME_NAME == "xiyou" then
        for i,v in ipairs(self.ListView_show:getItems()) do
            local Button_unfurl = g_seekWidgetByName(v,"Button_unfurl")
            if Button_unfurl then
                Button_unfurl:setRotation(270)
            end
        end
        sender:setRotation(90)
    end

    if not self.isOpen then
        for i,v in ipairs(sender.data.u_Sourceid) do
            local item = self.Panel_resources_go:clone()
            local Image_item_type_icon = g_seekWidgetByName(item,"Image_item_type_icon")
            g_loadTextureByCode(Image_item_type_icon,"res/icon/Item/item_"..sender.data.Icon..".png",self)
            local Text_item_type_name = g_seekWidgetByName(item,"Text_item_type_name")
            local source = g_tab("TAB_Source",v)
            Text_item_type_name:setString(source.s_Name)
            local Text__item_type_des = g_seekWidgetByName(item,"Text__item_type_des")
            Text__item_type_des:setString(source.s_Describe)
            local Button_goto = g_seekWidgetByName(item,"Button_goto",handler(self,self.goTo))
            Button_goto.data = source
            item.data = v
            item.index = i
            item.isCanRemove = true
            self.openBtn = sender
            self.insertIndex = sender.index
            self.isOpen = true
            -- g_seekWidgetByName(sender,"Text_unfurl"):setString(g_getStrById(1259))
            self:updateInsertItem(self.ListView_show,item)
        end
        
    else
        self:removeItems(self.ListView_show)
        self.openBtn = nil
        -- g_seekWidgetByName(sender,"Text_unfurl"):setString(g_getStrById(1258))
        if sender.index ~= self.insertIndex then
            for i,v in ipairs(sender.data.u_Sourceid) do
                local item = self.Panel_resources_go:clone()
                local Image_item_type_icon = g_seekWidgetByName(item,"Image_item_type_icon")
                g_loadTextureByCode(Image_item_type_icon,"res/icon/Item/item_"..sender.data.Icon..".png",self)
                local Text_item_type_name = g_seekWidgetByName(item,"Text_item_type_name")
                local source = g_tab("TAB_Source",v)
                -- dump(source)
                Text_item_type_name:setString(source.s_Name)
                local Text__item_type_des = g_seekWidgetByName(item,"Text__item_type_des")
                Text__item_type_des:setString(source.s_Describe)
                local Button_goto = g_seekWidgetByName(item,"Button_goto",handler(self,self.goTo))
                Button_goto.data = v
                item.data = v
                item.index = i
                self.isOpen = true
                -- self.openBtn = sender
                -- g_seekWidgetByName(sender,"Text_unfurl"):setString(g_getStrById(1259))
                item.isCanRemove = true
                self.insertIndex = sender.index
                self:updateInsertItem(self.ListView_show,item)
            end 
        end
        
    end
    -- if self.openBtn then
        -- g_seekWidgetByName(sender,"Text_unfurl"):setString(g_getStrById(1259))
    -- else
    --     g_seekWidgetByName(sender,"Text_unfurl"):setString(g_getStrById(1258))    
    -- end
    self.openBtn = sender
    if self.selectOpenItem  then
        g_seekWidgetByName(self.selectOpenItem,"Image_unfurl"):hide()
        g_seekWidgetByName(self.selectOpenItem,"Text_unfurl"):setString(g_getStrById(1258))
    end
    if self.selectOpenItem == self.ListView_show:getItems()[sender.index] then
        g_seekWidgetByName(self.selectOpenItem,"Image_unfurl"):hide()
        g_seekWidgetByName(self.selectOpenItem,"Text_unfurl"):setString(g_getStrById(1258))
        self.selectOpenItem = nil
        if GAME_NAME == "xiyou" then
            sender:setRotation(270)
        end
    else
        print("self.insertIndex",self.insertIndex)
        if self.insertIndex ~= 0   then
            self.selectOpenItem = self.ListView_show:getItems()[sender.index]
            g_seekWidgetByName(self.selectOpenItem,"Image_unfurl"):show()    
            g_seekWidgetByName(self.selectOpenItem,"Text_unfurl"):setString(g_getStrById(1259))
        end
        
    end
end

function UIStronger:goTo(sender)
    -- dump(sender.data)
    if self.selectPage == 3 then
        local data = sender.data
        self:closeUI()
        g_openUIBySouceType(data)
        return 
    end
    local data = sender.data
    -- dump(data)
    self:closeUI()
    g_openUIBySouceType(data.SourceId)
end

function UIStronger:updateInsertItems(listview,item)
    
    print(self.insertIndex,"_________")
    listview:insertCustomItem(item,self.insertIndex)
    
    if self.insertIndex >4 then
        self.ListView_show:jumpToPercentVertical(((self.insertIndex -2)/(#g_tabSrc("TAB_StrongerItem")-2))*100)
    end    
    
    


end
function UIStronger:removeItems(listview)
    
    local removeItem = {}
    for i,v in ipairs(listview:getChildren()) do
        if v.isCanRemove then
            table.insert( removeItem, v)
        end
    end
    for i,v in ipairs(removeItem) do
        -- v:removeFromParent()
        listview:removeItem(self.insertIndex)

    end
    -- listview:refreshView()
    self.isOpen = false
    if self.insertIndex >4 then
        self.ListView_show:jumpToPercentVertical(((self.insertIndex-1)/(#g_tabSrc("TAB_StrongerItem")))*100)
    end
    -- self.ListView_show:jumpToItem(self.insertIndex,cc.p(0.5,0.5),cc.p(listview:getItems()[self.insertIndex]:getAnchorPoint()))
end
function UIStronger:questionPanel()
    local data = g_tabSrc("TAB_StrongerIntroduction")
    for i,v in ipairs(data) do
        local item = self.Panel_questions_show:clone()
        item.index = i
        item.data = v
        self:drawQuestionItem(item)
    end
end

function UIStronger:drawQuestionItem(item)
    local data = item.data
    local Text_questions_name = g_seekWidgetByName(item,"Text_questions_name")
    Text_questions_name:setString(data.s_Name)
    local Button_lookfor = g_seekWidgetByName(item,"Button_lookfor",handler(self,self.lookQuestions))
    Button_lookfor.index = item.index
    Button_lookfor.data = data.u_Des
    g_seekWidgetByName(item,"Image_unfurl"):hide()
    self.ListView_show:pushBackCustomItem(item)
end

function UIStronger:lookQuestions(sender)
        
    -- g_seekWidgetByName(self.openBtn,"Text_lookfor"):setString(g_getStrById(1259))
    if not self.isOpen then

            local item = self.Panel_questions:clone()
            local Text_questions = g_seekWidgetByName(item,"Text_questions")
            local Image_69 = g_seekWidgetByName(item,"Image_69")
            local ListView_quest = g_seekWidgetByName(item,"ListView_quest")
            local line = 0
            local height = 0
            for i,v in ipairs(sender.data) do
                local text = Text_questions:clone()
                
                local Text_chat_info_content , calWidth =  g_createRichLabelByCopy(text,v[1],nil,nil,text:getFontSize()+10)
                local width = math.min(ListView_quest:getContentSize().width,calWidth )
                print("=================1",Text_chat_info_content:getContentSize().height)
                Text_chat_info_content:setContentSize(width,0)
                Text_chat_info_content:ignoreContentAdaptWithSize(false)
                Text_chat_info_content:formatText()
                print("=================2",Text_chat_info_content:getContentSize().height)

                local width2 = g_getWigthForFont(Text_chat_info_content:getString(),18)
                -- print(Text_chat_info_content:getString())
                local widthNum = math.ceil(width2/ListView_quest:getContentSize().width)
                -- if widthNum > 1 then
                --     line = line + widthNum 
                -- end
                height = height + Text_chat_info_content:getContentSize().height + 2
                ListView_quest:pushBackCustomItem(Text_chat_info_content)
            end
            -- print(line)
            -- print("=================")
            local widthNum  = #sender.data + line
            -- dump(widthNum)
            if widthNum <=1 then
            else
                -- local height = (Text_questions:getContentSize().height)*(widthNum)
               
                item:setContentSize(item:getContentSize().width,height)
                
                Image_69:setContentSize(Image_69:getContentSize().width,height+15)
                Image_69:setPositionY(height)
                ListView_quest:setContentSize(ListView_quest:getContentSize().width,height)
                ListView_quest:setPositionY(height-10)
            end
            
            self.insertIndex = sender.index
            self.index = sender.index
            self.isOpen = true
            -- g_seekWidgetByName(self.openBtn,"Text_lookfor"):setString(g_getStrById(365))
            -- self:delayFunc(function ( ... )
                self:updateInsertItem(self.ListView_show,item)
            -- end,0.05)
        
    else
        self:removeItem(self.ListView_show)
        -- self.openBtn = nil
        -- g_seekWidgetByName(sender,"Text_lookfor"):setString(g_getStrById(1259))
        if sender.index ~= self.insertIndex then
            local item = self.Panel_questions:clone()
            local Text_questions = g_seekWidgetByName(item,"Text_questions")
            local Image_69 = g_seekWidgetByName(item,"Image_69")
            local ListView_quest = g_seekWidgetByName(item,"ListView_quest")
            local line = 0
            local height = 0
            for i,v in ipairs(sender.data) do
                local text = Text_questions:clone()
                local Text_chat_info_content , calWidth = g_createRichLabelByCopy(text,v[1],nil,nil,text:getFontSize()+10)
                 local width = math.min(ListView_quest:getContentSize().width,calWidth )
            
                Text_chat_info_content:setContentSize(width,0)
                Text_chat_info_content:ignoreContentAdaptWithSize(false)
                Text_chat_info_content:formatText()
                local width2 = g_getWigthForFont(Text_chat_info_content:getString(),18)
            
                local widthNum = math.ceil(width2/ListView_quest:getContentSize().width)
                height = height + Text_chat_info_content:getContentSize().height + 2
                ListView_quest:pushBackCustomItem(Text_chat_info_content)
            end
           
            local widthNum  = #sender.data + line
            if widthNum <=1 then
            else
                -- local height = Text_questions:getContentSize().height*(widthNum)
                item:setContentSize(item:getContentSize().width,height)
                Image_69:setContentSize(Image_69:getContentSize().width,height+15)
                Image_69:setPositionY(height )
                ListView_quest:setContentSize(ListView_quest:getContentSize().width,height)
                ListView_quest:setPositionY(height-10 )
            end
           
            self.insertIndex = sender.index
            self.isOpen = true
            self.openBtn = sender
            -- g_seekWidgetByName(self.openBtn,"Text_lookfor"):setString(g_getStrById(365))
            self:updateInsertItem(self.ListView_show,item)

        end   
    end
    -- g_seekWidgetByName(sender,"Text_lookfor"):setString(g_getStrById(1259))
    -- if self.openBtn  then
    --     g_seekWidgetByName(self.openBtn,"Text_lookfor"):setString(g_getStrById(365))
    -- end
    self.openBtn = sender
    if self.selectOpenItem  then
        g_seekWidgetByName(self.selectOpenItem,"Image_unfurl"):hide()
        g_seekWidgetByName(self.selectOpenItem,"Text_lookfor"):setString(g_getStrById(365))
    end
    if self.selectOpenItem == self.ListView_show:getItems()[sender.index] then
        g_seekWidgetByName(self.selectOpenItem,"Image_unfurl"):hide()
        g_seekWidgetByName(self.selectOpenItem,"Text_lookfor"):setString(g_getStrById(365))
        self.selectOpenItem = nil
    else
        print("self.insertIndex",self.insertIndex)
        if self.insertIndex ~= 0   then
            self.selectOpenItem = self.ListView_show:getItems()[sender.index]
            g_seekWidgetByName(self.selectOpenItem,"Image_unfurl"):show()    
            g_seekWidgetByName(self.selectOpenItem,"Text_lookfor"):setString(g_getStrById(1259))
        end
        
    end
end

function UIStronger:updatePageBtns()
	for i,v in ipairs(self.btns) do
		if i == self.selectPage then
            v:setBright(false)
            g_seekWidgetByName(v,"Text_btn"):setColor(cc.c3b(113,49,11 ))
            if GAME_NAME == "xiyou" then
                g_seekWidgetByName(v,"Text_btn"):setPositionY(55)
            end
		else
            v:setBright(true)
            g_seekWidgetByName(v,"Text_btn"):setColor(cc.c3b(242,226,176 ))
            if GAME_NAME == "xiyou" then
                g_seekWidgetByName(v,"Text_btn"):setPositionY(63)
            end
		end
	end
end

function UIStronger:onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_PLAYER_STRONG_RESP then
        if reader.returncode == 0 then
            -- printLog(reader)
            self.heroScore = {}
            for i,v in ipairs(reader.strong) do
                local data = {}
                -- self.heroScore[v.configid] = self.heroScore[v.configid] or {}
                data.configid = v.configid
                data.myScore = 0
                data.otherScore = 0
                data.max_score = {}
                data.hero_score = {}
                for k,p in ipairs( v.max_score) do
                    table.insert( data.max_score, p )
                    data.otherScore = data.otherScore + p
                end
                
                for k,p in ipairs(v.hero_score) do
                    table.insert( data.hero_score, p )
                    data.myScore = data.myScore + p
                end
               
                table.insert( self.heroScore,data )
            end
            if reader.reliefer and reader.reliefer.configid > 0 then
                local data = {}
                local v = reader.reliefer
                -- self.heroScore[v.configid] = self.heroScore[v.configid] or {}
                data.configid = v.configid
                data.myScore = 0
                data.otherScore = 0
                data.max_score = {}
                data.hero_score = {}
                for k,p in ipairs( v.max_score) do
                    table.insert( data.max_score, p )
                    data.otherScore = data.otherScore + p
                end
                
                for k,p in ipairs(v.hero_score) do
                    table.insert( data.hero_score, p )
                    data.myScore = data.myScore + p
                end
               
                table.insert( self.heroScore,data )
            end
            -- dump(self.heroScore)
        end
    end
end

function UIStronger:closeUI()
    self:releaseChildren()
    self:close()
end

function UIStronger:releaseChildren()
    self:stopAllActions()
    if self.ListView_myhero then
        self.ListView_myhero:stopAllActions()
        self.ListView_myhero:removeAllChildren(false)
    end
    if self.ListView_stronger then
        self.ListView_stronger:stopAllActions()
        self.ListView_stronger:removeAllChildren(false)
    end
    if self.ListView_show then
        self.ListView_show:stopAllActions()
        self.ListView_show:removeAllChildren(false)
    end
end

return UIStronger