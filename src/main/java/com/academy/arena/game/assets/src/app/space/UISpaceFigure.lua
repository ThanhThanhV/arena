local UISpaceFigure = class("UISpaceFigure",UIBase)

function UISpaceFigure:onInit()
    self.csbPath = "res/ccs/UISpaceFigure.csb"
    self:createNode()
    self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    g_loadTextureByCode(self.nodes.Image_2,"res/icon/UITitle/title_56.png",self)
    self.selectPage = self._args.selectPage or 1
    if self.selectPage == 4 then
        self.titleConfigid = self._args.configid
    elseif self.selectPage == 2 then
        self.selectHeadFramConfigid = self._args.configid
    end
    
    self.btns = {}
    for i=1,4 do
        local btn = g_seekWidgetByName(self._root,"Button_"..i,handler(self,self.changeType),nil,1.0)
        btn.index = i
        table.insert( self.btns,btn )
    end
    self.playSpeedScale = {1,1.4,1.8}
    self.playSpeed = 1
    self.ListView_head = g_seekWidgetByName(self._root,"ListView_head")
    self.Panel_figure = g_seekWidgetByName(self._root,"Panel_figure")
    self.Panel_titles = g_seekWidgetByName(self._root,"Panel_titles")
    
    self.panels = {
        self.ListView_head,
        self.ListView_head,
        self.Panel_figure,
        self.Panel_titles
    }
    self.data = {
        HeadCache.haveHeads,   --已有头像
        HeadCache.haveheadLines ,    --已有头像框
        HeadCache.havebodys ,    --已有形象
        HeadCache.haveTitle ,  --已有称号
    }
    
    -- dump()
    self.heads = table.clone(g_tabSrc("TAB_RoleHead"))
    self.headsFrame = table.clone(g_tabSrc("TAB_RoleHeadFrame"))
    self.headsBodys  = table.clone(g_tabSrc("TAB_RoleModel"))
    self.headsTitle = table.clone(g_tabSrc("TAB_RoleTitle"))
    

    
    for i,v in ipairs(HeadCache.havebodys) do
        for k,p in ipairs(self.headsBodys ) do
            if p.id == v.configid then
                p.isLock = true
            end
        end
    end
    
    self.Panel_head = g_seekWidgetByName(self._root,"Panel_head")
    self.Panel_headframe = g_seekWidgetByName(self._root,"Panel_headframe")
    self.Panel_titles_show = g_seekWidgetByName(self._root,"Panel_titles_show")
    self.Panel_conditions = g_seekWidgetByName(self._root,"Panel_conditions")
    self.Panel_att_add = g_seekWidgetByName(self._root,"Panel_att_add")

    self.Button_get = g_seekWidgetByName(self._root,"Button_get",handler(self,self.getAway))
    self.Button_change = g_seekWidgetByName(self._root,"Button_change",handler(self,self.change))
    self.isFirstIn = true
    self:drawFigure()
    self:drawTitles()
    self:changeType({index = self.selectPage})

end

