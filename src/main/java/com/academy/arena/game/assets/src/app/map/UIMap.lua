local UIMap = class("UIMap",UIBase)

function UIMap:onInit()
    self.csbPath = "res/ccs/UIMap.csb"
    self:createNode()
    self.Panel_touch = g_seekWidgetByName(self._root,"Button_back",handler(self,self.closeUI))

    self.nodes.Text_map_title:setString(g_getStrById(1597))

    self.levelData = g_tab("TAB_Level",g_player.levelid)
     if not self.levelData then
        self.levelData= g_tab("TAB_Level",#g_tabSrc('TAB_Level'))
    end
    self.mapTitle = {}
    self.mapLoack = {}
    local num = 8
    if GAME_NAME == "xiyou" then
        num = 15
    end
    for i=1,15 do
        local Panel_maps_now = g_seekWidgetByName(self._root,"Panel_maps_now_"..i)
        local Image_lock = g_seekWidgetByName(self._root,"Image_lock_"..i)
        if Panel_maps_now then
            table.insert( self.mapTitle,Panel_maps_now)
        end
        table.insert(self.mapLoack,Image_lock)
    end

    local effect = GameEffect.createEffect(self,0,g_Modelid(g_player.modelid), nil, nil, false, true)
    effect:setScale(0.3)
    effect:setPosition(cc.p(self.nodes.Panel_hero:getContentSize().width / 2, 0))
    effect:setAnimation(0,"holdon",true)
    effect:addTo(self.nodes.Panel_hero)
-- self._args.needGuide = true
-- self.levelData.ChapterId = 4
    if self._args.needGuide then

        -- g_openDlgWithName("UIGuide",DlgManager._study,{mapGuide = true})
        local Panel_fly = g_seekWidgetByName(self._root,"Panel_fly_"..self.levelData.ChapterId - 1)
        local Panel_fly_2 = g_seekWidgetByName(self._root,"Panel_fly_"..self.levelData.ChapterId)
        local effect_fly = GameEffect.createEffect(self,4,106, nil, nil, false, true)
        effect_fly:setPosition(cc.p(Panel_fly:getContentSize().width / 2, 0))
        effect_fly:setAnimation(0,"animation",true)
        effect_fly:addTo(Panel_fly)

        local x = Panel_fly_2:getPositionX()
        local y = Panel_fly_2:getPositionY()
        print("=========================pos",x,y)

        -- local h = math.abs(y - Panel_fly:getPositionY())
        local w = math.abs(x - Panel_fly:getPositionX())
        -- local c = math.sqrt(h*h + w*w)
        self.nodes.ScrollView_map:jumpToPercentHorizontal(Panel_fly:getPositionX() / self.nodes.Image_map_bg:getContentSize().width * 100)

        local action1 = cc.MoveTo:create(2.4,cc.p(x,y))
        local delay = cc.DelayTime:create(0.3)
        local scale = cc.ScaleTo:create(1,0)
        local endFunc = cc.CallFunc:create(function ()
                    effect_fly:removeFromParent()  
                    self.nodes.ListView_all:show()
                    self.nodes.Panel_hero:show()
                    self.nodes.Button_back:show()
                    g_openDlgWithName("UIMapDes",nil,{mapId = self.levelData.ChapterId,needGuide = self._args.needGuide})
                end)
        local seq = cc.Sequence:create(action1,delay,scale,endFunc)

        -- local action2 = cc.MoveBy:create(2,cc.p(Panel_fly:getPositionX() - Panel_fly_2:getPositionX(),0))
        -- self.nodes.Panel_map_move:runAction(action2)
        self:jumpScrollViewAction(self.nodes.ScrollView_map, Panel_fly:getPositionX() / self.nodes.Image_map_bg:getContentSize().width * 100, Panel_fly_2:getPositionX() / self.nodes.Image_map_bg:getContentSize().width * 100)

        if x - Panel_fly:getPositionX() > 0 then
            Panel_fly:setScaleX(-1)
        end
        Panel_fly:runAction(seq)
        self.nodes.ListView_all:hide()
        self.nodes.Panel_hero:hide()
        self.nodes.Button_back:hide()
    end

    self.currIndex = 0
    self.percent = 0

    self:drawMap()
    self:drawScrollView()

end

function UIMap:jumpScrollViewAction(scrollmap,percent,topercent)
    local op = (topercent - percent)/100
    local seqs = {}
    for i=1,100 do
        local delay = cc.DelayTime:create(0.02)
        local cal = cc.CallFunc:create(function ()
            scrollmap:jumpToPercentHorizontal(percent + op*i)
        end)
        table.insert(seqs,delay)
        table.insert(seqs,cal)
    end
    local seq = cc.Sequence:create(seqs)
    scrollmap:runAction(seq)
end

function UIMap:closeUI()
    self:close()
    if g_manager:find('UIHook') then
    else --战斗中打开了地图的，这里打开挂机
        g_openDlgWithName("UIHook",DlgManager._view)
    end
end

function UIMap:getMaxLevel()
    if not self.maxLevel then
        local count = 0
        for i,v in ipairs(self.data) do
            for j,m in ipairs(v) do
                count = count + 1
            end
        end
        self.maxLevel = count
    end
end

function UIMap:drawMap( ... )
    self.currData= g_tab("TAB_Level",g_player.levelid)
    if not self.currData then
        self.currData= g_tab("TAB_Level",#g_tabSrc('TAB_Level'))
    end
    self.currMap = self.currData.ChapterId

    self.data = {}
    for i,v in ipairs(g_tabSrc("TAB_Level")) do
        -- 
        self.data[v.ChapterId] = self.data[v.ChapterId] or {}
        self.data[v.ChapterId][v.StageId] = self.data[v.ChapterId][v.StageId] or {}
        -- self.data[v.ChapterId]
        table.insert( self.data[v.ChapterId][v.StageId],v )
    end
    self:getMaxLevel()
    self.stageData = {}
    for i,v in ipairs(g_tabSrc("TAB_Level")) do
        self.stageData[v.ChapterId] = self.stageData[v.ChapterId] or {}
        table.insert( self.stageData[v.ChapterId],v )
    end


    for i,v in ipairs(self.mapTitle) do
        local Text_map_name = g_seekWidgetByName(v,"Text_map_name")
        local Image_chapter_over = g_seekWidgetByName(v,"Image_chapter_over")
        local Image_10 = g_seekWidgetByName(v,"Image_10")
        local Text_maopro = g_seekWidgetByName(v,"Text_maopro")
        local LoadingBar_map = g_seekWidgetByName(v,"LoadingBar_map")
        local Image_maptitle = g_seekWidgetByName(v,"Image_maptitle")
        if i > #g_tabSrc("TAB_Chapter") or i > self.currMap then
            v:hide()
            self.mapLoack[i]:show()
        else
            if self._args.needGuide and i == self.currMap then
                v:hide()
                self:delayFunc(
                    function ()
                        v:show()
                        UIBase:addTouchEventListenerWithType(v,handler(self,self.mapdes))
                        v.id = i
                        self.mapLoack[i]:hide()
                       
                        for k,m in ipairs(self.data[i]) do
                            if m[1].StageId == self.levelData.StageId then
                                for a,b in ipairs(m) do
                                    if g_player.levelid == b.id then
                                        self.percent = (k-1)*#m + a / (#m * #self.data[i]) *100
                                        Text_maopro:setString(string.format(g_getStrById(1264),(k-1)*#m + a,#m * #self.data[i]))
                                    end
                                end
                            end
                        end
                        LoadingBar_map:setPercent(self.percent)
                            Image_chapter_over:hide()

                        for a,b in ipairs(g_tabSrc("TAB_Chapter")) do
                            if b.MapID == i then
                                Text_map_name:setString(b.s_Name)
                            end
                        end
                end,3)
            else
                v:show()
                UIBase:addTouchEventListenerWithType(v,handler(self,self.mapdes))
                v.id = i
                self.mapLoack[i]:hide()
                if i < self.currMap then
                    Image_chapter_over:show()
                    Text_maopro:hide()--setString(string.format(g_getStrById(1264),#self.data[i][1] * #self.data[i],#self.data[i][1] * #self.data[i]))
                    LoadingBar_map:hide()--setPercent(100)
                    Image_10:hide()
                    Image_maptitle:getVirtualRenderer():setState(1)
                else
                    for k,m in ipairs(self.data[i]) do
                        if m[1].StageId == self.levelData.StageId then
                            for a,b in ipairs(m) do
                                if g_player.levelid == b.id then
                                    self.percent = ((k-1)*#m + a) / (#m * #self.data[i]) *100
                                    -- print("==========k,#",(k-1)*#m + a,a)
                                    Text_maopro:setString(string.format(g_getStrById(1264),(k-1)*#m + a,#m * #self.data[i]))
                                end
                            end
                        end
                    end
                    LoadingBar_map:setPercent(self.percent)
                    if self.percent >= 100 then
                        Image_chapter_over:show()
                        Text_maopro:hide()
                        LoadingBar_map:hide()
                        Image_10:hide()
                    else
                        Image_chapter_over:hide()
                        Text_maopro:show()
                        LoadingBar_map:show()
                        Image_10:show()
                    end
                end
                for a,b in ipairs(g_tabSrc("TAB_Chapter")) do
                    if b.MapID == i then
                        Text_map_name:setString(b.s_Name)
                    end
                end
            end
        end
    end
end

function UIMap:mapdes( sender )
    g_openDlgWithName("UIMapDes",nil,{mapId = sender.id,needGuide = self._args.needGuide})
end

function UIMap:drawScrollView( ... )
    self.Panel_now = g_seekWidgetByName(self._root,"Panel_now")

    -- self.nodes.PageView_2:removeAllPages()
    self.beginPos = self.nodes.Panel_hero:getPositionX() - self.nodes.Page_map:getContentSize().width / 2
   
    local count = 0
    local curindex = 0
    for i,v in ipairs(self.data) do
        for k,m in ipairs(v) do
            count = count + 1
            local item = self.Panel_now:clone()
            local page = self.nodes.Page_map:clone()
            -- local list = self.nodes.Panel_no:clone()

            local Panel_pageMap = g_seekWidgetByName(page,"Panel_pageMap")
            local Image_left = g_seekWidgetByName(page,"Image_left")
            local Image_left_pro = g_seekWidgetByName(page,"Image_left_pro")
            local Image_right = g_seekWidgetByName(page,"Image_right")
            local Image_right_pro = g_seekWidgetByName(page,"Image_right_pro")

            Image_left:setContentSize(page:getContentSize().width / 2,11)
            Image_left_pro:setContentSize(page:getContentSize().width / 2,11)
            Image_right:setContentSize(page:getContentSize().width / 2,11)
            Image_right_pro:setContentSize(page:getContentSize().width / 2,11)

            Image_left:setPositionX(0)
            Image_left_pro:setPositionX(0)
            Image_right:setPositionX(page:getContentSize().width/2)
            Image_right_pro:setPositionX(page:getContentSize().width/2)

            -- item:setPosition((i-1)*count,0)
            local Image_131 = g_seekWidgetByName(item,"Image_131")
            local Text_name_show = g_seekWidgetByName(item,"Text_name_show")
            local Image_nomel = g_seekWidgetByName(item,"Image_nomel")
            local Image_light = g_seekWidgetByName(item,"Image_light"):hide()
            local Panel_effect = g_seekWidgetByName(item,"Panel_effect")
            Image_131:hide()
            Text_name_show:setString(m[1].s_StageName)
        
            if (self.levelData.StageId >= m[1].StageId and self.levelData.ChapterId == m[1].ChapterId) or self.levelData.ChapterId > m[1].ChapterId then
                -- for a,b in ipairs(m) do
                --     if g_player.levelid == b.id then
                --         self.percent = a / #m *100
                --     end
                -- end
                print('------------------->',self.levelData.StageId,m[1].StageId,self.levelData.ChapterId,m[1].ChapterId)
                if self.levelData.StageId == m[1].StageId and self.levelData.ChapterId == m[1].ChapterId then
                    curindex = count
                    self.currIndex = m[1].StageId + (m[1].ChapterId - 1) * #self.data[1]
                end
                Image_nomel:show()
                Image_light:show()
                Text_name_show:setColor(cc.c3b(255,165,0 ))
            else
                Image_light:hide()
                Text_name_show:setColor(cc.c3b(255,255,255 ))
            end
-- print("===self.currIndex",self.currIndex,self.percent,((i-1) * #self.data[1] + k))

            Panel_pageMap:addChild(item)   
            item:setPosition(Panel_pageMap:getContentSize().width / 2,0)

            -- print("+_+_+_",(i-1) * #self.data[1] + k)

            -- dump(m)

                -- print("...........................",self.currIndex > ((i-1) * #self.data[1] + k))
            if self.currIndex == 0 then --进度
                Image_left_pro:show()
                Image_right_pro:show()
            elseif self.currIndex == ((i-1) * #self.data[1] + k) then
                local effect_stand = GameEffect.createEffect(self,4,40, nil, nil, false, true)
                effect_stand:setPosition(cc.p(Panel_effect:getContentSize().width / 2, 0))
                effect_stand:setAnimation(0,"animation",true)
                effect_stand:addTo(Panel_effect)

                Image_left_pro:show()
                if self.percent > 0 then
                    Image_right_pro:show()
                    if self.percent < 50 then
                        Image_right_pro:setContentSize(Image_right_pro:getContentSize().width * (self.percent/100 * 2),11)
                    end
                else
                    Image_right_pro:hide()
                end
            elseif self.currIndex + 1 == ((i-1) * #self.data[1] + k) then
                if self.percent > 50 then
                    Image_left_pro:setContentSize(Image_left_pro:getContentSize().width * (self.percent/100 * 2),11)
                    Image_left_pro:show()
                else
                    Image_left_pro:hide()
                end
                Image_right_pro:hide()
            else
                Image_left_pro:hide()
                Image_right_pro:hide()
            end

            if (i-1) * #self.data[1] + k == 1 then --最左
                Image_left:hide()
                Image_left_pro:hide()
            end
            if count == self.maxLevel then --最右
                Image_right:hide()
                Image_right_pro:hide()
            end
            -- dump(m)
            if (i-1) * #self.data[1] + k == 1 then --左透
                local begin = self.nodes.Panel_no:clone()
                begin:setContentSize(self.beginPos,200)
                self.nodes.ListView_all:pushBackCustomItem(begin)
            end
            self.nodes.ListView_all:pushBackCustomItem(page) --右透
            if count == #self.data[i] * #self.data then
                local over  = self.nodes.Panel_no:clone()
                over:setContentSize(self.beginPos,200)
                self.nodes.ListView_all:pushBackCustomItem(over)
            end
            -- self.nodes.PageView_2:addPage(list)
        end
    end
    -- self.nodes.PageView_2:setCurrentPageIndex(self.currIndex - 1)
    self.length = #self.data[1] * #self.data * self.nodes.Page_map:getContentSize().width + self.beginPos * 2
    -- self.nodes.ListView_all:setContentSize(length,200)
    self.nodes.Panel_move:setContentSize(self.length,300) 

    self.nodes.Panel_move:setPositionX(-self.nodes.Page_map:getContentSize().width * (curindex - 1))
    -- print("-----------",self.nodes.ListView_all:getContentSize().width,self.nodes.ListView_all:getContentSize().height)
    -- -- self.nodes.ListView_all:getInnerContainer():setPositionX(0 - self.nodes.Page_map:getContentSize().width / 2)
    -- print("=======++++++++++++++++++++++==========",self.nodes.ListView_all:getInnerContainer():getPositionX(),self.nodes.Panel_hero:getPositionX())


--pageview
    -- self.currPos = self.beginPos - (self.nodes.Page_map:getContentSize().width * self.nodes.PageView_2:getCurrentPageIndex())
    -- self.nodes.ListView_all:getInnerContainer():setPositionX(self.beginPos - (self.nodes.Page_map:getContentSize().width * self.nodes.PageView_2:getCurrentPageIndex()))
    -- self.index = self.nodes.PageView_2:getCurrentPageIndex()
    -- self.nodes.Panel_move:jumpToPercentHorizontal((self.nodes.Page_map:getContentSize().width * self.nodes.PageView_2:getCurrentPageIndex() - 80 + self.beginPos) / self.length * 100)
    -- print("=======++++++++++++++++++++++==========",self.nodes.ListView_all:getInnerContainer():getPositionX(),self.nodes.Panel_hero:getPositionX(),self.beginPos)

    -- -- dump(self.data[1][1])
    -- self.nodes.PageView_2:addEventListener(function ( ... )
    --        print("=============",self.nodes.PageView_2:getCurrentPageIndex())
    --        self.nodes.ListView_all:setPositionX(self.beginPos - (self.nodes.Page_map:getContentSize().width * self.nodes.PageView_2:getCurrentPageIndex()))
    -- end)
    -- self.stop = false


--滑动
    -- self.nodes.Panel_move:addTouchEventListener(
    --     function(sender,_type)
    --     if _type == TOUCH_EVENT_BEGAN then
    --         sender.firstPos = sender:getTouchBeganPosition()
    --         sender.lastPos = sender:getTouchBeganPosition()
    --     elseif _type == TOUCH_EVENT_MOVED then
    --         self:Move(sender)
    --     elseif _type == TOUCH_EVENT_ENDED then
    --         self:touchEnd(sender)
    --     elseif _type == TOUCH_EVENT_CANCELED then
    --        self:cancel(sender)
    --     end
    -- end)
end

function UIMap:Move( sender )
    local touchPosTemp = sender:getTouchMovePosition()
    local movex = touchPosTemp.x -  sender.lastPos.x
    if math.abs(movex) < 10 then
        return
    end
    sender.lastPos = touchPosTemp
-- print("_________________move",movex)
    self.nodes.Panel_move:setPositionX(self.nodes.Panel_move:getPositionX() + movex)
    sender.movex = movex
end

function UIMap:touchEnd(sender)
    local parm = math.floor(self.nodes.Panel_move:getPositionX() / self.nodes.Page_map:getContentSize().width)
    local firstMapPos = self.nodes.Panel_move:getPositionX()
    local MapWidth = self.nodes.Page_map:getContentSize().width
    if firstMapPos > 0 then
        self.nodes.Panel_move:setPositionX(0)
        return
    end

    if math.abs(firstMapPos) > #self.data[1] * #self.data * self.nodes.Page_map:getContentSize().width then
        self.nodes.Panel_move:setPositionX(-(#self.data[1] * #self.data * self.nodes.Page_map:getContentSize().width))
        return
    end
    
    if firstMapPos - parm * MapWidth < self.nodes.Page_map:getContentSize().width / 2 then
        self.nodes.Panel_move:setPositionX(parm * MapWidth)
    else
        self.nodes.Panel_move:setPositionX((parm + 1) * MapWidth)
    end
end

function UIMap:cancel(sender)
     local parm = math.floor(self.nodes.Panel_move:getPositionX() / self.nodes.Page_map:getContentSize().width)
    local firstMapPos = self.nodes.Panel_move:getPositionX()
    local MapWidth = self.nodes.Page_map:getContentSize().width

    if firstMapPos > 0 then
        self.nodes.Panel_move:setPositionX(0)
        return
    end

    if math.abs(firstMapPos) > #self.data[1] * #self.data * self.nodes.Page_map:getContentSize().width then
        self.nodes.Panel_move:setPositionX(-(#self.data[1] * #self.data * self.nodes.Page_map:getContentSize().width))
        return
    end
    
    if firstMapPos - parm * MapWidth < self.nodes.Page_map:getContentSize().width / 2 then
        self.nodes.Panel_move:setPositionX(parm * MapWidth)
    else
        self.nodes.Panel_move:setPositionX((parm + 1) * MapWidth)
    end
end

-- function UIMap:lockMap( sender,eventType )
--     -- body
--     -- print("*****************",eventType,self.stop)
--     if eventType == 12 then
--         self.stop = true
--         print("=================================================================",self.stop)
--     elseif eventType == 9 and self.stop then
--         self.stop = false
--         local pos = 0 - self.nodes.ScrollView_all:getChildren()[1]:getWorldPosition().x
--         if (pos - self.beginPos) % 200 > 100 then
--             pos = self.nodes.Page_map:getContentSize().width * ((pos - self.beginPos) / 200) - 100 + self.beginPos
--         end 
--         self.nodes.ScrollView_all:jumpToPercentHorizontal(pos / self.length * 100)
--         print("-=-=-=-=-=-=-=-",self.nodes.ListView_all:getItems()[1]:getWorldPosition().x,  pos,  self.length,math.floor((pos - self.beginPos) / 200),  pos / self.length * 100)
--     end
-- end

return UIMap