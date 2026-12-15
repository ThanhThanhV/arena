local DlgManager = class("DlgManager", cc.Scene)



DlgManager._bg = 100
DlgManager._view = 200
DlgManager._ui = 300
DlgManager._window = 400
DlgManager._border = 500
DlgManager._study = 600
DlgManager._tips = 700
DlgManager._touchLayer = 1000

DlgManager.uiTables = {}

function DlgManager:ctor()
	self:init()
	self:enableNodeEvents()
	DlgManager.push_handler = cc.Director:getInstance():getScheduler():scheduleScriptFunc(function()

	end, 0.5,false)
end

function DlgManager:init()
	self:addBgImg()
	DlgManager[DlgManager._bg] = cc.Layer:create()
	DlgManager[DlgManager._view] = cc.Layer:create()
	DlgManager[DlgManager._ui] = cc.Layer:create()
	DlgManager[DlgManager._window] = cc.Layer:create()
	DlgManager[DlgManager._border] = cc.Layer:create()
	DlgManager[DlgManager._study] = cc.Layer:create()
	DlgManager[DlgManager._tips] = cc.Layer:create()
	DlgManager[DlgManager._touchLayer] = cc.Layer:create()

	self:addChild(DlgManager[DlgManager._bg],DlgManager._bg)
	self:addChild(DlgManager[DlgManager._view],DlgManager._view)
	self:addChild(DlgManager[DlgManager._ui],DlgManager._ui)
	self:addChild(DlgManager[DlgManager._window],DlgManager._window)
	self:addChild(DlgManager[DlgManager._border],DlgManager._border)
	self:addChild(DlgManager[DlgManager._study],DlgManager._study)
	self:addChild(DlgManager[DlgManager._tips],DlgManager._tips)
	self:addChild(DlgManager[DlgManager._touchLayer],DlgManager._touchLayer)

	
	self:initTouchLayer()
	display.runScene(self)
end

function DlgManager:initTouchLayer()
 	self._touchRoot = cc.CSLoader:createNode(g_getdecode("res/ccs/TouchLayer.csb"))
    local root = g_seekWidgetByName(self._touchRoot,"Panel_root")
    -- self._touchRoot:removeFromParent()
    -- local sec = 0.07
    g_tou_top_layer = ccui.Layout:create()
    g_tou_top_layer:setContentSize(root:getContentSize())
    root:addChild(g_tou_top_layer)
    g_tou_top_layer:setTouchEnabled(false)

    self.lastTouchClock = self.lastTouchClock or 0
    root:addTouchEventListener(function(sender,_type)
    	if _type == TOUCH_EVENT_BEGAN then
    		self.touchClock = os.clock()--socket.gettime()
			local touchPos = sender:getTouchBeganPosition()
			-- local effect = g_playUIeffect(12,nil,nil,false,-1)
			-- effect:setPosition(touchPos)
			-- effect:setRotation(math.random(0,360))
			-- self._touchRoot:addChild(effect)	
			if GameEffect then
				local effect = GameEffect.createEffect(nil,4,23,nil,nil,true,false)
				effect:addTo(self._touchRoot)
				effect:setScale(0.5)
				effect:setPosition(touchPos)
				effect:setRotation(math.random(0,360))
				effect:setAnimation(0,"animation",false)
			end
			if not g_tou_top_layer:isTouchEnabled() then
				local delay = cc.DelayTime:create(0.1)
				local cal = cc.CallFunc:create(function ()
					g_tou_top_layer:setTouchEnabled(false)
				end)
				local seq = cc.Sequence:create(delay,cal)
				g_tou_top_layer:stopAllActions()
				g_tou_top_layer:setTouchEnabled(true)	
				g_tou_top_layer:runAction(seq)
			end
    	elseif _type == TOUCH_EVENT_MOVED then
    -- 		if socket.gettime() - sec > self.touchClock then
				-- self.touchClock = os.clock()--socket.gettime()
    -- 			local touchPos = sender:getTouchMovePosition()
				-- local effect = g_playUIeffect(12,nil,nil,false,-1)
				-- effect:setPosition(touchPos)
				-- effect:setRotation(math.random(0,360))
				-- self._touchRoot:addChild(effect)
    		-- end
    	elseif _type == TOUCH_EVENT_ENDED then
    		
    	elseif _type == TOUCH_EVENT_CANCELED then
    		root:setSwallowTouches(false)
    	end

    end)
    root:setSwallowTouches(false)
    DlgManager[DlgManager._touchLayer]:addChild(self._touchRoot)
end