function UISpaceFigure:change()
    if not self.selectItem then
        return 
    end
    local isLock = false
    local configid = 0
    if self.selectPage == 1 then
        configid = self.selectItem.data.id
        for i,v in ipairs(HeadCache.haveHeads) do
            if configid == v.configid then
               isLock = true
            end
        end
        if configid == g_player.configid then
            g_showTipsById(1096)
            return 
        end
    elseif  self.selectPage == 2 then
        configid = self.selectItem.data.id
        -- if  self.selectItem.data.sorthead <100  then
        --     g_openTips(self.selectItem.data.s_Activate)
        --     return 
        -- end
        if  self.selectItem.data.sorthead >10000 and not self.selectItem.data.isLock  then
            g_openTips(self.selectItem.data.s_Activate)
            return 
        end
        for i,v in ipairs(HeadCache.haveheadLines) do
            if configid == v.configid then
               
            end
        end
        if configid == g_player.head_frame then
            g_showTipsById(1088)
            return 
        end
    elseif  self.selectPage == 3 then
        configid = self.selectItem.data.id  
        for i,v in ipairs(HeadCache.havebodys) do
            if configid == v.configid then
                
            end
        end
        if configid == g_player.modelid then
            g_showTipsById(1087)
            return 
        end
        if not self.selectItem.data.isLock then
            g_showTipsById(1690)
            return 
        end
    elseif  self.selectPage == 4 then
        configid = self.selectItem.data.id    
        if configid == g_player.title then
            g_showTipsById(1246)
            return 
        end  
        -- g_openUIBySouceType(self.selectItem.data.Sourse)
    end
    if self.selectPage == 2 and isLock then    
        local reader = player_pb.MSG_PLAYER_CHANGE_APPEARANCE_REQ()
        reader.appearancetype = self.selectPage - 1
        reader.appearanceid = configid
        NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_CHANGE_APPEARANCE_REQ,reader)
    else
        if self.selectPage == 2 and ItemCache.getItemInfoByConfigid(self.selectItem.data.u_Rule[2]) and not self.selectItem.data.isLock then
            local reader = player_pb.MSG_PLAYER_UNLOCK_FRAME_REQ()
            reader.frameid = configid 
            NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_UNLOCK_FRAME_REQ,reader)
        else
            local reader = player_pb.MSG_PLAYER_CHANGE_APPEARANCE_REQ()
            reader.appearancetype = self.selectPage - 1
            reader.appearanceid = configid
            NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_CHANGE_APPEARANCE_REQ,reader)
        end
    end    


end

function UISpaceFigure:changeType(sender)
    self:stopAllActions()
    if self.isFirstIn then
    else
        if self.selectPage == sender.index then
            return
        end
    end
    for i,v in ipairs(self.panels) do
        v:hide()
    end
   
    self.isFirstIn = false
    self.isrech = true
    self.selectPage = sender.index 
    self.panels[self.selectPage]:show()
    self:updatePageBtns()
    g_seekWidgetByName(self._root,"Text_change"):setString(g_getStrById(136))  
    if self.selectPage == 1 then
        self:drawHead()
        self.titleConfigid = nil
    elseif self.selectPage == 2 then
        self:drawHeadFram()
        self.titleConfigid = nil
    elseif self.selectPage == 3 then 
        self:drawModleAndHead()
        self.titleConfigid = nil
    end

    if self.selectPage == 4 then
        self:drawTitles()
        self.Button_change:hide()
        self.Button_get:show()
    else
        self.Button_change:show()
        self.Button_get:hide()
    end
end

