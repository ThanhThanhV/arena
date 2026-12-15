--
-- Author: lxx
-- Date: 2019-03-13 10:37:07
-- 新手引导

local gameGuild = class(gameGuild, function()
	return cc.Layer:create()
end)


function gameGuild:ctor(...)
	self.args = {...}
	-- dump(self.args)
	self:useGrayLayer(self.args[2].dlg, self.args[2].nodeList, self.args[2].opacity)
	self.parent = self.args[2].dlg
	self.callback = self.args[2].callback
    self.isOpenScroll = self.args[2].isOpenScroll
    self.data = self.args[2].data
    self.parentUIName = self.args[2].parentUIName
    self.isDone = false
    

    --如果是营地  需要特殊处理一下  旋转到指定的位置
    local node = self.args[2].nodeList[1]
    if self.parent.__cname == "UICamp" then
        print("===========UICamp================",self.parent.__cname,node:getName())
        g_jumpToCampFunc(node:getName())
    elseif self.parent.__cname == "UISpriteBag" then--精灵背包特殊处理
        local _data = self.data.u_OtherSetting
        if _data[1] and _data[1] == 1 then
            local configId = _data[2][1]
            g_manager:find("UISpriteBag"):setFirstConfigId(configId)
        end
    elseif self.parent.__cname == "UISprite" then--精灵升星特殊处理
        local _data = self.data.u_OtherSetting
        if _data[1] and _data[1] == 2 then
            local configList = _data[2]
            g_manager:find("UISprite"):setStarUpFirstConfigId(configList)
        end

    end

end


function gameGuild:onTouchBeganFunc(touch, event)
    if not g_manager:find(self.parentUIName) then
        DlgManager:exitGuideDlg()
        return
    end

    local locationInNode = touch:getLocation()
    local fightPos
    for i, v in ipairs(self.nodeList) do
        local node = self.nodeList[i]
        if node and node.getContentSize and node.getParent and node:getParent() then
            local s = node:getContentSize()
            local pos = node:convertToWorldSpace(cc.p(self.parent:getPosition()))

            fightPos = cc.p(pos.x+s.width/2, pos.y+s.height/2)
            local rect = cc.rect(pos.x, pos.y, s.width, s.height)  
            if cc.rectContainsPoint(rect, locationInNode) then
                if node:getDescription() == "Button" then
                    self.touchListener:setSwallowTouches(true)
                elseif node:getDescription() == "Layout" then
                    self.touchListener:setSwallowTouches(false)      
                else
                    self.touchListener:setSwallowTouches(false)
                end
                self.isTouchStart = true
                return true
            end

        end

    end


    if self.data.EffectID > 0 and fightPos then
        if self.effectNode then
            self.effectNode:removeFromParent()
            self.effectNode = nil
        end

        local endFunc = function()
            self.effectNode = nil
        end

        self.effectNode = g_playUIeffect(1065, nil, endFunc, true, -1)
        self.effectNode:setPosition(fightPos.x+self.data.u_EffectCoordinate[1], fightPos.y+self.data.u_EffectCoordinate[2])
        self:addChild(self.effectNode)

        self.touchNum = self.touchNum or 0
        self.touchNum = self.touchNum + 1
        print(self.touchNum)
        if  self.touchNum >= 5 then
            self:openSureAgain()
            self.touchNum = 2
        end
    end

    self.touchListener:setSwallowTouches(true)
    return true
end


function gameGuild:onTouchMovedFunc(touch, event)
    if not g_manager:find(self.parentUIName) then
        DlgManager:exitGuideDlg()
        return
    end

    if not self.isOpenScroll then
        self.touchListener:setSwallowTouches(true)
    end

    return true
end


-- self.nodeList
function gameGuild:onTouchEndFunc(touch, event)
    if not g_manager:find(self.parentUIName) then
        DlgManager:exitGuideDlg()
        return
    end
    -- self.touchListener:setSwallowTouches(false)
    -- if true then
    --     return true
    -- end
    

    local locationInNode = touch:getLocation()
    if not self.isOpenScroll then
        for i, v in ipairs(self.nodeList) do
            local node = self.nodeList[i]
            if node and node.getContentSize and node.getParent and node:getParent() then
                 local s = node:getContentSize()
                local pos = node:convertToWorldSpace(cc.p(self.parent:getPosition()))
                local rect = cc.rect(pos.x, pos.y, s.width, s.height)  
                if cc.rectContainsPoint(rect, locationInNode) then
                    if not self.isTouchStart then
                        self.touchListener:setSwallowTouches(true)
                        return true
                    end
                    
                    if 0 == self.data.Response then--不响应  直接过引导
                        self.touchListener:setSwallowTouches(true)
                        self.isDone = true
                        if self.callback then
                            g_scheduleNodeAction(self, function()
                                self.callback() 
                            end, 0.1, false)
                            
                        end
                        return true
                    end

                    if node:getDescription() == "Button" then
                        self.touchListener:setSwallowTouches(true)
                        if node.touchFuncCallBack then
                            node.touchFuncCallBack(node)
                            self.isDone = true
                            if self.callback then
                                self.callback() 
                            end

                        end 
                    elseif node:getDescription() == "Layout" then
                        self.touchListener:setSwallowTouches(false)
                        if self.isDone then
                            self:openSureAgain()
                            return
                        end

                        self.isDone = true
                        self:layoutFunc()
                    else
                        self.touchListener:setSwallowTouches(false)
                        self.isDone = true
                        if self.callback then
                            self.callback() 
                        end
                    end
                    
                    return true
                end
            end
        end
        self.touchListener:setSwallowTouches(true)
    else
        self.touchListener:setSwallowTouches(false)
    end    

    return true
