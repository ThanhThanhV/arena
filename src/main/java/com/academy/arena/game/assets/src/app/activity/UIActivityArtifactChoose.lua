local UIActivityArtifactChoose = class("UIActivityArtifactChoose",UIBase)

function UIActivityArtifactChoose:onInit( ... )
    self.csbPath = "res/ccs/UIActivityArtifactChoose.csb"
    self:createNode()
    self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.Button_back = g_seekWidgetByName(self._root,"Button_back",handler(self,self.close))
    self.Button_sure = g_seekWidgetByName(self._root,"Button_sure",handler(self,self.choseAward))
    self.ListView_reward = g_seekWidgetByName(self._root,"ListView_reward")
    self.currBigIndex = self._args.currBigIndex
    self.data = self._args.data
    self.Panel_reward = g_seekWidgetByName(self._root,"Panel_reward")
    g_loadTextureByCode(self.nodes.Image_title, "res/icon/UITitle/title_44.png", self)
    
    if self._args.uiFrom == "UIActivityTurntable" then
        self.nodes.Text_title:hide()
    else
        self.nodes.Text_title:show()
    end
    self:initData()
    self:drawUI()
end
function UIActivityArtifactChoose:actionsCallBackEventBase(frame)
	local eventName = frame:getEvent()  
    dump(eventName)
    if  eventName == "over" then
        
    end  
end
function UIActivityArtifactChoose:initData()
    local data = {}
    if self._args.uiFrom == "UIActivityTurntable" then
        for i,v in ipairs(self.data) do
            local sdata = {}
            sdata.configid = v.configid
            sdata.count = v.count
            table.insert( data,sdata )
        end
    else
        for i,v in ipairs(self.data) do
            local sdata = {}
            sdata.configid = v.award[1].configid
            sdata.count = v.award[1].count
            sdata.progress = v.progress
            sdata.index = v.index
            table.insert( data,sdata )
        end
    end
    self.data = self:merge(data)
    dump(self.data)
end

function UIActivityArtifactChoose:merge( data )
    local function generateIndex( ty )
        assert(type(ty) == "number")
    	return ty * 1000000  
    end
    -- 合并
    local temp = {}
    local tempx = {}
    local pos = 0
    for i, v in ipairs(data) do
        local index = generateIndex( v.configid)
        local p = temp[index]
        -- dump(p)
        if p and tempx[p].count == v.count then
            local re = tempx[p]
            table.insert( re.progress, v.progress )
            table.insert( re.index, v.index )
            re.count = v.count
        else
            table.insert(tempx,{configid = v.configid,count = v.count,progress = {v.progress},index = {v.index}})
            pos = pos + 1
            temp[index] = pos
        end
    end

    return tempx
end

function UIActivityArtifactChoose:drawUI( ... )
    local num = 4
	local boder = 0 
	local layout = nil
	local margin = self.ListView_reward:getItemsMargin()
	local allMargin = (#self.data - 1)*margin
	self.ListView_reward:removeAllItems()
	local _size = self.Panel_reward:getContentSize()
	local itemWidth = self.Panel_reward:getContentSize().width
	local itemHeight = self.Panel_reward:getContentSize().height
	local listViewWidth = self.ListView_reward:getContentSize().width
    for i, v in ipairs(self.data) do
        local item = self.Panel_reward:clone()

        if boder == 0 then
            boder = (listViewWidth - num*itemWidth) / (num )
        end

        if i % num  == 1 then
            layout = ccui.Layout:create()
            layout:setContentSize(listViewWidth,itemHeight)
        end

        local index = i%num
        if i % num == 0 then
            index = num
        end

        local addX = (itemWidth - item:getContentSize().width)/2 - 1
        local addY = (itemHeight - item:getContentSize().height)/2 + 1
        item:setPosition((index-1)*(itemWidth+ boder )+ addX,addY)

        local Image_choose = g_seekWidgetByName(item,"Image_choose"):hide()
        local Panel_item = g_seekWidgetByName(item,"Panel_item")
        local Text_times = g_seekWidgetByName(item,"Text_times"):show()
        local times = 0
        for _i,_v in ipairs(v.progress) do
            if _v == 0 then
                times = times + 1
            end
        end
        Text_times:setString(string.format( g_getStrById(2411),times ))
        g_setLabelScale(Text_times)

        local nitem = G_ItemAll:icon({configid = v.configid,netData = v})
        dump({configid = v.configid,netData = v})
        Panel_item:addChild(nitem)
        item.data = v
        layout:addChild(item)
        -- g_gray(nitem)
        if self._args.uiFrom == "UIActivityTurntable" then
            local Text_times = g_seekWidgetByName(item, "Text_times"):hide()
            self:addTouchEventListenerWithType(item,function ()
                g_openDlgWithName("UITipsItem", DlgManager._border, { configid = v.configid })
            end)
        else
            if times <= 0 then
                -- g_gray(item)
                nitem:setGray()
            else
                item:onTouch(function(event)
                    if event.name == "began" then
                        if not self.touchTime then
                            self.touchTarget = event.target
                            self.touchTime = g_now_time()
                        end
                        AudioUtils.playButtonEffect()
                    elseif event.name == "cancelled" then
                        self.touchTime = nil
                    elseif event.name == "ended" then
                        self.touchTime = nil
                        if g_manager:find('UISpaceHeroMessage') then
                        else
                            self:selectAward(event.target)
                        end
                    end
                end)
            end
        end
       
        if not layout:getParent() then
            self.ListView_reward:pushBackCustomItem(layout)
        end
        
	end
end
function UIActivityArtifactChoose:update()
    if self.touchTime and g_now_time() - self.touchTime > 1 then
        self.touchTime = nil
        local itemData = g_tab("TAB_Item",self.touchTarget.data.configid)
        if itemData.ItemType == 5001 then
            local heroData = {}
            for i,v in ipairs(g_tabSrc("TAB_StarModel")) do
                if itemData.HeroID == v.HeroId then
                    heroData = v
                    break
                end
            end
            g_openDlgWithName("UIHeroMessage",DlgManager._border,{heroData = heroData}, 999) 
        elseif itemData and itemData.ButtonType == 1 then
            local d = table.clone(itemData)
            d.configid = self.touchTarget.data.configid
            g_openDlgWithName("UITipsEquip",DlgManager._border,d)
        else
             if g_manager:find("UITipsItem") then
                local UITipsItem = g_openDlgWithNameMore("UITipsItem",DlgManager._border,self.touchTarget.data)
                UITipsItem.moreUIType = 5792421
            else
                g_openDlgWithName("UITipsItem",DlgManager._border,self.touchTarget.data)
            end
        end
    end
end
function UIActivityArtifactChoose:choseAward()
    if not self.selectItem then
        self:close()
        return 
    end
    local index = 0
    for i,v in ipairs(self.selectItem.data.progress) do
        if v == 0 then
            index = self.selectItem.data.index[i]
            xb = i
            break
        end
    end
    g_manager:find("UIActivityArtifactGift"):ChoseItem(index)
    self:close()
end

function UIActivityArtifactChoose:selectAward(sender)
    g_seekWidgetByName(sender,"Image_choose"):show()
    if self.selectItem and self.selectItem == sender then
        return 
    end
    if self.selectItem then
        g_seekWidgetByName(self.selectItem,"Image_choose"):hide()
    end
    self.selectItem = sender
end

return UIActivityArtifactChoose