local UIForceSynthetic = class("UIForceSynthetic",UIBase)

function UIForceSynthetic:initUI()
    display.loadSpriteFrames('res/plist/UIForcePreview.plist','res/plist/UIForcePreview.png')
    self.csbPath = "UI/Prefabs/UIForceSynthetic.prefab"
	self:createNode()
    self.data = self._args.data
end
function UIForceSynthetic:onInit()
    self:initUI()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    -- self.Slider_slippage = g_seekWidgetByName(self._root,"Slider_num_item"):GetComponent("Slider")
    self.Button_minus = g_seekWidgetByName(self._root,"Button_minus",handler(self,self.reduce))
    self.Button_add = g_seekWidgetByName(self._root,"Button_add",handler(self,self.add))
    self.Button_max = g_seekWidgetByName(self._root,"Button_max",handler(self,self.max))
    self.Button_Close = g_seekWidgetByName(self._root,"Button_Close",handler(self,self.comp))
    self.Button_Sure = g_seekWidgetByName(self._root,"Button_Sure",handler(self,self.oneKeyComp))
    self.Text_go = g_seekWidgetByName(self._root,"Text_go",handler(self,self.goToGet))
    self.Panel_slippage = g_seekWidgetByName(self.nodes.Panel_pro,"Panel_slippage")
	-- self.Slider_slippage.gameObject:setClickSlider(function(val)
    --     self.buyNum  = self.Slider_slippage.value
    --     self:setNum()
    --     self:upNumBtns()
	-- end)
    self.nodes.Image_no_list:show()
    self.nodes.ListView_item:hide()
    -- self.nodes.panel_crystal:hide()
    -- self.nodes.Image_arrow:hide()
    -- self.nodes.panel_crystal_next:hide()
    self.nodes.Panel_pro:hide()
    self.nodes.Panel_to:hide()
    self.nodes.Panel_no:show()
    self.orbData = {}
    for i, v in ipairs(ItemCache.itemInfo) do
        local data = g_tab("TAB_Item",v.configid)
        if data.ButtonType == 7 then
            local orb = orbmentCache.getOrbData(v.configid)
            if orb.Cost ~= 0 then
                local v_ = table.clone(v)
                v_.orb = orb
                table.insert(self.orbData ,v_)
            end
           
        end
    end
    self.btns = {}
    for i = 1, 4 do
        local btn = g_seekWidgetByName(self._root,"Button_type_"..i,handler(self,self.changeType))
        ExtendGameObject(btn)
        btn.index = i
        self:addReddot(self.__cname, btn, -10, -15, orbmentCache.gmesTypeComp, 1,i)
        table.insert(self.btns,btn)
    end
    self.btnAll = g_seekWidgetByName(self._root,"Button_type_all",handler(self,self.changeType))
    ExtendGameObject(self.btnAll)
    self.btnAll.index = 5
    table.insert(self.btns,self.btnAll)
    self:addReddot(self.__cname, self.btnAll, -10, -15, orbmentCache.gmesAllComp, 1,"")
    self:changeType({index = 5})
end