function DlgManager:addBgImg()
	local mlayer = cc.EdgeMaskLayer:create()
	self:addChild(mlayer,-1)
	local glView = cc.Director:getInstance():getOpenGLView()
	local framesize = glView:getFrameSize()
	local rect = glView:getViewPortRect()
	
	local scaleX = framesize.width / display.width
	local scaleY = framesize.height / display.height
 	local sizeW = (framesize.width - rect.width)/2/scaleX
 	local sizeH = (framesize.height - rect.height)/2/scaleY
 	-- print("==scaleX=",scaleX,scaleY)
	-- if scaleX / scaleY <= 1 then
	-- 	local border = (framesize.height - rect.height)/2
	-- 	local imgTop = g_createImage("res/images/bg_height.png")
	-- 	imgTop:setPosition(display.width/2,(framesize.height - border)/scaleY -1):setAnchorPoint(0.5, 0)
	-- 	mlayer:addChild(imgTop)

	-- 	local imgBottom = g_createImage("res/images/bg_height.png")
	-- 	imgBottom:setScaleY(-1)
	-- 	imgBottom:setPosition(display.width/2,(framesize.height - rect.height- border)/scaleY +1):setAnchorPoint(0.5, 0)
	-- 	mlayer:addChild(imgBottom)
	-- else
	-- 	local border = (framesize.width - rect.width)/2
	-- 	local imgLeft = g_createImage("res/images/bg_width.png")
	-- 	imgLeft:setPosition((framesize.width - rect.width- border)/scaleX +1,  display.height / 2):setAnchorPoint(1, 0.5)
	-- 	mlayer:addChild(imgLeft)

	-- 	local imgRight = g_createImage("res/images/bg_width.png")
	-- 	imgRight:setScaleX(-1)
	-- 	imgRight:setPosition((framesize.width - border)/scaleX -2,  display.height / 2):setAnchorPoint(1, 0.5)
	-- 	mlayer:addChild(imgRight)
	-- end
end

function DlgManager:openNew(window,uiOrder,seedZorder)
	uiOrder = uiOrder or DlgManager._window
	seedZorder = seedZorder or 0

	DlgManager.uiTables[window.__cname] = window
	
	if DlgManager[uiOrder] == nil then
		DlgManager[DlgManager._window]:addChild(window,seedZorder)
	else
		DlgManager[uiOrder]:addChild(window,seedZorder)
	end
	g_dlgmager_openandclose = true
end

function DlgManager:openNewMore(window,uiOrder)
	uiOrder = uiOrder or DlgManager._window
	if DlgManager[uiOrder] == nil then
		DlgManager[DlgManager._window]:addChild(window)
	else
		DlgManager[uiOrder]:addChild(window)
	end
	g_dlgmager_openandclose = true
end

-- function DlgManager:findMore(className)
-- 	local tabUIs = {}
--     local orders = {100,200,300,400,500,600,700,1000}
--     for i,v in ipairs(orders) do
--         for k,ui in ipairs(DlgManager[v]:getChildren()) do
--             if ui and ui.onMessage and v.__cname == className then
--                 table.insert(tabUIs,ui)
--             end
--         end
--     end
-- 	return tabUIs
-- end

function DlgManager:closeWindow(window)
	if window == nil then
		return
	end
	local name = window.__cname or ""
	window:removeFromParent(g_need_clean_up)
	DlgManager.uiTables[name] = nil
	g_dlgmager_openandclose = true
end


function DlgManager:closeWindowByName(windowName)
	-- dump(DlgManager.uiTables)
	if windowName == "UIHook" then
		print(debug.traceback())
	end
	for i,v in ipairs({'UIMyHeroBag', 'UIMagic', 'UISupportMain', 'UISupport', 'UIGuildSkill', 'UIMagicMagically'}) do
		if v == windowName then
			g_handlerSyncHeroinfo()
			break
		end
	end
	if DlgManager.uiTables[windowName] == nil then
		return
	end
	print('[DlgManager] close DlgManager.uiTables[', windowName, ']', 'instance:', DlgManager.uiTables[windowName])
	DlgManager.uiTables[windowName]:stopAllActions()
	DlgManager.uiTables[windowName]:removeFromParent(g_need_clean_up)
	DlgManager.uiTables[windowName] = nil
	g_dlgmager_openandclose = true
	-- print("remove-------------------",DlgManager.uiTables[windowName])
	return true
end

function DlgManager:findMore(className,classType)
    local orders = {100,200,300,400,500,600,700,1000}
    for i,v in ipairs(orders) do
        for k,ui in ipairs(DlgManager[v]:getChildren()) do
            if ui and ui.__cname == className and classType == ui.moreUIType then
                return ui
            end
        end
    end
