--[[
-- yh
]]
local LoopPageTurn = class("LoopPageTurnClass")

function LoopPageTurn:ctor(parent, scroll_view, child_node, node_panel, item_number, delay_time , createFunc , updateFunc, child_node_list)
    self.scroll_view = scroll_view
    self.child_node = child_node
    self.node_panel = node_panel
    self.item_number = item_number
    self.delay_time = delay_time
    self.createFunc = createFunc
    self.updateFunc = updateFunc
    self.parent = parent
    self.child_node_list = child_node_list
    -- print("=====self.createFunc========",self.createFunc)
    self:initDisplayed()
end


function LoopPageTurn:addTouchEventListener(btn,func,isPlay)
    local  function buttonFunc (sender,eventType)
        if func then 
            func(sender,eventType)
        end 
    end    
    btn:setTouchEnabled(true)   
    btn:addTouchEventListener(buttonFunc)
end 


function LoopPageTurn:initDisplayed()

    self:addTouchEventListener(self.scroll_view, function(sender, state)
        local event = {}
        local pos
        if state == 0 then
            event.name = "began"
            pos = sender:getTouchBeganPosition()
        elseif state == 1 then
            event.name = "moved"
            pos = sender:getTouchMovePosition()
        elseif state == 2 then
            event.name = "ended"
            pos = sender:getTouchEndPosition()
        else
            event.name = "cancelled"
            pos = sender:getTouchMovePosition()
        end
        event.target = sender
        event.x = pos.x
        event.y = pos.y
        self:_onScrollDisplayed(event)
    end)
    self._items = {}
    self._imgDots = {}
    self._curIdx = 2
    self._curIndex = 1
    self._isDisplayedRest = true
    for i = 1 , self.item_number do
        if i == 1 then
            self._items[i] = self:_createDisplayed(self.item_number)
        else
            self._items[i] = self:_createDisplayed(i - 1)
        end

    end

    -- dump(self._items,"dsdasdsa",100)

    if node_panel ~= nil then
        for i=1,self.item_number do
            self._imgDots[i] = cc.Sprite:create()
            self._imgDots[i]:setPosition(cc.p( node_panel:getContentSize().width/self.item_number * i , node_panel:getContentSize().height ))
            node_panel:addChild(self._imgDots[i])
        end
    end
    local sz = self.scroll_view:getContentSize()
    if #self._items == 1 then
        for i, v in ipairs(self._items) do
            v:setPosition(0, 0)
            self.scroll_view:addChild(v)
        end
        self.scroll_view:setBounceEnabled(false)
        self.scroll_view:setTouchEnabled(false)
    else
        for i, v in ipairs(self._items) do
            v:setPosition(sz.width * (i - 1), 0)
            self.scroll_view:addChild(v)
        end
    end

    self:_makeDisplayedAuto()
end

function LoopPageTurn:_createDisplayed(index)
    -- print("======self.child_node===",self.child_node)
    local child_node = nil
    if self.child_node == nil then
       child_node = self.child_node_list[index]:clone():show()
    else
       child_node = self.child_node:clone():show()
    end
    child_node.index = index
    self.createFunc(self.parent,child_node)
    return child_node
end

function LoopPageTurn:_makeDisplayedAuto()
    if #self._items == 1 then
        return
    end
    
    self:runAuto()
end

function LoopPageTurn:setMoveOverFunc(func)
    self._moveOverFunc = func
end 

function LoopPageTurn:runAuto()
    self.scroll_view:stopAllActions()
    local ca = cc.CallFunc:create(function ( ... )
        local _curIdx = 0
        if self._curIdx + 1 > self.item_number then
            _curIdx = 1
        else
            _curIdx = _curIdx + 1
        end
        self:_moveDisplayedTo(_curIdx)
    end)
    local de = cc.DelayTime:create(self.delay_time or 1)
    local seq = cc.Sequence:create(ca,de)
    local rpeatForever = cc.RepeatForever:create(seq)
    self.scroll_view:runAction(rpeatForever)
end 

function LoopPageTurn:stopRun()
    self.scroll_view:stopAllActions()
end 


function LoopPageTurn:_updateDisplayedIndex(item, index)
    if index < 1 then
        index = self.item_number
    elseif index > self.item_number then
        index = self.item_number
    end

    -- item.index = index
    self.updateFunc(self.parent,item)
end

function LoopPageTurn:_onScrollDisplayed(event)
    if event.name == "began" then
        self._touchPoint = event
        self._isMoving = false
    elseif event.name == "moved" then
        local offsetX = event.x - self._touchPoint.x
        self._righting = offsetX >= 0
        self._touchPoint = event
        table.walk(self._items, function(item)
            item:setPositionX(item:getPositionX() + offsetX)
        end)
        self._isMoving = true
    elseif event.name == "ended" or event.name == "cancelled" then
        if not self._isMoving then
            return
        end

        self:_makeDisplayedAuto()

        if not self._isDisplayedRest then
            self:_autoResetDisplayed()
        end

        local startIndex = self._righting and #self._items or 1
        local endIndex = self._righting and 1 or #self._items
        local step = self._righting and -1 or 1
        local compare = function(item)
            if self._righting then
                return item:getPositionX() <= 0
            else
                return item:getPositionX() >= 0
            end
        end

        for i = startIndex, endIndex, step do
            local v = self._items[i]
            if compare(v) then
                self:_moveDisplayedTo(i)
                return
            end
        end

        if self._righting then
            self:_moveDisplayedTo(1)
        else
            self:_moveDisplayedTo(#self._items)
        end
    end
end

function LoopPageTurn:_moveDisplayedTo(idx)
    self._curIdx = idx
    -- print("===idx===",idx)
    -- dump(self._items,"dsdasdsa",100)
    self._curIndex = self._items[idx].index
    -- print("===_curIndex===",self._curIndex)
    for i, v in ipairs(self._imgDots) do
        v:setVisible(i == self._curIndex)
    end

    local offset = -self._items[idx]:getPositionX()
    if offset == 0 then
        return
    end

    self._isDisplayedRest = false
    table.walkAll(self._items, function(item, nextCallback)
        item:stopAllActions()
        local ac = cc.MoveBy:create(0.25,cc.p(offset,0))
        local cb = cc.CallFunc:create(nextCallback)
        local se = cc.Sequence:create(ac,cb)
        item:runAction(se)
    end, function()
        self._isDisplayedRest = true
        self:_autoResetDisplayed()
    end)
end

function LoopPageTurn:_autoResetDisplayed()
    local sz = self.scroll_view:getContentSize()
    if self._curIdx == self.item_number then
        self._items[1]:setPositionX(self._items[self.item_number]:getPositionX() + sz.width)
        self:_updateDisplayedIndex(self._items[1], self._items[self.item_number].index + 1)

        table.insert(self._items,self.item_number + 1,self._items[1])
        table.remove(self._items,1)
       
    elseif self._curIdx == 1 then
        self._items[self.item_number]:setPositionX(self._items[1]:getPositionX() - sz.width)
        self:_updateDisplayedIndex(self._items[self.item_number], self._items[1].index - 1)

        table.insert(self._items,1,self._items[self.item_number])
        table.remove(self._items, self.item_number + 1)
    end

    if self._moveOverFunc then
        local index = self:getCurPageIndex() 
        if index > 0 then
            self._moveOverFunc(index)
        end
    end 
end

function LoopPageTurn:getCurPageIndex()
    for _, node in ipairs(self._items) do
        if node:getPositionX() == 0 then
            return node.index
        end 
    end

    return -1
end

return LoopPageTurn