function UIForceSynthetic:DrawProgress(data,orb)
    self.maxNum = math.floor(data.count/orb.Cost)
    self.Panel_slippage.maxValue = self.maxNum
    self.minNum = 1
    self.buyNum = self.maxNum
    self.NothasMaxNum = false
    if self.maxNum == 0 then
        self.minNum = 0
        self.buyNum = 0
        self.NothasMaxNum = true
        self.maxNum = 1
    end
    print("---------------------->maxNum",self.maxNum)
    self.Panel_slippage.minValue = self.minNum
    self.Panel_slippage.value = self.maxNum
    self.slippage = {}
    self.slippage.max = math.floor(data.count/orb.Cost)
    
    self.slippage.cur = self.buyNum
    local size = self.nodes.Button_slippage:getContentSize()
    local iWidth = self.Panel_slippage:getContentSize().width/self.maxNum
    self.nodes.Button_slippage:addTouchEventListener(function(sender,_type)
        if _type == TOUCH_EVENT_BEGAN then
            AudioUtils.playButtonEffect()
            sender.canTouch = true
            sender.initTouchPos = sender:getTouchBeganPosition()
            self.nodes.Button_slippage.initPos = cc.p(self.nodes.Button_slippage:getPosition())
        elseif _type == TOUCH_EVENT_MOVED then
            local worldTouchX = sender:getTouchMovePosition().x
            local worldPanelX = self.Panel_slippage:convertToWorldSpace(cc.p(0, 0)).x
            local minOneWeiht = self.Panel_slippage:getContentSize().width / self.slippage.max
            if worldTouchX <= worldPanelX  then
                worldTouchX = worldPanelX 
            end
            if worldTouchX >= worldPanelX + self.Panel_slippage:getContentSize().width + minOneWeiht then
                worldTouchX = worldPanelX + self.Panel_slippage:getContentSize().width + minOneWeiht
            end
            self.nodes.Button_slippage:setPositionX(self.Panel_slippage:getPositionX() + (worldTouchX - worldPanelX))
            self.slippage.cur = math.floor((self.nodes.Button_slippage:getPositionX() - self.Panel_slippage:getPositionX()) / self.Panel_slippage:getContentSize().width * self.slippage.max)
            if self.slippage.cur <= 1 then
                self.slippage.cur = 1
            end
            if self.NothasMaxNum then
                self.slippage.cur = 0
            end
            self.Panel_slippage.value = self.slippage.cur
            self.buyNum  = self.slippage.cur
            self:setNum()
            self:upNumBtns()
            self:updateProgress()
        elseif _type == TOUCH_EVENT_ENDED then
        elseif _type == TOUCH_EVENT_CANCELED then
        end
    end)
    
    dump(self.nodes.Button_slippage:getPositionX())
end

function UIForceSynthetic:updateProgress()
    self.nodes.Button_slippage:setPositionX(math.floor(self.nodes.Panel_slippage:getPositionX() + (self.buyNum / self.maxNum) * self.nodes.Panel_slippage:getContentSize().width))
    self.nodes.LoadingBar_slippage:setPercent(self.buyNum / self.maxNum * 100)
end

function UIForceSynthetic:comp()
    if not self.compItemid then
        return g_showTipsById(1)
    end
    if not self.buyNum or self.buyNum < 1 then
        return g_showTipsById(14471)
    end
    local reader = orbment_pb.MSG_ORBMENT_GEMCOMPOSE_REQ()
    reader.itemid:append(self.compItemid)
    reader.count = math.floor(self.buyNum)
    NetWorkManager.sendMsg(msg_pb.MSGID_ORBMENT_GEMCOMPOSE_REQ,reader)
end

function UIForceSynthetic:oneKeyComp()
    local reader = orbment_pb.MSG_ORBMENT_GEMAUTO_REQ()
    if self.selectPage == 5 then
        for i = 1, 4 do
            reader.itemtype:append(i)
        end
    else
        reader.itemtype:append(self.selectPage)    
    end
    NetWorkManager.sendMsg(msg_pb.MSGID_ORBMENT_GEMAUTO_REQ,reader)
end

function UIForceSynthetic:initListViewGoods()
	self.ListView_item = self.nodes.ListView_item
    self.nodes.ListView_item:stopAllActions()
    self.nodes.ListView_item:removeAllChildren()
    local args = {
        parentUI = self, -- 父节点
        listView = self.nodes.ListView_item, -- 列表
        num = 5, --每行多少列
        datas = self.itemdata, --所有数据
        item = self.nodes.Panel_item, -- 需要多次创建的控件
        updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
        maxNum = #self.itemdata, --最大数据  应该跟datas 长度 一样
        itemAction = nil, -- 控件效果 有默认的
        parentLayer = nil, -- 默认参数 可以不传
        boder = nil, -- 默认参数 可以不传 会自动计算
        index = nil, -- 默认参数 可以不传 默认从1 开始
        haveAction = nil, -- 是否要动画
        showNum = 16 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
    }
    g_createListViewItemNew(args)