function UISpaceFigure:drawHead()
    for i,v in ipairs(HeadCache.haveHeads) do
        for k,p in ipairs(self.heads ) do
            if p.id == v.configid then
                p.isLock = true
            end
        end
    end
    for i,v in ipairs(self.heads) do
        if v.isLock then
            if v.id == g_player.configid then
                v.sorthead = -1
                print("=========================================")
            else
                v.sorthead =  v.Sort  + 1000  
            end
        else
            v.sorthead = 10000 + v.Sort  
        end
    end
    table.sort( self.heads, function (a,b)
        return g_sort_table_min(a,b,{"sorthead"})
    end )
    local data = {}
    for i,v in ipairs(self.heads) do
        if not table.indexOf(ActivityCache.gethandbookData(),tonumber(string.sub(string.split(v.s_HeadIcon, '_')[1], 1, 5))) or HandbookCache.checkHeroIsHave(v.HeroId) then
            table.insert(data, v)
        end
    end
    self.selectItem = nil
    self.ListView_head:removeAllChildren()
    -- table.sort( data,function(a,b)
    --     return a.sort >b.sort
    -- end )
    local num = 5
    local layout = nil
    local boder = 0
    local itemWidth = self.Panel_head:getContentSize().width
    local itemHeight = self.Panel_head:getContentSize().height
    local listViewWidth = self.ListView_head:getContentSize().width

    
    
    g_createListViewItem(self,self.ListView_head,5,data,self.Panel_head,handler(self,self.updateHead),#data)
end

function UISpaceFigure:drawHeadFram()
    g_seekWidgetByName(self._root,"Text_change"):setString(g_getStrById(136)) 
    for k, p in ipairs(self.headsFrame) do
        for i,v in ipairs(HeadCache.haveheadLines) do
            if p.id == v.configid or p.id == g_player.head_frame then
                p.isLock = true  
                p.gettime = v.gettime
                p.overtime = v.overtime
            end
        end
    end
    local head = {}
    for i,v in ipairs(self.headsFrame) do
     local k = v 
        if k.isLock then
            if k.id == g_player.head_frame then
                k.sorthead = -1
            else
                k.sorthead = i + 1000 +  k.Sort  
            end
            table.insert( head,k )
        else
            if ItemCache.getItemInfoByConfigid(v.u_Rule[2]) then
                k.sorthead =  k.Sort + 200
            else
                k.sorthead = 10000 + k.Sort      
            end 
            if v.UseShow == 1 or ItemCache.getItemInfoByConfigid(v.u_Rule[2]) then
                table.insert( head,v )
            end
        end
    end
    
    table.sort( head,function( a,b )
        return a.sorthead <b.sorthead
    end )
    -- dump(head)
    self.selectItem = nil
    if self.ListView_head.cells and #self.ListView_head.cells > 0 and not self.isrech then
        self.ListView_head.datas = head
        for i,v in ipairs(self.ListView_head.cells) do
            v.data = head[i]
            v.allDatas = head
            self:updateHeadFram(v)
        end
    else
        self.isrech = false
        self.ListView_head:removeAllChildren()
        g_createListViewItem(self,self.ListView_head,4,head,self.Panel_headframe,handler(self,self.updateHeadFram),#head)
    end
end

function UISpaceFigure:updateHead(item)
    local data = item.data
    -- dump(data.id)
    local Image_head_bg = g_seekWidgetByName(item,"Image_head_bg")
    local Image_head_show = g_seekWidgetByName(item,"Image_head_show")
    local Image_lock = g_seekWidgetByName(item,"Image_lock")
    local Image_using = g_seekWidgetByName(item,"Image_using"):hide()
    local Image_select = g_seekWidgetByName(item,"Image_select"):hide()
    item.isLock = false
    for i,v in ipairs(HeadCache.haveHeads) do
        if data.id == v.configid then
            Image_lock:hide()
            item.isLock = true
        end
    end
   
    if data.id == g_player.configid then
        Image_using:show()
        Image_select:show()
        self.currItem = item
        self.selectItem = item
    end
    if GAME_NAME == "xiyou" then
        g_loadTextureByCode(Image_head_show,"res/icon/HeadCircle/headcircle_"..data.s_HeadIcon ..".png",self)
        Image_head_bg:hide()
    else
        g_loadTextureByCode(Image_head_show,"res/icon/HeroHead/herohead_"..data.s_HeadIcon ..".png",self)
        Image_head_bg:loadTexture("quality_bg_" .. data.Quality .. ".png",1)
    end
    
    UIBase:addTouchEventListenerWithType(item,function(sender)
        if not item.isLock then
            g_openTips(data.s_Describe)
            return 
        end
        if self.selectItem then
            g_seekWidgetByName(self.selectItem,"Image_select"):hide()
        end
        self.selectItem = item
        Image_select:show()
    end)
end

function UISpaceFigure:updateHeadFram(item)
    local data = item.data
    local Image_headframe_bg = g_seekWidgetByName(item,"Image_headframe_bg")
    local Image_headframe_show = g_seekWidgetByName(item,"Image_headframe_show")
    local Image_lock = g_seekWidgetByName(item,"Image_lock")
    local Image_using = g_seekWidgetByName(item,"Image_using"):hide()
    local Image_select = g_seekWidgetByName(item,"Image_select"):hide()
    local Text_headframe = g_seekWidgetByName(item,"Text_headframe")
    local Image_activatable = g_seekWidgetByName(item,"Image_activatable"):hide()
    Text_headframe:setString(data.s_Name)
    g_loadTextureByCode(Image_headframe_show,"res/icon/HeadFrame/headframe_".. data.HeadFrameIcon ..".png",self)
    item.isLock = false
    for i,v in ipairs(HeadCache.haveheadLines) do
        if data.id == v.configid then
            Image_lock:hide()
            data.isLock = true
            -- break
        end
    end
    -- if data.isLock then
    --     Image_lock:hide()
    -- else
    --     Image_lock:show()
    -- end
    -- if data.sorthead <100 then
    --     Image_lock:hide()
    --     -- Image_using:show()
    -- end
    if ItemCache.getItemInfoByConfigid(data.u_Rule[2]) and not data.isLock then
            Image_activatable:show()
    else

    end
    if  self.selectHeadFramConfigid   then
        if self.selectHeadFramConfigid == data.id then
            Image_select:show()
            self.currItem = item
            self.selectItem = item
            if data.isLock then
                g_seekWidgetByName(self._root,"Text_change"):setString(g_getStrById(136))   
            else
                g_seekWidgetByName(self._root,"Text_change"):setString(g_getStrById(231))   
            end
        end
        if data.id == g_player.head_frame then
            Image_using:show()
        end
    else
        if data.id == g_player.head_frame then
            Image_using:show()
            Image_select:show()
            self.currItem = item
            self.selectItem = item
        end
    end
      
    UIBase:addTouchEventListenerWithType(item,function(sender)
        self.selectHeadFramConfigid = nil
        if self.selectItem then
            g_seekWidgetByName(self.selectItem,"Image_select"):hide()
        end
        self.selectItem = item
        Image_select:show()
        g_openDlgWithName("UITipsHeadFrame",DlgManager._border,{data = data})
        -- if condition then
        --     -- body
        -- end
        -- if  ItemCache.getItemInfoByConfigid(data.u_Rule[2]) and  item.data.sorthead > 1100 then
        --     g_seekWidgetByName(self._root,"Text_change"):setString(g_getStrById(231))
        -- elseif item.data.sorthead < 1100 then
        --     g_seekWidgetByName(self._root,"Text_change"):setString(g_getStrById(136))   
        -- else
        --     g_seekWidgetByName(self._root,"Text_change"):setString(g_getStrById(231))   
        -- end
            if  ItemCache.getItemInfoByConfigid(data.u_Rule[2]) and not data.isLock then
                g_seekWidgetByName(self._root,"Text_change"):setString(g_getStrById(231)) 
            else
                g_seekWidgetByName(self._root,"Text_change"):setString(g_getStrById(136))
            end 
    end)
end

function UISpaceFigure:drawFigure()
    self.Panel_hero_model = g_seekWidgetByName(self.Panel_figure,"Panel_hero_model")
    self.ListView_att_show = g_seekWidgetByName(self.Panel_figure,"ListView_att_show")
    self.ListView_conditions = g_seekWidgetByName(self.Panel_figure,"ListView_conditions")
    self.ListView_head_show = g_seekWidgetByName(self.Panel_figure,"ListView_head_show")
    self.Text_notice = g_seekWidgetByName(self.Panel_figure,"Text_notice")
    self.Text_lockon = g_seekWidgetByName(self.Panel_figure,"Text_lockon")


end

function UISpaceFigure:drawModleAndHead()
    for i,v in ipairs(self.headsBodys) do
        if v.s_Modelid == g_Modelid(g_player.modelid) then
            self:drawModle(v)
            break
        end
    end
    self.ListView_head_show:removeAllChildren()
    for i,v in ipairs(self.headsBodys) do
        if v.isLock then
            if v.s_Modelid == g_Modelid(g_player.modelid) then
                v.sorthead = 100
            else
                v.sorthead = i + v.Sort +1000   
            end
            
        else
            -- dump(ItemCache.getItemInfoByConfigid(v.u_Rule[2]))
            -- if ItemCache.getItemInfoByConfigid(v.u_Rule[2]) then
            --     v.sorthead = 100 + v.Sort 
            -- else
                v.sorthead = 10000 + v.Sort      
            -- end
             
        end
    end

    table.sort( self.headsBodys,function( a,b )
        return a.sorthead <b.sorthead
    end )
    local data = {}
    for i,v in ipairs(self.headsBodys) do
        if not table.indexOf(ActivityCache.gethandbookData(),tonumber(string.sub(string.split(v.s_HeadIcon, '_')[1], 1, 5))) or HandbookCache.checkHeroIsHave(v.HeroId) then
            table.insert(data, v)
        end
    end
    if GAME_NAME == "xiyou" then
        g_createListViewItem(self,self.ListView_head_show,2,data,self.nodes.Panel_head_show,handler(self,self.updateFigureHead),#data)
    else
        g_createListViewItem(self,self.ListView_head_show,2,data,self.Panel_head,handler(self,self.updateFigureHead),#data)
    end
end

function UISpaceFigure:updateFigureHead(item)
    local data = item.data
    local Image_head_bg = g_seekWidgetByName(item,"Image_head_bg")
    local Image_head_show = g_seekWidgetByName(item,"Image_head_show")
    local Image_lock = g_seekWidgetByName(item,"Image_lock")
    local Image_using = g_seekWidgetByName(item,"Image_using"):hide()
    local Image_select = g_seekWidgetByName(item,"Image_select"):hide()
    -- for i,v in ipairs(HeadCache.havebodys) do
    --     if data.id == v.configid then
    --         Image_lock:hide()
    --         break
    --     end
    -- end
    if data.isLock then
        Image_lock:hide()
    end

    if g_player.modelid == data.id then
        self.currItem = item
        self.selectItem = item
        Image_using:show()
        Image_select:show()
    end
    -- local d = LocalData.getHeroBaseInfo(data.HeroId,g_tab("TAB_Hero",data.HeroId,"InitialStar"))
    -- if not d then
    --     d = LocalData.getHeroBaseInfo(11202,g_tab("TAB_Hero",11202,"InitialStar"))
    -- end
    g_loadTextureByCode(Image_head_show,"res/icon/HeroHead/herohead_".. data.s_HeadIcon ..".png",self)
    
    Image_head_bg:loadTexture("quality_bg_" .. data.Quality .. ".png",1)
    UIBase:addTouchEventListenerWithType(item,function(sender)
        if self.selectItem then
            g_seekWidgetByName(self.selectItem,"Image_select"):hide()
            if self.selectItem == item then
                return 
            end
        end
        self.selectItem = item
        Image_select:show()
        self:drawModle(data)
    end)
end
function UISpaceFigure:drawModle(data)
    self.Panel_hero_model:removeAllChildren()
    -- dump(data.Modelid)
    local effect = GameEffect.createEffect(self,0, data.s_Modelid, nil, nil, false, true)
    effect:setScale(0.5)
    effect:setPosition(cc.p(self.Panel_hero_model:getContentSize().width / 2, 0))
    effect:setAnimation(0,"holdon",true)
    effect:addTo(self.Panel_hero_model)
    

    self.ListView_att_show:removeAllChildren()
    self.ListView_conditions:removeAllChildren()
    if #data.u_AddAttribute == 0 and data.u_Rule[1] ~= 4 then
        self.Text_notice:show()
    else
        self.Text_notice:hide()
        local att = {}
        if data.u_Rule[1] == 4 then
            local ishave = false
            local skinid = 0
            for i,v in pairs(SkinCache.skinList) do
                if table.indexof(data.u_Rule,v.configid) then
                    ishave = true
                    skinid = v.configid
                end
            end
            if not ishave then
                skinid = data.u_Rule[3]
            end
            att = g_tab("TAB_Skin",skinid,"u_Attribute")
        else
            att = data.u_AddAttribute
        end
        local args = {
            parentUI = self, -- 父节点
            listView = self.ListView_att_show, -- 列表
            num = 2, --每行多少列
            datas = att, --所有数据
            item = self.Panel_att_add, -- 需要多次创建的控件
            updateFunc = handler(self,self.attFunc), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
            maxNum = #att, --最大数据  应该跟datas 长度 一样
            itemAction = nil, -- 控件效果 有默认的
            parentLayer = nil, -- 默认参数 可以不传
            boder = nil, -- 默认参数 可以不传 会自动计算
            index = nil, -- 默认参数 可以不传 默认从1 开始
            haveAction = nil, -- 是否要动画
            showNum = 6 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
        }
        g_createListViewItemNew(args)
        -- for i,v in ipairs(att) do
        --     local item = self.Panel_att_add:clone()
        --     local Text_att_add = g_seekWidgetByName(item,"Text_att_add")
        --     local att = g_tab("TAB_Attribute",v[1])
        --     if att.Percent == 0 then
        --         Text_att_add:setString(att.s_Describe..":"..v[2]/100 .."%")
        --     else
        --         Text_att_add:setString(att.s_Describe..":"..v[2])    
        --     end
        --     Text_att_add:setColor(g_convertColor("00801B"))
        --     self.ListView_att_show:pushBackCustomItem(item)
        -- end
    end
    if data.isLock then
        self.Text_lockon:setString(g_getStrById(697)) 
    else
        -- local hero = g_tab("TAB_Item",data.u_Rule[2])
        self.Text_lockon:setString(data.s_Describe)
           
    end
end    

function UISpaceFigure:attFunc(item)
    local Text_att_add = g_seekWidgetByName(item,"Text_att_add")

    local att = g_tab("TAB_Attribute",item.data[1])
    if att.Percent == 1 then
        Text_att_add:setString(att.s_Describe..":"..item.data[2])    
    else
        Text_att_add:setString(att.s_Describe..":"..item.data[2]/100 .."%")
    end
    Text_att_add:setColor(g_convertColor("00801B"))
end

function UISpaceFigure:drawTitles()
    local data = {}
    -- dump(data)
    self.ListView_title = g_seekWidgetByName(self.Panel_titles,"ListView_head_show")
    for i,v in ipairs(g_tabSrc("TAB_RoleTitle")) do
        if v.Sourse ~= 0 then
            table.insert(data,v)
        end
    end
    local args = {
        parentUI = self, -- 父节点
        listView = self.ListView_title, -- 列表
        num = 1, --每行多少列
        datas = data, --所有数据
        item = self.Panel_titles_show, -- 需要多次创建的控件
        updateFunc = handler(self,self.updateTitle), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
        maxNum = #data, --最大数据  应该跟datas 长度 一样
        itemAction = nil, -- 控件效果 有默认的
        parentLayer = nil, -- 默认参数 可以不传
        boder = nil, -- 默认参数 可以不传 会自动计算
        index = nil, -- 默认参数 可以不传 默认从1 开始
        haveAction = nil, -- 是否要动画
        showNum = #data, -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
        endFunc = handler(self,self.jump)
    }
    self.selectItem = nil
    local lock = {}
    self.haveTitleConfigid = {}
    for i,v in ipairs(HeadCache.haveTitle) do
        table.insert( lock,v.configid )
        table.insert( self.haveTitleConfigid, v.configid )
    end
    for i,v in ipairs(data) do
        v.titleSort = 10000 + v.id
        if table.indexOf(lock,v.id) then
            v.titleSort = 1000 + v.id
        end
        if v.id == g_player.title then
            v.titleSort = 0 + v.id
        end
    end
    table.sort( data,function(a,b)
        return a.titleSort < b.titleSort
    end )
    self.titleHaveTime = {}
    -- g_createListViewItem(self,self.ListView_title,1,data,self.Panel_titles_show,handler(self,self.updateTitle),#data,nil,nil,nil,nil,nil,nil,nil,nil,handler(self,self.jump))
    
    
    self.ListView_title:stopAllActions()
    self.ListView_title:removeAllChildren()
    g_createListViewItemNew(args)
end

function UISpaceFigure:jump(  )
    if self.titleConfigid then
        if self.titleConfigidIndex then
                -- self.ListView_show:jumpToItem(self.insertIndex,cc.p(0.5,0.5),cc.p(item:getAnchorPoint()))
            if self.titleConfigidIndex > 5 then
                self.ListView_title:jumpToPercentVertical(((self.titleConfigidIndex)/(#g_tabSrc("TAB_RoleTitle")))*100)
            end
            
        
        end
        self.Button_change:show()
        self.Button_get:hide()
    end    
end

function UISpaceFigure:update( ... )
    if self.titleHaveTime and  next(self.titleHaveTime) then
        for i,v in ipairs(self.titleHaveTime) do
            if v and v.overtime then
                if v.overtime == 0 then
                    if v.s_EffDes then
                        v:setString(v.s_EffDes)
                    else
                        v:setString(g_getStrById(1920))
                    end
                else
                    local str,senconds = g_getTimeLoadString(v.overtime,1)
                    v:setString(string.format(g_getStrById(2189), str))
                    v:setColor(g_convertColor('31DA68'))
                end
            end
        end
        
    end
end

function UISpaceFigure:updateTitle(item)
    local data = item.data
    local ListView_titles_att = g_seekWidgetByName(item,"ListView_titles_att")
    local Text_titles_activate = g_seekWidgetByName(item,"Text_titles_activate")
    local Text_activate = g_seekWidgetByName(item,"Text_activate")
    local Panel_titles_effect = g_seekWidgetByName(item,"Panel_titles_effect")
    local image_title = g_seekWidgetByName(item,"image_title")
    local Image_18 = g_seekWidgetByName(item,"Image_18"):hide()
    local Image_select = g_seekWidgetByName(item,"Image_select"):hide()
    if #self.haveTitleConfigid > 0 then
        if table.indexof( self.haveTitleConfigid,data.id ) then
                item.lock = true
                local titleData = HeadCache.getTitleTime(data.id)
                Text_activate.gettime = titleData.gettime
                Text_activate.overtime = titleData.overtime
                if data.Effective == 0 then
                    Text_activate.s_EffDes = data.s_EffDes
                else
                    Text_activate.s_EffDes = nil
                end
                table.insert( self.titleHaveTime, Text_activate )
                Text_activate:setColor(g_convertColor('31DA68'))
            else
                Text_activate:setString(g_getStrById(689))
                Text_activate:setColor(g_convertColor('2B2B34'))
        end
    else
        Text_activate:setString(g_getStrById(689))
        Text_activate:setColor(g_convertColor('2B2B34'))
    end
    if #data.u_AddAttribute ~= 0 then
        for i,v in ipairs(data.u_AddAttribute) do
            local item = self.Panel_att_add:clone()
            local Text_att_add = g_seekWidgetByName(item,"Text_att_add")
            local att = g_tab("TAB_Attribute",v[1])
            if att.Percent == 2 then
                Text_att_add:setString(att.s_Describe..":"..v[2]/100 .."%")
            else
                Text_att_add:setString(att.s_Describe..":"..v[2])    
            end
            Text_att_add:setColor(g_getColorOfRGB("1A954A"))
            ListView_titles_att:pushBackCustomItem(item)
        end
    end
    Text_titles_activate:setString(data.s_Describe)

    if data.id == g_player.title then
        Image_18:show()
    end
    if self.titleConfigid == data.id then
        Image_select:show()
        self.selectItem = item
        self.titleConfigidIndex = item.index
    end
    if data.TitlesIcon ~= 0 then
        g_loadTextureByCode(image_title,"res/icon/Honor/honor_"..data.TitlesIcon..".png",self)
    else
        
    end
    UIBase:addTouchEventListenerWithType(item,function(sender)
        Image_select:show()
        if self.selectItem and self.ListView_title.cells[self.selectItem.index] and  self.ListView_title.cells[self.selectItem.index] ~= "nil" then
            g_seekWidgetByName(self.selectItem,"Image_select"):hide()
            if self.selectItem == item then
                self.selectItem = nil
                return 
            end
        end
        self.titleConfigid = nil
        self.selectItem = item
        for i,v in ipairs(HeadCache.haveTitle) do
            print(item.data.id,v.configid)
            if item.lock  then
                self.Button_get:hide()
                self.Button_change:show()
            else
                self.Button_get:show()
                self.Button_change:hide()
            end
        end
        
    end)

end

function UISpaceFigure:updatePageBtns()
    for i,v in ipairs(self.btns) do
        if i == self.selectPage then
            v:setBright(false)
            g_seekWidgetByName(v,"Text_name"):setColor(cc.c3b(113,49,11 ))
        else
            v:setBright(true)
            g_seekWidgetByName(v,"Text_name"):setColor(cc.c3b(242,226,176 ))
        end
    end
end


function UISpaceFigure:getAway()
    -- body
    -- dump(self.selectItem)
    print(self.selectItem)
    if not self.selectItem or self.selectItem == "nil" then
        return 
    end
    if self.selectPage == 4 and self.selectItem.data.Sourse == 93 then
        if g_player.tower_process < g_tab("TAB_GlobleValue",10147,"Value") then
            g_openTips(string.format(g_getStrById(2220),g_tab("TAB_GlobleValue",10145,"Value") ))
            return 
        end
    end
    g_openUIBySouceType(self.selectItem.data.Sourse)
end

function UISpaceFigure:onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_PLAYER_CHANGE_APPEARANCE_RESP then
        if reader.returncode == 0 then
            self.isFirstIn = true
            if self.selectPage == 2 then
                self.selectHeadFram = self.selectItem
            end
            self.selectItem = nil
            self:changeType({index = self.selectPage})
            if self.currItem and self.selectPage ~= 4 and self.selectPage ~= 3 then
                -- g_seekWidgetByName(self.currItem,"Image_using"):hide()
                -- g_seekWidgetByName(self.selectItem,"Image_using"):show()
                -- self.currItem = self.selectItem
            end
           
            if self.selectPage == 1 then
                g_showTipsById(1089)
            else
                g_showTipsById(1090)    
            end
            
        end
    elseif msgId == msg_pb.MSGID_PLAYER_UNLOCK_FRAME_RESP then
        print(reader)
        if reader.returncode ==  0 then
            self.selectHeadFramConfigid = self.selectItem.data.id
            
            self:drawHeadFram() 
            g_showListTips(1104)
        end
    elseif msgId ==  msg_pb.MSGID_PLAYER_APPEARANCE_DELETE_RESP then
        if reader.returncode == 0 then
            self.isFirstIn = true
            self:changeType({index = self.selectPage})
        end   
    elseif msgId == msg_pb.MSGID_PLAYER_UPDATE_APPEARANCE_RESP then
        if reader.returncode == 0 then
            self.isFirstIn = true
            self:changeType({index = self.selectPage})
        end 
    end
end

return UISpaceFigure