local UIWeakGuide = class("UIWeakGuide",UIBase)


function UIWeakGuide:onInit()
	-- self.touchListener = cc.EventListenerTouchOneByOne:create()

	self._root = ccui.Layout:create()
	self._root:setContentSize(display.width,display.height)
	self._root:setTouchEnabled(true)
	self._root:setSwallowTouches(false)
	self:addChild(self._root)

    local stencil = cc.Node:create()

	local clippingNode = cc.ClippingNode:create(stencil)
	self:addChild(clippingNode)
	clippingNode:setInverted(true)
    clippingNode:setAlphaThreshold(0.05)

    local grayColor = cc.c3b(0, 0, 0)
    local grayLayer = cc.LayerColor:create(grayColor)
	local Mask = g_tab("TAB_GuideTask",g_main_task_id,"Mask")
	self.guideTaskData = g_tab("TAB_GuideTask",g_main_task_id)
    grayLayer:setOpacity(0)  
    clippingNode:addChild(grayLayer)
	self.grayLayer = grayLayer
	self.mask = Mask
	
	UIBase:addTouchEventListenerWithType(self._root,handler(self,self.playEff), nil, nil, false)

    self.stencil = stencil


	self._speedBtn =  ccui.Button:create( g_getdecode("res/icon/UIMain/guide_jump.png"),g_getdecode("res/icon/UIMain/guide_jump.png"),g_getdecode("res/icon/UIMain/guide_jump.png") )
   	self._speedBtn:setPosition( display.width - 130 , display.height-100 )
	self._speedBtn:setAnchorPoint(cc.p(0.5,0.5))
	self._speedBtn:setZOrder(100)
	self._speedBtn:addTouchEventListener(function(sender,type)
		if type == ccui.TouchEventType.ended then
			g_main_task_id = 0
			g_main_task_configid = MissionCache.maintask[1].configid
			self:close()
		end
	end)
	self._speedBtn:addTo(self)
	self._speedBtn:setZOrder(50)
	self._speedBtn:hide()


    -- self.touchListener:registerScriptHandler(handler(self,self.touchBeginFunc),cc.Handler.EVENT_TOUCH_BEGAN )
    -- self.touchListener:registerScriptHandler(handler(self,self.touchMoveFunc),cc.Handler.EVENT_TOUCH_MOVED )
    -- self.touchListener:registerScriptHandler(handler(self,self.touchEndFunc),cc.Handler.EVENT_TOUCH_ENDED )
    -- self.touchListener:registerScriptHandler(handler(self, self.onTouchCancelFunc),cc.Handler.EVENT_TOUCH_CANCELLED )
	-- cc.Director:getInstance():getEventDispatcher():addEventListenerWithSceneGraphPriority(self.touchListener, self._root)
	self._root:onTouch(handler(self,self.touchBeginFunc))


	

	if g_manager:find("UICity") then
		g_manager:find("UICity"):remGuideEffect()
	end
	self:drawLearnUI()
	
end

function UIWeakGuide:test( ... )
	
end

function UIWeakGuide:update( ... )
	if self.jumpTime - g_server_time < 0 then
		if self.guideTaskData.Locked == 1 then
			self._speedBtn:show()
		end
	end
end

