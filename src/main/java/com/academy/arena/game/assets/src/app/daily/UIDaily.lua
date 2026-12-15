local UIDaily = class("UIDaily",UIBase)

function UIDaily:onInit()
    self.csbPath = "res/ccs/UIDaily.csb"
    self:createNode()
    self.Button_back = g_seekWidgetByName(self._root,"Button_back",handler(self,self.closeUI))
    self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.closeUI))
    self.selectPage = self._args.selectPage or 1
    self.btns = {}
    for i=1,4 do
        local btn = g_seekWidgetByName(self._root,"Button_daily_"..i,handler(self,self.changeType),nil,1.0)
        btn.index = i
        table.insert( self.btns,btn )
    end
    self.title = {
        1312,1588,1589,1590
    }
    self.parNum = 0
    self.Panel_daily = g_seekWidgetByName(self._root,"Panel_daily")
    self.Panel_achievement = g_seekWidgetByName(self._root,"Panel_achievement")
    self.Panel_break = g_seekWidgetByName(self._root,"Panel_break")
    self.Panel_activity = g_seekWidgetByName(self._root,"Panel_activity")
    if g_is_ios_check then
        self.btns[4]:hide()
    end
    self.panels = {
        self.Panel_daily,
        self.Panel_achievement,
        self.Panel_break,
        self.Panel_activity
    }

    self.week = tonumber(os.date("%w",g_now_time()))
    if self.week == 0 then
        self.week = 7
    end
    self.weeks = {
        1332,1333,1334,1335,1336,1337,1338
    }

    self.Panel_daily_box_reaword = g_seekWidgetByName(self._root,"Panel_daily_box_reaword")
    self.Panel_daily_list = g_seekWidgetByName(self._root,"Panel_daily_list")
    self.Panel_achieve_list = g_seekWidgetByName(self._root,"Panel_achieve_list")
    self.Panel_break_list = g_seekWidgetByName(self._root,"Panel_break_list")
    self.Panel_exp = g_seekWidgetByName(self._root,"Panel_exp")
    self.Panel_gods = g_seekWidgetByName(self._root,"Panel_gods")
    self.Panel_list = g_seekWidgetByName(self._root,"Panel_list")
    self.Image_union = g_seekWidgetByName(self._root,"Image_union")
    self.Image_southern = g_seekWidgetByName(self._root,"Image_southern")
    self.Image_league = g_seekWidgetByName(self._root,"Image_league")
    self.Image_alliance = g_seekWidgetByName(self._root,"Image_alliance")

    self:panelDaily()
    self:panelAchievement()
    self:panleBreak()
    self:panelWeek()
    self.isFirstIn = true
    -- self.selectPage = 1
    self:changeType({index = self.selectPage})
    self:addReddot(self.__cname, self.nodes.Button_daily_1, -3, -3, MissionCache.reddotDaily, 1)
    self:addReddot(self.__cname, self.nodes.Button_daily_2, -3, -3, MissionCache.reddotAchievement, 1)
    if g_player.lv < 55  then
        -- g_seekWidgetByName(self._root,"Button_daily_3"):getVirtualRenderer():setState(1)
        -- g_seekWidgetByName(self._root,"Button_daily_4"):getVirtualRenderer():setState(1)
        self.nodes.Button_daily_3:setBright(false)
        self.nodes.Button_daily_4:setBright(false)
        self.nodes.Button_daily_3:loadTextureDisabled("common_108.png",1)
        self.nodes.Button_daily_4:loadTextureDisabled("common_108.png",1)
        self.nodes.Button_daily_3.R_OFF = true
       
    else
        self.nodes.Button_daily_3.R_OFF = nil
    end
    self:addReddot(self.__cname, self.nodes.Button_daily_3, -3, -3, MissionCache.reddotAdvAchievement, 1)
    self:showReddot()
end
function UIDaily:changeType(sender)
    
    
    self:stopAllActions()
    if self.isFirstIn then
        
    else
        if self.selectPage == sender.index then
            return
        end
        if sender.index == 3 or sender.index == 4 then
            if g_player.lv < 55  then
                g_showListTips(string.format( g_getStrById(1621),55))
                return
            end
             
        end
    end
    self.isFirstIn = false
    self.selectPage = sender.index 
    self:updatePageBtns()
    for i,v in ipairs(self.panels) do
        if self.selectPage == i then
            v:show()
        else
            v:hide()    
        end
    end
    
    if self.selectPage == 1 then
        self.data = g_tabSrc("TAB_DailyMission")
        self:updateNum()

        self:setDailyList()
        self:drawBox()
    end
    if self.selectPage == 2 then
        self.data = g_tabSrc("TAB_Achievement")
        -- for i,v in ipairs(g_tabSrc("TAB_Achievement")) do
        --     self.data[v.Group] = self.data[v.Group] or {}
        --     table.insert( self.data[v.Group], v )
        -- end
        if g_manager:find("UIWeakGuide") then
            g_checkWeakGuideOver(true)
        end
        self:setAchievementList()
    end

    if self.selectPage == 3 then
        self.data = {}
        -- for i,v in ipairs(g_tabSrc("TAB_AdvAchievement")) do
        --     self.data[v.Group] = self.data[v.Group] or {}
        --     table.insert( self.data[v.Group], v )
        -- end
        -- 
        self.data[1] = {}
        for i,v in ipairs(MissionCache.advanced) do
            -- dump(v)
            local task = g_tab("TAB_AdvAchievement",v.configid)
            -- print("任务id"..v.configid.."不存在")
            if task and g_player.lv >= task.Open then
                task.status = v.status
                task.id = v.configid
                task.progress = v.progress
                self.data[task.Group+1] = self.data[task.Group+1] or {}
                -- if v.Open < g_player.lv then
                    
                -- end
                table.insert( self.data[task.Group+1], task )
                table.insert(self.data[1],task)
            end
           
        end
        -- table.insert( self.data, MissionCache.advanced )
        self:setAdvAchievementTitleList()
        self:updateBreakList()
    end

    if self.selectPage == 4 then
        self.data = {{},{},{},{},{},{},{}}
        self:activeList()
        self:drawWeekPanel()
        -- dump(self.data)
    end