end


function gameGuild:layoutFunc()
    -- if g_tab("TAB_RookieGuideSpecial", 26, "GuideID") == G_BEGINNER_GUIDE_ID then
    --     g_manager:find("UIShop"):
    -- else

    if self.callback then
        self.callback() 
    end
end

function gameGuild:openSureAgain()
    -- local jumpFunc = function()
    --     --  跳过引导
    --     for i,v in ipairs(g_tabSrc("TAB_RookieGuidLv")) do
    --         local toJumpId = v.toJumpId
    --         local toOverId = v.toOverId
    --         if G_BEGINNER_GUIDE_ID >= toJumpId and G_BEGINNER_GUIDE_ID <= toOverId then
    --             local reader = player_pb.MSG_PLAYER_GUIDID_REQ()
    --             reader.guidid = 0
    --             reader.guidid2 = g_setFinishByIndex(G_MARK_GUIDE, v.id)
    --             NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_GUIDID_REQ, reader)
    --             G_BEGINNER_GUIDE_ID = 0   --把值设为0
    --             G_MARK_GUIDE = reader.guidid2
    --             g_manager:getStudyLayer():removeAllChildren()
    --         end
    --     end
    -- end

    -- local str = g_getStrById(1140)
    -- g_openDlgWithName("UISureAgainCommon", DlgManager._tips):setData(str, jumpFunc)

end


function gameGuild:useGrayLayer(parent, nodeList, opacity)
	self.nodeList = nodeList
	local clippingNode = cc.ClippingNode:create()
	self:addChild(clippingNode)
	clippingNode:setInverted(true)
    clippingNode:setAlphaThreshold(0.05)
    
    --2.被裁剪的层
    local grayColor = cc.c3b(0, 0, 0)
    local grayLayer = cc.LayerColor:create(grayColor)
    grayLayer:setOpacity(opacity)  --opacity  设置成0 关闭裁剪
    clippingNode:addChild(grayLayer)
    
    --3.镂空模型
    local stencil = cc.Node:create()
    clippingNode:setStencil(stencil)

    --镂空具体的区域
    for i, v in ipairs(nodeList) do
        local node = nodeList[i]
        local pos = node:convertToWorldSpace(cc.p(parent:getPosition()))
        local layer = cc.LayerColor:create(grayColor, node:getContentSize().width, node:getContentSize().height)
        layer:setPosition(pos)
        stencil:addChild(layer)
        self.fightPos = pos
        if opacity > 0 then
            local addW = node:getContentSize().width
            local addH = node:getContentSize().height
            local angle1 = ccui.ImageView:create("common (329).png", 1)
            angle1:setRotation(0)
            angle1:setAnchorPoint(0.5, 0.5)
            angle1:setPosition(pos.x, pos.y+addH)
            self:addChild(angle1)
            local angle2 = ccui.ImageView:create("common (329).png", 1)
            angle2:setRotation(90)
            angle2:setAnchorPoint(0.5, 0.5)
            angle2:setPosition(pos.x+addW, pos.y+addH)
            self:addChild(angle2)
            local angle3 = ccui.ImageView:create("common (329).png", 1)
            angle3:setRotation(180)
            angle3:setAnchorPoint(0.5, 0.5)
            angle3:setPosition(pos.x+addW, pos.y)
            self:addChild(angle3)
            local angle4 = ccui.ImageView:create("common (329).png", 1)
            angle4:setRotation(270)
            angle4:setAnchorPoint(0.5, 0.5)
            angle4:setPosition(pos.x, pos.y)
            self:addChild(angle4)
        end

    end

    -- --事件触摸   EVENT_TOUCH_ENDED
    local touchListener = cc.EventListenerTouchOneByOne:create()
    touchListener:registerScriptHandler(handler(self, self.onTouchBeganFunc),cc.Handler.EVENT_TOUCH_BEGAN )
    touchListener:registerScriptHandler(handler(self, self.onTouchMovedFunc),cc.Handler.EVENT_TOUCH_MOVED )
    touchListener:registerScriptHandler(handler(self, self.onTouchEndFunc),cc.Handler.EVENT_TOUCH_ENDED )
    -- touchListener:registerScriptHandler(handler(self, self.onTouchCancelFunc),cc.Handler.EVENT_TOUCH_CANCELLED )

    
    cc.Director:getInstance():getEventDispatcher():addEventListenerWithSceneGraphPriority(touchListener, self)
    self.touchListener = touchListener
end

return gameGuild