--镂空
function UIWeakGuide:drawLearnUI()
	self.pos = nil
	self.jumpTime = g_server_time + 10
	self._speedBtn:hide()
	self.stencil:removeAllChildren()
	if self.finderEffect then
		self.finderEffect:removeFromParent()
		self.finderEffect = nil
	end
	if self.effect  then
		self.effect:removeFromParent()
		self.effect = nil
	end
	if self.panel then
		self.panel:removeFromParent()
		self.panel = nil
	end
	
	self.drawUINodes = {}
	self.canTouchUINodes = {}
	self.grayLayer:setOpacity(0)
	self:delayFunc(function ( ... )
		if not g_manager:find("UIWeakGuide") then
            return
        end
            
		if self.grayLayer then
			if  g_tab("TAB_GuideTask",g_main_task_id,"Locked") == 1 then
				self.grayLayer:setOpacity(self.mask)
			else
				self.grayLayer:setOpacity(0)
			end
		end
		local guildData = self.guideTaskData

		self.Abscissa = 0
		
		if not guildData then
			return 
		end
		self.drawUINodes = {}
		self.canTouchUINodes = {}
		if guildData.Operate == 1 then -- 点击
			
			local className = guildData.u_ExecuteScript[1]
			local node = nil
			for i ,v in ipairs (guildData.u_ExecuteScript) do
				if i ~= 1 then
					if guildData.Fight == 1001 and className ~= "UIHook" then
						node = g_seekWidgetByName(g_manager:findMore(className,guildData.Fight),v)
					elseif guildData.Fight == 0 then
						node = g_seekWidgetByName(g_manager:findMore(className,guildData.Fight),v)
					else
						node = g_seekWidgetByName(g_manager:find(className),v)
					end
					
				end
			end
			
			table.insert(self.canTouchUINodes,node)
			table.insert(self.drawUINodes,node) 

		elseif guildData.Operate == 2 then -- 对话
			
		elseif guildData.Operate == 4 then -- 不确定点击 战斗
				local heroId = guildData.u_ExecuteScript[1]
				
				self.index = 2
				for i,v in ipairs(HeroCache.heroInfo) do
					if heroId == v.configid then
						self.index = i
						break
					end
				end
				local node1 = nil
				local className = guildData.u_ExecuteScript[1]
					-- node1 = g_manager:find("UIMyHeroBag"):getWeekItemNode()
				-- else
				-- 	node1 = g_manager:findMore("UILine",guildData.Fight):getHeroNode()	
				-- end
				if guildData.Fight ~= 100  then
					for i ,v in ipairs (guildData.u_ExecuteScript) do
						if i ~= 1 then
							
								node1 = g_seekWidgetByName(g_manager:findMore(className,guildData.Fight),v)
							
						end
					end
				else
					if g_manager:find("UIMyHeroBag") then
						node1 = g_manager:find("UIMyHeroBag"):getWeekItemNode()
					end
				end
				
				table.insert(self.canTouchUINodes,node1)
				table.insert(self.drawUINodes,node1)

			
		elseif guildData.Operate == 3 then 
				local className = guildData.u_ExecuteScript[1]
				local node = nil
				for i ,v in ipairs (guildData.u_ExecuteScript) do
					node = g_seekWidgetByName(g_manager:findMore("UILine",guildData.Fight),v)
				end
				table.insert(self.canTouchUINodes,node)
				table.insert(self.drawUINodes,node)
				
		elseif guildData.Operate == 5 then 
				local heroId = guildData.u_ExecuteScript[1]
				
				self.index = 2
				for i,v in ipairs(HeroCache.heroInfo) do
					if heroId == v.configid then
						self.index = i
						break
					end
				end
				local node1 = nil
				node1 = g_manager:find("UIBag"):getItemNode()
				
				table.insert(self.canTouchUINodes,node1)
				table.insert(self.drawUINodes,node1)
	end
	
	if guildData.u_Close[1] == 1 then
		if guildData.u_Close[2] == 2 then
			
		elseif guildData.u_Close[2] == 1 then
			
		end
	end
    if #self.canTouchUINodes == 0 then
        self:close()
		g_main_task_id = 0
        return 
    end
    if not self.canTouchUINodes[1]:isVisible() then
        self:close()
        g_main_task_id = 0
        return 
    end
	if guildData.u_ExecuteScript[1] == "UICity" and guildData.u_ExecuteScript[2] == "Panel_guide_get" and guildData.u_TypeParameter[1][1] == "UIReward" then
		local task = MissionCache.maintask[1]
		local tdata = g_tab("TAB_MainTask", task.configid)
		if task.progress < tdata.Progress then
			self:close()
			return
		end
	end
    self:drawFindEffect()
    self:drawStencilNode()
	
end,0.65)
	
end

function UIWeakGuide:playEff()
	-- if self.guideTaskData.Locked == 1 then
	-- 	if self.pos and not self.effect then
	-- 		self.effect  = GameEffect.createEffect(self,4,85,nil,function()
	-- 			self.effect = nil
	-- 		end,false,false)
	-- 		self.effect :addTo(self._root)
	-- 		self.effect :setPosition(self.pos.x,self.pos.y)
	-- 		self.effect .effect:setAnimation(0,"animation",false)
	-- 		self.effect .effect:setGlobalZOrder(1000)
	-- 	end	
	-- 	self.grayLayer:setOpacity(self.mask)  --opacity  设置成0 关闭裁剪	
	-- end
	
end