end

function UIDaily:activeList( ... )
    for i,v in ipairs(g_tabSrc("TAB_ActivityCalendar")) do
        
        if v.TimeType == 1  then
            for k,p in ipairs(v.u_Time) do
                -- if i == p then
                    table.insert( self.data[p], i )
                -- end
            end
        else
            for k,p in ipairs(v.u_Time) do
                -- dump(tonumber(os.date("%w",ArenaCache.starTime)))
                local d = tonumber(os.date("%w",ArenaCache.starTime+p*3600*24 - 1))
                if d==0 then
                    d= 7
                end
                table.insert( self.data[d], i )
            end
        end
    end
end

function UIDaily:drawWeekPanel()
    self.ListView_week:removeAllChildren()
    dump(self.data)
    for i,v in ipairs(self.data) do
        local time = nil
        if i<self.week then
            time = g_server_time-(self.week-i)*24*3600
        elseif i == self.week then 
            time =g_server_time
        elseif i>self.week then
            time = g_server_time+(i-self.week)*24*3600
        end
        -- 
        local panelItem = self.Panel_list:clone()
        local Image_select = g_seekWidgetByName(panelItem,"Image_select"):hide()
        
        local Text_one = g_seekWidgetByName(panelItem,"Text_one")
        if FAXINGNAME == 'moya' and g_language == 'en' then
             Text_one:setString( os.date("%m",time)..'/'.. os.date("%d",time))
        else
            Text_one:setString( os.date("%m",time)..g_getStrById(1041).. os.date("%d",time)..g_getStrById(1042))
        end
        local Text_two = g_seekWidgetByName(panelItem,"Text_two")
        Text_two:setString(g_getStrById(self.weeks[i]))
        local ListView_content = g_seekWidgetByName(panelItem,"ListView_content")
        -- local Image_select = g_seekWidgetByName(panelItem,"Image_select")
        -- Image_select:hide()
        if i == self.week  then
            Image_select:show()
            Text_one:setColor(cc.c3b(175,78,0))
            Text_two:setColor(cc.c3b(175,78,0))
        else
            Text_one:setColor(cc.c3b(110,100,88))
            Text_two:setColor(cc.c3b(110,100,88))
        end

        for k,p in ipairs(v) do
            local item
            local name
            if #v == 1 then
                item = self.Image_southern:clone()
                name = g_seekWidgetByName(item,"Text_southern")
            elseif #v == 2 then
                item = self.Image_union:clone()
                name = g_seekWidgetByName(item,"Text_union")

            elseif #v == 3 then
                item = self.Image_league:clone()
                name = g_seekWidgetByName(item,"Text_league")

            elseif #v == 4 then
                item = self.Image_alliance:clone()
                name = g_seekWidgetByName(item,"Text_alliance")
            elseif #v == 5 then
                item = self.Image_alliance:clone()
                name = g_seekWidgetByName(item,"Text_alliance")
            end

            local d = g_tab("TAB_ActivityCalendar",p)
            name:setString(d.s_AcName)
            if i == self.week  then
                name:setColor(cc.c3b(175,78,0))
            else
                name:setColor(cc.c3b(110,100,88))
            end
            item._type = p
            UIBase:addTouchEventListenerWithType(item,handler(self,self.openActivity))
            ListView_content:pushBackCustomItem(item)
        end
        self.ListView_week:pushBackCustomItem(panelItem)
    end
end

function UIDaily:openActivity(sender)
    local _type = sender._type
    g_openDlgWithName("UIDailyDetails",DlgManager._ui,{_type = _type})
end