end

function DlgManager:findMoreAny(className)
    local orders = {100,200,300,400,500,600,700,1000}
    for i,v in ipairs(orders) do
        for k,ui in ipairs(DlgManager[v]:getChildren()) do
            if ui and ui.__cname == className then
                return ui
            end
        end
    end
end

function DlgManager:find(className)
	return DlgManager.uiTables[className]
end

function DlgManager:cleanUp(zorder)
	if not DlgManager[zorder] then
		return
	end

	for k,v in pairs(DlgManager[zorder]:getChildren()) do
		if v.__cname then
			DlgManager.uiTables[v.__cname] = nil
		end
	end
	DlgManager[zorder]:removeAllChildren(g_need_clean_up)
end

function DlgManager:cleanAll()
	g_main_home_title = nil
	g_main_home = nil
	g_city_activity = nil
	g_city = nil
	g_main_chat = nil
	g_is_Authentucate = nil
	g_manager:cleanUp(DlgManager._bg)
	g_manager:cleanUp(DlgManager._view)
	g_manager:cleanUp(DlgManager._ui)
	g_manager:cleanUp(DlgManager._window)
	g_manager:cleanUp(DlgManager._border)
	g_manager:cleanUp(DlgManager._study)
	g_manager:cleanUp(DlgManager._tips)
	-- display.removeUnusedSpriteFrames()
end

function DlgManager:sureReset()
	if FAXINGNAME == "legu" then
		if sdk_UserLoginOut then
			sdk_UserLoginOut()
		end
	end
	g_removeLoadingImg()
	g_manager:cleanAll()
	g_requireByDecode("app.MyApp"):create():run()
end

function DlgManager:backLogin(needChangeUser)
	NetWorkManager.sendMsg(msg_pb.MSGID_LOGIN_BACK_REQ)
	g_manager:cleanAll()
	g_openDlgWithName("UILoginMain",nil,{switchAcount = true})
	if device.platform == "ios" or device.platform == "android" then
		if needChangeUser then
			g_scheduleNodeAction(g_manager,sdk_UserLoginOut,0.2)
		end
	end
end

function DlgManager:sureBackLoin()
	if FAXINGNAME == "legu" then
		if sdk_UserLoginOut then
			sdk_UserLoginOut()
		end
	end
	g_removeLoadingImg()
	g_manager:backLogin()
	NetWorkManager.sendMsg(sgp_pb.MSGID_SESSION_CREATE)
end

function DlgManager:getStudyLayer()
	return DlgManager[DlgManager._study]
end

function DlgManager:otherLogin()
	g_openDlgWithName("UISureAgainCommon",DlgManager._tips):setData(g_getStrById(1301),handler(self,self.sureReset)):setConnectFail()

end

function DlgManager:resetGame()
	g_openDlgWithName("UISureAgainCommon",DlgManager._tips):setData(g_getStrById(611),handler(self,self.sureReset)):setConnectFail()

end

function DlgManager:backLoginTips()
	g_openDlgWithName("UISureAgainCommon",DlgManager._tips):setData(g_getStrById(611),handler(self,self.sureBackLoin)):setConnectFail()

end

function DlgManager:onExit()
	cc.Director:getInstance():getScheduler():unscheduleScriptEntry(DlgManager.push_handler)
end


function DlgManager:findGuideFunc()
	-- g_findGuideFunc()
end


function DlgManager:openGuideDlg()
	g_packageloadedBydecode("src.app.beginner.UIBeginnerGuide")
    local UIBeginnerGuide = g_requireByDecode("src.app.beginner.UIBeginnerGuide")
    local guide = UIBeginnerGuide:new()
    guide:setTag(110)
    g_manager:getStudyLayer():addChild(guide)
end

function DlgManager:exitGuideDlg()
	while self:getStudyLayer():getChildByTag(110) do
		g_manager:getStudyLayer():removeChildByTag(110)
		AudioUtils.stopEffect()
	end

	self:exitGuideMask()
end

function DlgManager:newGuideMusk()

end

function DlgManager:exitGuideMask()
	while g_manager:getStudyLayer():getChildByTag(789789) do
        g_manager:getStudyLayer():removeChildByTag(789789)
    end
end

function DlgManager:updateGuidePos()
	if self:getStudyLayer():getChildByTag(110) then
		self:getStudyLayer():getChildByTag(110):updateBubblePos()
	end
end

function DlgManager:showReddot(cname__)
	PushManager.push(cname__)
end

function DlgManager:onMessage(msgId,reader)
	g_sendOnMessage(msgId,reader)
end

return DlgManager