function UIWeakGuide:drawFindEffect()
	print("-------self.finderEffect",self.finderEffect)
	local guildData = self.guideTaskData
	if self.finderEffect then
		print("remove")
		self.finderEffect:removeFromParent()
		self.finderEffect = nil
	end
	for i,node in ipairs(self.canTouchUINodes) do
		local effect = GameEffect.createEffect(self,4,61,nil,nil,false)
		self.finderEffect = effect
		effect.effect:setAnimation(0,"animation",true)
		effect:addTo(self._root)
		local pos = node:getParent():convertToWorldSpace(cc.p(node:getPosition()))
		self.pos = pos
		effect.effect:setGlobalZOrder(1000)
		pos.x = pos.x - (node:getContentSize().width*(node:getAnchorPoint().x)) + node:getContentSize().width/2 + self.Abscissa
		pos.y = pos.y - (node:getContentSize().height*(node:getAnchorPoint().y)) + node:getContentSize().height/2
		effect:setPosition(pos)	
		
		if self._args.magicGuide then
			
		else
			if guildData and guildData.BubbleText ~= 0 and guildData.BubbleText ~= 5 and not self.panel then
				self.panel = BubbleText:create({view = 1})
				self.panel:addTo(self)
				self.panel:setZOrder(100)
				local width = self.panel:getContentSize().width
				local height = self.panel:getContentSize().height
				self.panel:setPosition(pos)
			end
		end
		
		
	end
end

function UIWeakGuide:drawStencilNode()
	
	if not self.drawUINodes then
	else
		for i,node in ipairs(self.drawUINodes) do
			local pos = node:getParent():convertToWorldSpace(cc.p(node:getPosition()))
			local grayColor = cc.c4b(0, 0, 0,0)
			local layer = cc.LayerColor:create(grayColor)
			pos.x = pos.x - (node:getContentSize().width*(node:getAnchorPoint().x)) +  self.Abscissa
			pos.y = pos.y - (node:getContentSize().height*(node:getAnchorPoint().y))
			layer:setPosition(pos)
			layer:setContentSize(node:getContentSize().width,node:getContentSize().height)
			-- self.stencil:addChild(layer)

			local draw_manager = cc.DrawNode:create() 
			self.stencil:addChild(draw_manager)
			local minR = g_tab("TAB_GlobleValue",10136,"Value")
			local maxR = g_tab("TAB_GlobleValue",10136,"Value")
			local radueR = g_tab("TAB_GlobleValue",10137,"Value")
			draw_manager:drawSolidCircle(cc.p(node:getContentSize().width/2,node:getContentSize().height/2),math.min(math.max(node:getContentSize().width/2-radueR,minR),maxR),0,100,1,1,cc.c4b(255,255,255,1))
			draw_manager:setPosition(pos)

			draw_manager:setScale(self.canTouchUINodes[1]:getScale())
			
		end
	end
	
end

function UIWeakGuide:touchBeginFunc(touch,_type)
	-- if self.finderEffect then
	-- 	self.touchListener:setSwallowTouches(true)
	-- 	return 
	-- end
	local guildData = g_tab("TAB_GuideTask",g_main_task_id)
	if guildData and (guildData.Operate == 1 or guildData.Operate == 2) and not g_manager:find(guildData.u_ExecuteScript[1]) then
		self:close()
		return
	end
	if self.canTouchUINodes then
		if #self.canTouchUINodes == 0 then
			self._root:setSwallowTouches(true)
			return true
		end
		for i,node in ipairs(self.canTouchUINodes) do
			local beginpos =touch.target:getTouchBeganPosition()
			if node then
				local pos = cc.p(node:getPosition())
				pos = node:getParent():convertToWorldSpace(pos)
				pos.x = pos.x - (node:getContentSize().width*(node:getAnchorPoint().x))+  self.Abscissa
				pos.y = pos.y - (node:getContentSize().height*(node:getAnchorPoint().y))
				local ret = cc.rect(pos.x , pos.y, node:getContentSize().width, node:getContentSize().height)
				if cc.rectContainsPoint(ret,beginpos) then
					-- self.touchListener:setSwallowTouches(true)
					-- local func = node.touchFuncCallBack 
					-- if func then
					-- 	func(node)
					-- else
						self._root:setSwallowTouches(false)
					-- end
				else
					local Locked = self.guideTaskData.Locked
					dump(Locked)
					if Locked == 0 then -- 不锁界面
						self._root:setSwallowTouches(false)
					elseif Locked == 1 then -- 锁界面
						self._root:setSwallowTouches(true)
					end
				end
			end
			
		end
		return true
	end
	
	return false
	
end

function UIWeakGuide:touchEndFunc(touch,_type)
	print("aaaaaqqqqqqq")
	-- for i,v in ipairs(self.canTouchUINodes) do
	-- 	v:setEnabled(false)
	-- end
	return true
end

function UIWeakGuide:touchMoveFunc(touch,_type)

end

function UIWeakGuide:onExit( ... )
end

function UIWeakGuide:closeUI( ... ) 
	self:close()
end

return UIWeakGuide