function UIDaily:setAdvAchievementTitleList()
    self:stopAllActions()
    self.ListView_title:removeAllChildren()
    for i,v in ipairs(self.data) do
        local item = self.Panel_exp:clone()
        item.index = i
        local Image_choice = g_seekWidgetByName(item,"Image_choice")
        local Image_choice_circle = g_seekWidgetByName(item,"Image_choice_circle")
        if GAME_NAME == "xiyou" then
            Image_choice_circle:hide()
        end
        Image_choice:hide()
        local Image_expbg = g_seekWidgetByName(item,"Image_expbg")
        local Text_title = g_seekWidgetByName(item,"Text_title")
        Text_title:setString(g_getStrById(self.title[i]))
        local Text_sp_pro = g_seekWidgetByName(item,"Text_sp_pro")
        local LoadingBar_sp_pro = g_seekWidgetByName(item,"LoadingBar_sp_pro")
        local progress = 0
        Image_expbg:loadTexture("ui_daily_"..i..".png",1)
        for i,v in ipairs(v) do
            if v.status == 1 then
                progress = progress + 1
            end
        end
        LoadingBar_sp_pro:setPercent(progress/#v *100)
        Text_sp_pro:setString(g_getBigNumString(progress).."/"..g_getBigNumString(#v))
        item.data = v
        if i == 1 then
            self.selectItem = item
            Image_choice:show()
            if GAME_NAME == "xiyou" then
                Image_choice_circle:show()
            end
        end
        UIBase:addTouchEventListenerWithType(item,handler(self,self.updateBreakList))
        self.ListView_title:pushBackCustomItem(item)
    end
end

function UIDaily:updateBreakList(sender)
    self:stopAllActions()
    local data 
    if sender then
        g_seekWidgetByName(self.selectItem,"Image_choice"):hide()
        g_seekWidgetByName(sender,"Image_choice"):show()
        if GAME_NAME == "xiyou" then
            print("111111111111111111")
            g_seekWidgetByName(self.selectItem,"Image_choice_circle"):hide()
            g_seekWidgetByName(sender,"Image_choice_circle"):show()
            
        end
        self.selectItem = sender
         data = sender.data
       
    else
         data = self.data[1]
    end
    for i,v in ipairs(data) do
        if v.CompareType == 1 then
            if v.progress >= v.Progress and v.status == 0 then
                v.taskSort = 0
            end
            if v.progress < v.Progress then
                v.taskSort = 1
            end
            if v.status == 1 then
                v.taskSort = 10
            end
            -- if v.progress < v.Progress and v.status == 0 then
            --     v.taskSort = 3
            -- end
            
        else
            if v.progress == 0 then
                v.taskSort = 1
            elseif v.progress ~= 0 and  v.progress <= v.Progress and v.status == 0 then
                v.taskSort = 0
            elseif v.progress > v.Progress or v.progress == 0 then --data.progress > data.Progress or data.progress == 0
                v.taskSort = 1
            elseif v.status == 1 then
                v.taskSort = 10
            end
            -- if v.progress > v.Progress and v.status == 0 then
            --     v.taskSort = 3
            -- end
            -- if v.progress < v.Progress and v.status == 0 then
            --     v.taskSort = -1
            -- end
        end
    end
    -- dump(data)
    table.sort( data, function ( a,b )
        return g_sort_table_min(a,b,{"taskSort","Order"})
    end )
    -- self.ListView_break:removeAllChildren()
    -- for i,v in ipairs(data) do
    --     local Panel_join_item = ListCell:create(self.Panel_break_list, v, i, 8, handler(self,self.updateBreakItem))
    --     self.ListView_break:pushBackCustomItem(Panel_join_item)
    -- end
    -- self.ListView_break.posY = self.ListView_break:getInnerContainer():getPositionY() 


    local args = {
        parentUI = self, -- 父节点
        listView = self.ListView_break, -- 列表
        num = 1, --每行多少列
        datas = data, --所有数据
        item = self.Panel_break_list, -- 需要多次创建的控件
        updateFunc = handler(self,self.updateBreakItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
        itemAction = nil, -- 控件效果 有默认的
        parentLayer = nil, -- 默认参数 可以不传
        boder = nil, -- 默认参数 可以不传 会自动计算
        index = nil, -- 默认参数 可以不传 默认从1 开始
        haveAction = nil, -- 是否要动画
        showNum = 7 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
    }
    g_createListViewItemNew(args)


    -- g_createListViewItem(self,self.ListView_break,1,data,self.Panel_break_list,handler(self,self.updateBreakItem),#data)
end

function UIDaily:setAchievementList()
    self:stopAllActions()
    self.ListView_achievement:removeAllChildren()
    local datas = {}
    for i,v in ipairs(MissionCache.achievement) do
        print("======>>>>>>>>>>>>===",v.id)
        local data = g_tab("TAB_Achievement",v.configid)
        if data.CompareType == 1 then
            if v.progress >= data.Progress and v.status == 0 then
                v.taskSort = 0
            elseif v.progress < data.Progress then
                v.taskSort = 1
            elseif v.status == 1 then
                v.taskSort = 2
            end

            if data.Type == 13 and g_player.lv  >= data.u_Param[1] and v.status == 0 then
                v.taskSort = 0
            elseif  data.Type == 13 and g_player.lv  < data.u_Param[1] then
                v.taskSort = 1
            end

            if data.Type == 27 and g_player.fightpower  >= data.u_Param[1] and v.status == 0 then
                v.taskSort = 0
            elseif  data.Type == 27 and g_player.fightpower  < data.u_Param[1] then
                v.taskSort = 1
            end
            -- if v.progress < data.Progress and v.status == 0 then
            --     v.taskSort = 3
            -- end
            -- if v.progress > data.Progress and v.status == 0 then
            --     v.taskSort = -1
            -- end
        else
            -- print("=================================",v.progress)
            if v.progress == 0 then
                v.taskSort = 1
            elseif v.progress <= data.Progress and v.status == 0 then
                v.taskSort = 0
           
            elseif v.progress > data.Progress then
                v.taskSort = 1
            elseif v.status == 1 then
                v.taskSort = 2
            end
            if data.Type == 13 and g_player.lv  >= data.u_Param[1] and v.status == 0 then
                v.taskSort = 0
            elseif  data.Type == 13 and g_player.lv  < data.u_Param[1] then
                v.taskSort = 1
            end

            if data.Type == 27 and g_player.fightpower  >= data.u_Param[1] and v.status == 0 then
                v.taskSort = 0
            elseif  data.Type == 27 and g_player.fightpower  < data.u_Param[1] then
                v.taskSort = 1
            end
            -- if v.progress > data.Progress and v.status == 0 then
            --     v.taskSort = 3
            -- end
            -- if v.progress < data.Progress and v.status == 0 then
            --     v.taskSort = -1
            -- end
        end
        v.Index = data.Index
        v.Order = data.Order
        if data.Open <= g_player.lv then
            table.insert( datas,v )
        end
    end
    -- dump(MissionCache.achievement)
    -- table.sort( MissionCache.achievement, function ( a,b )
    --     return g_sort_table_min(a,b,{"taskSort","configid"})
    -- end )
    table.sort( datas, function ( a,b )
        return g_sort_table_min(a,b,{"taskSort","Order","Index"})
       
    end )
    -- for i,v in ipairs(datas) do
    --     local Panel_join_item = ListCell:create(self.Panel_daily_list, v, i, 8, handler(self,self.updateAchieveItem))
    --     self.ListView_achievement:pushBackCustomItem(Panel_join_item)
    -- end
    -- self.ListView_achievement.posY = self.ListView_achievement:getInnerContainer():getPositionY() 


    local args = {
        parentUI = self, -- 父节点
        listView = self.ListView_achievement, -- 列表
        num = 1, --每行多少列
        datas = datas, --所有数据
        item = self.Panel_daily_list, -- 需要多次创建的控件
        updateFunc = handler(self,self.updateAchieveItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
        itemAction = nil, -- 控件效果 有默认的
        parentLayer = nil, -- 默认参数 可以不传
        boder = nil, -- 默认参数 可以不传 会自动计算
        index = nil, -- 默认参数 可以不传 默认从1 开始
        haveAction = nil, -- 是否要动画
        showNum = 7 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
    }
    g_createListViewItemNew(args)

    -- g_createListViewItem(self,self.ListView_achievement,1,datas,self.Panel_daily_list,handler(self,self.updateAchieveItem),#datas)
end

-- function UIDaily:update( )
--     if self.selectPage == 2 then
--         if self.ListView_achievement then
--             local innerSize = self.ListView_achievement:getInnerContainerSize()
--             local listviewSize = self.ListView_achievement:getContentSize()
--             local direct = self.ListView_achievement:getDirection()
--             local posY = self.ListView_achievement:getInnerContainer():getPositionY()
--             if posY ~= self.ListView_achievement.posY then
--                 for i,item in ipairs(self.ListView_achievement:getItems()) do
--                     local itemSize = item:getContentSize()
--                     local itemPosY = item:getPositionY()
--                     -- aa = bb +cc 
--                     if 0 <= itemPosY + posY + itemSize.height*2 and listviewSize.height + itemSize.height*2 >= itemPosY + posY then
--                         item:reload()
--                     else
--                         item:unload()
--                     end
--                 end
--                 self.ListView_achievement.posY = self.ListView_achievement:getInnerContainer():getPositionY()
--             end
--         end
--     end
	
--     if self.selectPage == 1 then
--         if self.ListView_list then
--             local innerSize = self.ListView_list:getInnerContainerSize()
--             local listviewSize = self.ListView_list:getContentSize()
--             local direct = self.ListView_list:getDirection()
--             local posY = self.ListView_list:getInnerContainer():getPositionY()
--             if posY ~= self.ListView_list.posY then
--                 for i,item in ipairs(self.ListView_list:getItems()) do
--                     local itemSize = item:getContentSize()
--                     local itemPosY = item:getPositionY()
--                     -- aa = bb +cc 
--                     if 0 <= itemPosY + posY + itemSize.height*2 and listviewSize.height + itemSize.height*2 >= itemPosY + posY then
--                         item:reload()
--                     else
--                         item:unload()
--                     end
--                 end
--                 self.ListView_list.posY = self.ListView_list:getInnerContainer():getPositionY()
--             end
--         end
--     end
    
--     if self.selectPage == 3 then
--         if self.ListView_break then
--             local innerSize = self.ListView_break:getInnerContainerSize()
--             local listviewSize = self.ListView_break:getContentSize()
--             local direct = self.ListView_break:getDirection()
--             local posY = self.ListView_break:getInnerContainer():getPositionY()
--             if posY ~= self.ListView_break.posY then
--                 for i,item in ipairs(self.ListView_break:getItems()) do
--                     local itemSize = item:getContentSize()
--                     local itemPosY = item:getPositionY()
--                     -- aa = bb +cc 
--                     if 0 <= itemPosY + posY + itemSize.height*2 and listviewSize.height + itemSize.height*2 >= itemPosY + posY then
--                         item:reload()
--                     else
--                         item:unload()
--                     end
--                 end
--                 self.ListView_break.posY = self.ListView_break:getInnerContainer():getPositionY()
--             end
--         end
--     end
    
-- end

function UIDaily:setDailyList()
    self:stopAllActions()
    self.ListView_list:removeAllChildren()
    local datas = {}
    for i,v in ipairs(MissionCache.daliyTask) do
        local data = self.data[v.configid]
        -- if data.CompareType == 1 then
            if v.progress >= data.Progress and v.status == 0 then
                v.taskSort = 0
            end
            if v.progress < data.Progress then
                v.taskSort = 1
            end
            if v.status == 1 then
                v.taskSort = 2
            end
        -- else
        --     if v.progress <= data.Progress and v.status == 0 then
        --         v.taskSort = 0
        --     end
        --     if v.progress > data.Progress then
        --         v.taskSort = 1
        --     end
        --     if v.status == 1 then
        --         v.taskSort = 2
        --     end    
        -- end
        v.Order = data.Order
        if data.Open <= g_player.lv then
            table.insert( datas,v )
        end
    end
    -- dump(datas)

    table.sort( datas, function ( a,b )
        return g_sort_table_min(a,b,{"taskSort","Order"})
    end )
    -- for i,v in ipairs(datas) do
    --     local Panel_join_item = ListCell:create(self.Panel_daily_list, v, i, 8, handler(self,self.updateDailyItem))
    --     self.ListView_list:pushBackCustomItem(Panel_join_item)
    -- end
    -- self.ListView_list.posY = self.ListView_list:getInnerContainer():getPositionY() 


    local args = {
        parentUI = self, -- 父节点
        listView = self.ListView_list, -- 列表
        num = 1, --每行多少列
        datas = datas, --所有数据
        item = self.Panel_daily_list, -- 需要多次创建的控件
        updateFunc = handler(self,self.updateDailyItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
        itemAction = nil, -- 控件效果 有默认的
        parentLayer = nil, -- 默认参数 可以不传
        boder = nil, -- 默认参数 可以不传 会自动计算
        index = nil, -- 默认参数 可以不传 默认从1 开始
        haveAction = nil, -- 是否要动画
        showNum = 7 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
    }
    g_createListViewItemNew(args)

    -- g_createListViewItem(self,self.ListView_list,1,datas,self.Panel_daily_list,handler(self,self.updateDailyItem),#datas)
end

function UIDaily:updateBreakItem(item)
    local data = item.data
    local taskData = g_tab("TAB_AdvAchievement",data.configid)--self.data[data.configid]
    local Text_mission = g_seekWidgetByName(item,"Text_mission")
    local Text_time = g_seekWidgetByName(item,"Text_time")
    local Text_des = g_seekWidgetByName(item,"Text_des")
    local ListView_20 = g_seekWidgetByName(item,"ListView_20")
    local Image_complete = g_seekWidgetByName(item,"Image_complete")
    local LoadingBar_sp_pro = g_seekWidgetByName(item,"LoadingBar_sp_pro")
    local Text_frequency = g_seekWidgetByName(item,"Text_frequency")
    local Button_go = g_seekWidgetByName(item,"Button_go",handler(self,self.goTo))
    Button_go:hide()
    Button_go.data = data
    local Image_share = g_seekWidgetByName(item,"Image_share",handler(self,self.share))
    Image_share.data = data
    local Button_submit = g_seekWidgetByName(item,"Button_submit",handler(self,self.sunmit))
    Button_submit.data = data
    Text_mission:setString(data.s_Name)
    if FAXINGNAME == "xmt" or FAXINGNAME == "xmt2" or FAXINGNAME == "xmt3" or FAXINGNAME == "xmt4" or FAXINGNAME == "xmt5" or  FAXINGNAME == "moya" or string.find(FAXINGNAME,"moya") then
        g_setLabelScale(Text_mission)
    end
    Text_des:setString(data.s_Des)
    Text_time:hide()
    Image_share:hide()
    Button_submit:hide()
    Image_complete:hide()

    if data.CompareType == 1 then
        LoadingBar_sp_pro:setPercent(data.progress/data.Progress * 100)
        Text_frequency:setString(g_getBigNumString(data.progress).."/"..g_getBigNumString(data.Progress))
        if data.Type == 13 then
            LoadingBar_sp_pro:setPercent(math.min(100, g_player.lv/data.u_Param[1] * 100))
            Text_frequency:setString(g_getBigNumString(g_player.lv).."/"..g_getBigNumString(data.u_Param[1]))
        end

        if data.Type == 27 then
            LoadingBar_sp_pro:setPercent(math.min(100, g_player.fightpower/data.u_Param[1] * 100))
            Text_frequency:setString(g_getBigNumString(g_player.fightpower).."/"..g_getBigNumString(data.u_Param[1]))
        end

        if data.status == 0  and ((data.progress >= data.Progress and data.Type ~= 13 and data.Type ~= 27) or (data.Type == 27 and g_player.fightpower >= data.u_Param[1]) or (data.Type == 13 and g_player.lv >= data.u_Param[1]) )then
            Button_submit:show()
            Image_complete:hide()
            Button_go:hide()
            Image_share:hide()
        end
        if (data.progress < data.Progress and data.Type ~= 13 and data.Type ~= 27) or (data.Type == 27 and g_player.fightpower < data.u_Param[1]) or (data.Type == 13 and g_player.lv < data.u_Param[1]) then
            Button_submit:show()
            Image_complete:hide()
            Button_go:hide()
            Image_share:hide()
            g_gray(Button_submit)
        end
        if data.status == 1 then
            Button_submit:hide()
            Image_complete:show()
            Button_go:hide()
            Image_share:show()
        end
    else
        if data.progress ~= 0 and data.progress <= data.Progress and data.status == 0 then
            Button_submit:show()
            Image_complete:hide()
            Button_go:hide()
            Image_share:hide()
            LoadingBar_sp_pro:setPercent(1/1 * 100)
            Text_frequency:setString(1 .."/".. 1)
        end
        if data.progress > data.Progress or data.progress == 0 then
            Button_submit:show()
            Image_complete:hide()
            Button_go:hide()
            Image_share:hide()
            LoadingBar_sp_pro:setPercent(0/1 * 100)
            Text_frequency:setString(0 .."/".. 1)
            g_gray(Button_submit)
        end
         if data.progress~=0 and data.Type == 13 and data.status == 0 and data.progress <= data.u_Param[1] then
            Button_submit:show()
            Image_complete:hide()
            Button_go:hide()
            Text_frequency:setString(g_player.lv .. "/" .. data.u_Param[1])
            LoadingBar_sp_pro:setPercent(100 * g_player.lv / data.u_Param[1])
        end
        if data.progress~=0 and data.Type == 27 and data.status == 0 and data.progress <= data.u_Param[1] then
            Button_submit:show()
            Image_complete:hide()
            Button_go:hide()
            Text_frequency:setString(g_player.fightpower .. "/" .. data.u_Param[1])
            LoadingBar_sp_pro:setPercent(100 * g_player.fightpower / data.u_Param[1])
        end 
        if data.status == 1 then
            Button_submit:hide()
            Image_complete:show()
            Button_go:hide()
            Image_share:show()
            LoadingBar_sp_pro:setPercent(1/1 * 100)
            Text_frequency:setString(1 .."/".. 1)
        end
        

    end

    if data.Type == 13 and data.status == 1 then
        Text_frequency:setString(g_player.lv .. "/" .. data.u_Param[1])
        LoadingBar_sp_pro:setPercent(100 * g_player.lv / data.u_Param[1])
    elseif data.Type == 27 and data.status == 1 then
        Text_frequency:setString(g_player.fightpower .. "/" .. data.u_Param[1])
        LoadingBar_sp_pro:setPercent(100 * g_player.fightpower / data.u_Param[1])
    end
    
    local  dataValue= {}
    for k,p in ipairs(g_tabSrc("TAB_Drop")) do
        if p.DropID == data.Dropid then
            table.insert( dataValue,p )
        end
    end
    local award = {}
    for i,v in ipairs(dataValue) do
        local data = {}
        data.configid = v.DropItemID
        data.count = v.MinDropNum
        table.insert( award,data )
    end
    for i,v in ipairs(award) do
        local goods = self.Panel_gods:clone()
        local nitem = G_ItemAll:icon({configid = v.configid,netData = v})
        goods:addChild(nitem)
        g_showItemTips( goods,{configid = v.configid})
        ListView_20:pushBackCustomItem(goods)
    end
end

function UIDaily:share(sender)
    local pos = sender:getWorldPosition()
    dump(sender.data)
    local str = string.format( g_getStrById(sender.data.Share),sender.data.s_Name )
    g_openDlgWithName("UIVideoShareTips",DlgManager._tips,{data = str.."|"..sender.data.id,_type = 5,pos = pos})
end

function UIDaily:sunmit(sender)
    local data = sender.data    
    if data.status == 1 then
        return 
    end
    -- dump(data)
    if self.selectPage == 3 then
        local reader = mission_pb.MSG_MISSION_GET_REWARD_REQ()
        reader.configid = data.id
        reader.datatype = self.selectPage
        NetWorkManager.sendMsg(msg_pb.MSGID_MISSION_GET_REWARD_REQ,reader)
    else
        if g_manager:find("UIWeakGuide") then
            g_closeDlgWithName("UIWeakGuide")
        end
        local reader = mission_pb.MSG_MISSION_GET_REWARD_REQ()
        reader.configid = data.configid
        reader.datatype = data.datatype
        NetWorkManager.sendMsg(msg_pb.MSGID_MISSION_GET_REWARD_REQ,reader)
    end
    
end

function UIDaily:goTo(sender)
    local data = sender.data
    -- dump(data)
    g_openUIBySouceType(data.Jumpid)
end

function UIDaily:updateAchieveItem(item)
    local data = item.data
    local taskData = g_tab("TAB_Achievement",data.configid)--self.data[data.configid]
    local Text_mission = g_seekWidgetByName(item,"Text_mission")
    local LoadingBar_sp_pro = g_seekWidgetByName(item,"LoadingBar_sp_pro")
    local Text_frequency = g_seekWidgetByName(item,"Text_frequency")
    local Button_go = g_seekWidgetByName(item,"Button_go",handler(self,self.goTo))
    Button_go.data = taskData
    local Button_submit = g_seekWidgetByName(item,"Button_submit",handler(self,self.sunmit)):hide()
    Button_submit.data = data
    Button_submit:setName("Button_submit_"..item.index)
    local Image_complete = g_seekWidgetByName(item,"Image_complete"):hide()
    local ListView_daily = g_seekWidgetByName(item,"ListView_daily")
    Text_mission:setString(taskData.s_Name)
    if FAXINGNAME == "xmt" or FAXINGNAME == "xmt2" or FAXINGNAME == "xmt3" or FAXINGNAME == "xmt4" or FAXINGNAME == "xmt5" or  FAXINGNAME == "moya" or string.find(FAXINGNAME,"moya")  then
        g_setLabelScale(Text_mission)
    end
    dump(taskData.Type)
    if  taskData.CompareType == 1 then
        LoadingBar_sp_pro:setPercent(data.progress/taskData.Progress * 100)
        Text_frequency:setString(g_getBigNumString(data.progress).."/"..g_getBigNumString(taskData.Progress) )

        if data.progress >= taskData.Progress and data.status == 0 then
            Button_submit:show()
            Image_complete:hide()
            Button_go:hide()
        end
        if data.progress < taskData.Progress then
            Button_submit:hide()
            Image_complete:hide()
            Button_go:show()
        end
        if taskData.Type == 13 then
            Text_frequency:setString(g_player.lv .. "/" .. taskData.u_Param[1])
            LoadingBar_sp_pro:setPercent(100 * g_player.lv / taskData.u_Param[1])
            if g_player.lv < taskData.u_Param[1] then
                Button_submit:hide()
                Image_complete:hide()
                Button_go:show()
                
            else
                Button_submit:show()
                Image_complete:hide()
                Button_go:hide()
            end
        end
        if  taskData.Type == 27 then
            Text_frequency:setString(g_getBigNumString(g_player.fightpower) .. "/" .. g_getBigNumString(taskData.u_Param[1]))
            LoadingBar_sp_pro:setPercent(100 * g_player.fightpower / taskData.u_Param[1])
            if g_player.fightpower < taskData.u_Param[1] then
                Button_submit:hide()
                Image_complete:hide()
                Button_go:show()
            else
                Button_submit:show()
                Image_complete:hide()
                Button_go:hide()
            end
        end

        if data.status == 1 then
            Button_submit:hide()
            Image_complete:show()
            Button_go:hide()
        end
    else
        if data.progress~=0 and  data.progress <= taskData.Progress and data.status == 0 then
            Button_submit:show()
            Image_complete:hide()
            Button_go:hide()
            LoadingBar_sp_pro:setPercent(1/1 * 100)
            Text_frequency:setString(1 .."/".. 1)
        end
        if data.progress~=0 and taskData.Type == 13 and data.status == 0 and data.progress <= taskData.u_Param[1] then
            Button_submit:show()
            Image_complete:hide()
            Button_go:hide()
            Text_frequency:setString(g_player.lv .. "/" .. taskData.u_Param[1])
            LoadingBar_sp_pro:setPercent(100 * g_player.lv / taskData.u_Param[1])
        end
        if data.progress~=0 and taskData.Type == 27 and data.status == 0 and data.progress <= taskData.u_Param[1] then
            Button_submit:show()
            Image_complete:hide()
            Button_go:hide()
            Text_frequency:setString(g_getBigNumString(g_player.fightpower) .. "/" .. g_getBigNumString(taskData.u_Param[1]))
            LoadingBar_sp_pro:setPercent(100 * g_player.fightpower / taskData.u_Param[1])
        end 
        print("chengjiu====================",data.progress,taskData.Progress)
        if data.progress > taskData.Progress or data.progress == 0 then
            Button_submit:hide()
            Image_complete:hide()
            Button_go:show()
            print("chengjiu=====================0")
            LoadingBar_sp_pro:setPercent(0)
            Text_frequency:setString(0 .."/".. 1)
        end
        if data.status == 1 then
            Button_submit:hide()
            Image_complete:show()
            Button_go:hide()
            LoadingBar_sp_pro:setPercent(1/1 * 100)
            Text_frequency:setString(1 .."/".. 1)
        end
    end    

    if taskData.Type == 13 and data.status == 1 then
        Text_frequency:setString(g_player.lv .. "/" .. taskData.u_Param[1])
        LoadingBar_sp_pro:setPercent(100 * g_player.lv / taskData.u_Param[1])
    elseif taskData.Type == 27 and data.status == 1 then
        Text_frequency:setString(g_getBigNumString(g_player.fightpower) .. "/" .. g_getBigNumString(taskData.u_Param[1]))
        LoadingBar_sp_pro:setPercent(100 * g_player.fightpower / taskData.u_Param[1])
    end
    

    local  dataValue= {}
    for k,p in ipairs(g_tabSrc("TAB_Drop")) do
        if p.DropID == taskData.Dropid then
            -- dataValue = p
            -- break
            table.insert( dataValue,p )
        end
    end
    local award = {}
    for i,v in ipairs(dataValue) do
        local data = {}
        data.configid = v.DropItemID
        data.count = v.MinDropNum
        table.insert( award,data )
    end
    for i,v in ipairs(award) do
        local goods = self.Panel_gods:clone()
        local nitem = G_ItemAll:icon({configid = v.configid,netData = v})
        goods:addChild(nitem)
        g_showItemTips( goods,{configid = v.configid})
        ListView_daily:pushBackCustomItem(goods)
    end
end

function UIDaily:drawBox()
    local width = self.LoadingBar_progress:getContentSize().width/100
    self.LoadingBar_progress:removeAllChildren()
    for i,v in ipairs(g_tabSrc("TAB_DailyActive")) do
        local box = self.Panel_daily_box_reaword:clone()
        local Image_box = g_seekWidgetByName(box,"Image_box"):show()
        self.LoadingBar_progress:addChild(box)
        box:setPosition(width*v.Enliven,0)
        local Panel_box_rewora_effect = g_seekWidgetByName(box,"Panel_box_rewora_effect")
        local Text_perce = g_seekWidgetByName(box,"Text_perce")
        Text_perce:setString(v.Enliven)

        local box_pic = 1
        if i == 1 then
            box_pic = 1
        elseif i == 2 or i == 3 then
            box_pic = 2
        else
            box_pic = 3
        end
        
        if g_player.enliven < v.Enliven then --不可领
            g_loadTextureByCode(Image_box, "res/icon/Box/box_"..box_pic..".png",self)
        else --可领取
            if g_isFinishByIndex(g_player.enliven_award, i) then
                g_loadTextureByCode(Image_box, "res/icon/Box/box_open_"..box_pic..".png",self)
            else
                Image_box:hide()
                g_loadTextureByCode(Image_box, "res/icon/Box/box_"..box_pic..".png",self)
                local effect = GameEffect.createEffect(self,4,94, nil, nil, false, false)
                effect:setPosition(cc.p(Panel_box_rewora_effect:getContentSize().width / 2,0))
                effect:setScale(0.75)
                effect:setAnimation(0,"box_"..box_pic,true)
                effect:addTo(Panel_box_rewora_effect)
            end
        end
        UIBase:addTouchEventListenerWithType(box,function ( )
            if not	g_isFinishByIndex(g_player.enliven_award, i) and  g_player.enliven >= v.Enliven then
                self:getRewardFunc(i)
            else
                self:showRewardsFunc(v.Dropid)
            end	
        end)
        -- self:addReddot(self.__cname, box, -16, -11, MissionCache.reddotDailyActive, 1, i)
    end
end

function UIDaily:showRewardsFunc(data)
    local  dataValue= {}
    for k,p in ipairs(g_tabSrc("TAB_Drop")) do
        if p.DropID == data then
            -- dataValue = p
            -- break
            table.insert( dataValue,p )
        end
    end
    local award = {}
    for i,v in ipairs(dataValue) do
        local data = {}
        data.configid = v.DropItemID
        data.count = v.MinDropNum
        table.insert( award,data )
    end
    g_openDlgWithName("UIRewardBox",nil,{award})
end

function UIDaily:getRewardFunc( index )
	local reader = mission_pb.MSG_MISSION_DAY_ENLIVEN_REQ()
    reader.configid = index
    reader.is_auto = 1
    NetWorkManager.sendMsg(msg_pb.MSGID_MISSION_DAY_ENLIVEN_REQ,reader)
end

function UIDaily:updateDailyItem(item)
    local data = item.data
    local taskData = g_tab("TAB_DailyMission",data.configid)--self.data[data.configid]
    local Text_mission = g_seekWidgetByName(item,"Text_mission")
    local LoadingBar_sp_pro = g_seekWidgetByName(item,"LoadingBar_sp_pro")
    local Text_frequency = g_seekWidgetByName(item,"Text_frequency")
    local Button_go = g_seekWidgetByName(item,"Button_go",handler(self,self.goTo))
    Button_go.data = taskData
    local Button_submit = g_seekWidgetByName(item,"Button_submit",handler(self,self.sunmit)):hide()
    Button_submit.data = data
    local Image_complete = g_seekWidgetByName(item,"Image_complete"):hide()
    local ListView_daily = g_seekWidgetByName(item,"ListView_daily")
    Text_mission:setString(taskData.s_Name)
    if FAXINGNAME == "xmt" or FAXINGNAME == "xmt2" or FAXINGNAME == "xmt3" or FAXINGNAME == "xmt4" or FAXINGNAME == "xmt5" or FAXINGNAME == "moya" or string.find(FAXINGNAME,"moya") then
        g_setLabelScale(Text_mission)
    end

    LoadingBar_sp_pro:setPercent(data.progress/taskData.Progress * 100)
    Text_frequency:setString(g_getBigNumString(data.progress) .."/"..g_getBigNumString(taskData.Progress))
    if data.progress >= taskData.Progress and data.status == 0 then
        Button_submit:show()
        Image_complete:hide()
        Button_go:hide()
    end
    if data.progress < taskData.Progress then
        Button_submit:hide()
        Image_complete:hide()
        Button_go:show()
    end
    if data.status == 1 then
        Button_submit:hide()
        Image_complete:show()
        Button_go:hide()
    end

    local  dataValue= {}
    for k,p in ipairs(g_tabSrc("TAB_Drop")) do
        if p.DropID == taskData.Dropid then
            -- dataValue = p
            -- break
            table.insert( dataValue,p )
        end
    end
    local award = {}
    for i,v in ipairs(dataValue) do
        local data = {}
        data.configid = v.DropItemID
        data.count = v.MinDropNum
        table.insert( award,data )
    end
    table.insert(award,{configid = 8013,count = taskData.Enliven})
    for i,v in ipairs(award) do
        local goods = self.Panel_gods:clone()
        local nitem = G_ItemAll:icon({configid = v.configid,netData = v})
        goods:addChild(nitem)
        g_showItemTips( goods,{configid = v.configid})
        ListView_daily:pushBackCustomItem(goods)
    end
end

function UIDaily:panelWeek()
    self.ListView_week = g_seekWidgetByName(self._root,"ListView_week")
end

function UIDaily:panelDaily()
    self.Text_num = g_seekWidgetByName(self._root,"Text_num")
    self.Text_active = g_seekWidgetByName(self._root,"Text_active")
    self.LoadingBar_progress = g_seekWidgetByName(self._root,"LoadingBar_progress")
    self.ListView_list = g_seekWidgetByName(self._root,"ListView_list")
end
function UIDaily:panelAchievement()
    self.ListView_achievement = g_seekWidgetByName(self._root,"ListView_achievement")
end
function UIDaily:panleBreak()
    self.ListView_title = g_seekWidgetByName(self._root,"ListView_title")
    self.ListView_break = g_seekWidgetByName(self._root,"ListView_break")

end
function UIDaily:updateNum( ... )
    self.Text_num:setString(g_player.enliven)
    self.LoadingBar_progress:setPercent(g_player.enliven)
end

function UIDaily:updatePageBtns()
	for i,v in ipairs(self.btns) do
		if i == self.selectPage then
            v:setBright(false)
            g_seekWidgetByName(v,"Text_daily"):setColor(cc.c3b(113,49,11 ))
            if GAME_NAME == "xiyou" then
                g_seekWidgetByName(v,"Text_daily"):setPositionY(55)
            end
        else
            if i >=3 and g_player.lv >= 55 then
           
                v:setBright(true)
                g_seekWidgetByName(v,"Text_daily"):setColor(cc.c3b(242,226,176 ))
            elseif i<= 2 then
                v:setBright(true)
                g_seekWidgetByName(v,"Text_daily"):setColor(cc.c3b(242,226,176 ))
            end
            if GAME_NAME == "xiyou" then
                g_seekWidgetByName(v,"Text_daily"):setPositionY(63)
            end
		end
	end
end

function UIDaily:onMessage( msgId,reader)
    if msgId == msg_pb.MSGID_MISSION_GET_LIST_RESP and reader.returncode == 0 then
        if reader.datatype == 1 then
            if self.selectPage == 1 then
                self:updateNum()
                self:setDailyList()
                self:drawBox()
            end
        end
        if reader.datatype == 2 then
            if self.selectPage == 2 then
                self:setAchievementList()
            end
        end
        if reader.datatype == 3 then
            if self.selectPage == 3 then
                self:setAdvAchievementTitleList()
                self:updateBreakList()
            end
        end
    elseif msgId == msg_pb.MSGID_MISSION_UPDATE_RESP then
        if reader.returncode == 0 then
            if reader.mission.datatype == self.selectPage and self.selectPage ~= 4 then
                self:updateByType(reader)
                if reader.mission.datatype == 1 then
                    self:updateNum()
            
                    self:setDailyList()
                    self:drawBox()
                end
                if reader.mission.datatype == 2 then
                    self:setAchievementList()
                end
                if reader.mission.datatype == 3 then
                    self:setAdvAchievementTitleList()
                    self:updateBreakList()
                end
                -- self:showReddot()
            end
        end
    elseif msgId == msg_pb.MSGID_MISSION_DAY_ENLIVEN_RESP then
        if reader.returncode == 0 then
            g_award(reader)
            self:drawBox()
            -- self:showReddot()
        end
    elseif msgId == msg_pb.MSGID_MISSION_GET_REWARD_RESP then
        if  reader.returncode == 0 then
            g_award(reader)
            if reader.datatype == 1 then
                self:updateNum()
        
                self:setDailyList()
                self:drawBox()
            end
            if reader.datatype == 2 then
                self:setAchievementList()
            end
            if reader.datatype == 3 then
                self.data = {}
                self.data[1] = {}
                for i,v in ipairs(MissionCache.advanced) do
                    local task = g_tab("TAB_AdvAchievement",v.configid)
                    if task then
                        task.status = v.status
                        task.progress = v.progress
                        self.data[task.Group+1] = self.data[task.Group+1] or {}
                        table.insert( self.data[task.Group+1], task )
                        table.insert(self.data[1],task)
                    else
                        print("configid=======",v.configid)    
                    end
                   
                end
                self:setAdvAchievementTitleList()
                self:updateBreakList()
            end
            -- self:showReddot()
        end 
                   
    end
end

function UIDaily:updateByType( reader )
    if reader.mission.datatype == 1 then
        self:updateNum()

        self:setDailyList()
        self:drawBox()
    end
    if reader.mission.datatype == 2 then
        self:setAchievementList()
    end
    if reader.mission.datatype == 3 then
        self:setAdvAchievementTitleList()
        self:updateBreakList()
    end
end

function UIDaily:closeUI()
    
    self:releaseChildren()
    self:close()

end

function UIDaily:releaseChildren()
    if self.ListView_list then
        self.ListView_list:stopAllActions()
        self.ListView_list:removeAllChildren()
    end
    if self.ListView_achievement then
        self.ListView_achievement:stopAllActions()
        self.ListView_achievement:removeAllChildren()
    end
    if self.ListView_break then
        self.ListView_break:stopAllActions()
        self.ListView_break:removeAllChildren()
    end
end

return UIDaily