end

function UIForceSynthetic:changeType(sender)
    if self.selectPage and self.selectPage == sender.index then
        return
    end
    self.itemIndex = 0
    self.selectPage = sender.index
    self.itemdata = {}
    if self.selectPage == 5 then
        self.itemdata = self.orbData
    else
        for i, v in ipairs(self.orbData) do
            local orb = orbmentCache.allOrbData[v.configid]
            local v_ = table.clone(v)
            v_.orb = orb
            if orb.Type == self.selectPage then
                table.insert(self.itemdata,v_)
            end
        end    
    end   
    if not next(self.itemdata) then
        self.nodes.Image_no_list:show()
        self.nodes.ListView_item:hide()
        -- self.nodes.panel_crystal:hide()
        -- self.nodes.Image_arrow:hide()
        -- self.nodes.panel_crystal_next:hide()
        self.nodes.Panel_pro:hide()
        self.nodes.Panel_to:hide()
        self.nodes.Panel_no:show()
        g_gray(self.Button_Close,self.nodes.Text_close)
        g_gray(self.Button_Sure,self.nodes.Text_sure)
    else
        g_disGray(self.Button_Close,self.nodes.Text_close,cc.c3b(6,18,78))
        g_disGray(self.Button_Sure,self.nodes.Text_sure,cc.c3b(78,35,6))
        self.nodes.Panel_to:show()
        self.nodes.Panel_no:hide()
        table.sort(self.itemdata,function (a,b)
            return a.orb.Level < b.orb.Level
        end)
        self.nodes.Image_no_list:hide() 
        self.nodes.ListView_item:show()  
        -- self.ListView_item:SetListItemCount(#self.itemdata) 
    end 
   self:updateBtns()
   self:initListViewGoods()
end

function UIForceSynthetic:setNum()
    if not self.selectPage then
        return
    end
    g_seekWidgetByName(self.nodes.panel_crystal_next,"Text_crystal_num"):setString(math.floor(self.buyNum))
end

function UIForceSynthetic:updateBtns()
    for i, v in ipairs(self.btns) do
        if v.index == self.selectPage then
            g_seekWidgetByName(v,"Image_select"):show()
        else
            g_seekWidgetByName(v,"Image_select"):hide()    
        end
    end
end

function UIForceSynthetic:updateItem(item)
    local data = item.data
    UIBase:addTouchEventListenerWithType(item,handler(self,self.selectCys))
    local Image_select = g_seekWidgetByName(item,"Image_select")
    local Image_lock = g_seekWidgetByName(item,"Image_lock")
    Image_select:hide()
    Image_lock:hide()
    local nitem = G_ItemAll:icon({configid = data.configid,netData = data})
    item:addChild(nitem)
    ExtendGameObject(item)
    item.nitem = nitem
    if item.index == 1 then
        self:selectCys(item,data)
    end
    item:setZOrder(#self.itemdata - item.index)
    self.itemIndex = self.itemIndex + 1
    self:remReddot(item)
    self:addReddot(self.__cname, item, -10, -15, orbmentCache.gmesComp, 1,data.configid)
    if self.itemIndex == #self.itemdata then
        self:showReddot()
    end
end

function UIForceSynthetic:selectCys(sender,data)
    if self.selectItem and self.selectItem.nitem then
        self.selectItem.nitem:setSelect(false)
    end
    self.selectData = sender.data
    self.selectItem = sender
    self.selectItem.nitem:setSelect(true)
    self:drawCrystal(sender.data)
    self.nodes.ListView_item:show()
    self.nodes.panel_crystal:show()
    self.nodes.Image_arrow:show()
    self.nodes.panel_crystal_next:show()
    self.nodes.Panel_pro:show()
end

function UIForceSynthetic:openTips(sender,data)
    dump(sender.data)
    g_openDlgWithName("UITipsGems", nil, {grid = orbmentCache.getOrbData(sender.data.ItemID)})
end

function UIForceSynthetic:drawCrystal(data)
    local Text_crystal_num = g_seekWidgetByName(self.nodes.panel_crystal,"Text_crystal_num")
    -- local Image_crystal_item = g_seekWidgetByName(self.nodes.panel_crystal,"Image_crystal_item",handler(self,self.openTips),data.orb)
    local Image_crystal_item = g_seekWidgetByName(self.nodes.panel_crystal,"Image_crystal_item",handler(self,self.openTips))
    Image_crystal_item.data = data.orb
    local Text_crystal_lv = g_seekWidgetByName(self.nodes.panel_crystal,"Text_crystal_lv")
    local Image_item_bg = g_seekWidgetByName(self.nodes.panel_crystal,"Image_item_bg")
    self:loadIcon(Image_crystal_item,"Item","item_"..data.orb.info.Icon)
    -- g_showItemTips(Image_crystal_item,{configid = data.info.Icon})
    local color = g_tab("TAB_Color",data.orb.info.Quality+1,"s_Color")
    Image_item_bg:loadTexture('quality_bg_'..data.orb.info.Quality..'.png',1)
    local orb = orbmentCache.getOrbData(data.configid)
    Text_crystal_num:setString(data.count.."/"..orb.Cost)
    if math.floor(data.count/orb.Cost) <= 0 then
        Text_crystal_num:setColor(cc.c3b(255,68,68))
    else
        Text_crystal_num:setColor(cc.c3b(20,150,32))    
    end
    Text_crystal_lv:setString(orb.s_Name)
    g_setLabelScale(Text_crystal_lv)
    Text_crystal_lv:setColor(g_convertColor(color))
    local nextData = orbmentCache.getOrbData(orb.u_Get[1][1])
    local Text_crystal_num = g_seekWidgetByName(self.nodes.panel_crystal_next,"Text_crystal_num")
    -- local Image_crystal_item = g_seekWidgetByName(self.nodes.panel_crystal_next,"Image_crystal_item",handler(self,self.openTips),nextData)
    local Image_crystal_item = g_seekWidgetByName(self.nodes.panel_crystal_next,"Image_crystal_item",handler(self,self.openTips))
    Image_crystal_item.data = nextData
    local Text_crystal_lv = g_seekWidgetByName(self.nodes.panel_crystal_next,"Text_crystal_lv")
    local Image_item_bg = g_seekWidgetByName(self.nodes.panel_crystal_next,"Image_item_bg")
    Text_crystal_num:setString(math.floor(data.count/orb.Cost))
    Text_crystal_lv:setString(nextData.s_Name)
    g_setLabelScale(Text_crystal_lv)
    local color = g_tab("TAB_Color",nextData.info.Quality+1,"s_Color")
    Text_crystal_lv:setColor(g_convertColor(color))
    local itemData = g_tab("TAB_Item",nextData.ItemID)
    self:loadIcon(Image_crystal_item,"Item","item_"..itemData.Icon)
    Image_item_bg:loadTexture('quality_bg_'..nextData.info.Quality..'.png',1)
    -- g_showItemTips(Image_crystal_item,{configid = nextData.ItemID})
    self.compItemid = data.configid
    self:DrawProgress(data,orb)
    self:upNumBtns()
end

function UIForceSynthetic:reduce()
    self.buyNum = self.buyNum - 1
    if self.buyNum <= 0  and self.maxNum ~= 0 then
        self.buyNum = 1
        g_showTipsById(1100)
    end 
    self.Panel_slippage.value = self.buyNum
    self:setNum()
    self:upNumBtns()
end

function UIForceSynthetic:add( ... )
    self.buyNum = self.buyNum + 1
    if self.buyNum > self.maxNum and self.maxNum ~= 0 then
       self.buyNum = self.maxNum    
       g_showTipsById(1101)
    end
    self.Panel_slippage.value = self.buyNum
    self:setNum()
    self:upNumBtns()
end

function UIForceSynthetic:max()
    self.buyNum = self.maxNum
    self.Panel_slippage.value = self.buyNum
    self:setNum()
    self:upNumBtns()
end
function UIForceSynthetic:upNumBtns()
    self:updateProgress()
    g_disGray(self.Button_minus)
    g_disGray(self.Button_add)
    g_disGray(self.Button_max)  
    if self.buyNum <= 1 then
        g_gray(self.Button_minus)
    end
    if not self.buyNum or self.NothasMaxNum then
        g_gray(self.Button_minus)
        g_gray(self.Button_max) 
        g_gray(self.Button_add)
        return
    end
    if self.maxNum <= self.buyNum  then
        g_gray(self.Button_max) 
        g_gray(self.Button_add)
    end
end    

function UIForceSynthetic:onMessage(msgid,reader)
    if msgid == msg_pb.MSGID_ORBMENT_GEMAUTO_RESP    then
        if reader.returncode == 0 then
            local func = function()
                g_award(reader)
                self.orbData = {}
                for i, v in ipairs(ItemCache.itemInfo) do
                    local data = g_tab("TAB_Item",v.configid)
                    if data.ButtonType == 7 then
                        local orb = orbmentCache.getOrbData(v.configid)
                        if orb.Cost ~= 0 then
                            local v_ = table.clone(v)
                            v_.orb = orb
                            table.insert(self.orbData ,v_)
                        end
                       
                    end
                end
                self.itemdata = {}
                if self.selectPage == 5 then
                    self.itemdata = self.orbData
                else
                    for i, v in ipairs(self.orbData) do
                        local orb = orbmentCache.allOrbData[v.configid]
                        local v_ = table.clone(v)
                        v_.orb = orb
                        if orb.Type == self.selectPage then
                            table.insert(self.itemdata,v_)
                        end
                    end    
                end  
                -- self.ListView_item:SetListItemCount(#self.itemdata) 
                self:initListViewGoods()
            end
            ExtendGameObject(self.nodes.panel_crystal_next)
            func()
            -- if not pcall(function() local isExist = self.nodes.panel_crystal_next.effect end) then
            --     GameEffect.createEffect(self,246,function(obj)
            --         self.nodes.panel_crystal_next:addChild(obj)
            --         self.nodes.panel_crystal_next.effect = obj
            --         -- obj:setScale(1)
            --         -- obj:setPosition(0,0)
            --         GameEffect.setAnimation(obj,0,"animation",false,func)
            --     end)
            -- else
            --     GameEffect.setAnimation(self.nodes.panel_crystal_next.effect,0,"animation",false,func)
            -- end        
        end
    elseif msgid == msg_pb.MSGID_ORBMENT_GEMCOMPOSE_RESP then
        g_award(reader)
        self.orbData = {}
        for i, v in ipairs(ItemCache.itemInfo) do
            local data = g_tab("TAB_Item",v.configid)
            if data.ButtonType == 7 then
                local orb = orbmentCache.getOrbData(v.configid)
                if orb.Cost ~= 0 then
                    local v_ = table.clone(v)
                    v_.orb = orb
                    table.insert(self.orbData ,v_)
                end
               
            end
        end
        self.itemdata = {}
        if self.selectPage == 5 then
            self.itemdata = self.orbData
        else
            for i, v in ipairs(self.orbData) do
                
                if v.orb.Type == self.selectPage then
                    table.insert(self.itemdata,v)
                end
            end    
        end  
        -- self.ListView_item:SetListItemCount(#self.itemdata) 
        self:initListViewGoods()
    end
end
function UIForceSynthetic:goToGet()
    g_openUIBySouceType(174)
end

return UIForceSynthetic
