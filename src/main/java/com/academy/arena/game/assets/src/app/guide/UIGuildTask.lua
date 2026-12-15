local UIGuildTask = class("UIGuildTask",UIBase)


function UIGuildTask:onInit()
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
	local Mask = g_tab("TAB_Guide",g_learn_id,"Mask")
	self.guideTaskData = g_tab("TAB_Guide",g_learn_id)
	if self._args.magicGuide then
		Mask = 0
	end
    grayLayer:setOpacity(0)  --opacity  设置成0 关闭裁剪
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
			local stage  = g_tab("TAB_Guide",g_learn_id,"Stage")
			if g_learn_id and stage then
				local haveNext = false
				for i,v in ipairs(g_tabSrc("TAB_Guide")) do
					if v.Stage > stage then
						self:close()
						g_learn_id = v.id
						haveNext = true
						break
					end
				end
				if not haveNext then
					self:close()
					g_learn_id = 99999
				end
				for i,v in ipairs(g_tabSrc("TAB_Guide")) do
					if v.id <= g_learn_id and v.u_Reward[1] and #v.u_Reward[1] ~= 0 then
						dump(v.id)
	                    local reader = player_pb.MSG_PLAYER_GETGUIDIDREWARD_REQ()
	                    reader.guidid = v.id
						NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_GETGUIDIDREWARD_REQ,reader)
						break
					end
				end
			else
				self:close()
				g_learn_id = 99999
			end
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
	-- UIBase:addTouchEventListenerWithType(self._root,handler(self,self.touchBeginFunc))
	self._root:onTouch(handler(self,self.touchBeginFunc))
	
	if self._args.magicGuide then
		self:drawMagicGuide()
	else
		self:drawLearnUI()
	end
	
end

function UIGuildTask:test( ... )
	-- body
end

function UIGuildTask:update( ... )
	-- body
	if self.jumpTime - os.time() < 0 then
		self._speedBtn:show()
	end
end

function UIGuildTask:drawMagicGuide( ... )
	self.pos = nil
	self.jumpTime = g_server_time + 10
	if string.find(FAXINGNAME,"obt") then
		self.jumpTime = g_server_time + 5
	end
	if self.finderEffect then
		print("remove")
		self.finderEffect:removeFromParent()
		self.finderEffect = nil
	end
	if self.effect  then
		self.effect:removeFromParent()
		self.effect = nil
	end
	if self.panel then
		self.panel:closeUI()
		self.panel = nil
	end
	self.drawUINodes = {}
	self.canTouchUINodes = {}
	self.Abscissa = 0

	local node = nil

	node = g_seekWidgetByName(g_manager:find("UIMagicShow"),"Panel_magic_effect_5")
	dump(self.canTouchUINodes)
	table.insert(self.canTouchUINodes,node)
	table.insert(self.drawUINodes,node) 

	self:drawFindEffect()
	self:drawStencilNode()

	print("=================================================")
end

--镂空
function UIGuildTask:drawLearnUI()
	self.pos = nil
	self._speedBtn:hide()
	self.jumpTime = os.time() + 10
	if string.find(FAXINGNAME,"obt") then
		self.jumpTime = os.time() + 5
	end
	self.stencil:removeAllChildren()
	if self.finderEffect then
		print("remove")
		self.finderEffect:removeFromParent()
		self.finderEffect = nil
	end
	if self.effect  then
		self.effect:removeFromParent()
		self.effect = nil
	end
	if self.panel then
		self.panel:removeFromParent()
		print("移除移除移除")
		self.panel = nil
	end
	
	self.drawUINodes = {}
	self.canTouchUINodes = {}
	self.grayLayer:setOpacity(0)
	self:delayFunc(function ( ... )
		if not g_manager:find("UIGuildTask") then
			return
		end
		
		-- if self.grayLayer then
		-- 	-- body
		-- 	self.grayLayer:setOpacity(self.mask)
		-- end
		local guildData = g_tab("TAB_Guide",g_learn_id)
		if self.grayLayer then
			if guildData.Locked == 1 then
				self.grayLayer:setOpacity(self.mask)
			else
				self.grayLayer:setOpacity(0)
			end
		end
		dump(guildData)

		self.Abscissa = guildData.Abscissa
		
		if not guildData then
			-- self:close()
			return 
		end
		self.drawUINodes = {}
		self.canTouchUINodes = {}
		if guildData.Operate == 1 then -- 点击
			
			local className = guildData.u_ExecuteScript[1]
			local node = nil
			if guildData.Fight ~= 0 and className ~= "UIHook" then
				for i ,v in ipairs (guildData.u_ExecuteScript) do
					if i ~= 1 then
						node = 	g_seekWidgetByName(g_manager:findMore(className,guildData.Fight),v)
					end
				end
			else
				for i ,v in ipairs (guildData.u_ExecuteScript) do
					if i ~= 1 then
						node = g_seekWidgetByName(g_manager:find(className),v)
					end
				end	
			end
			dump(self.canTouchUINodes)
			table.insert(self.canTouchUINodes,node)
			table.insert(self.drawUINodes,node) 

		elseif guildData.Operate == 2 then -- 对话
			
		elseif guildData.Operate == 4 then -- 不确定点击 战斗
			-- self:delayFunc(function ( ... )
				local heroId = guildData.u_ExecuteScript[1]
				
				self.index = 2
				for i,v in ipairs(HeroCache.heroInfo) do
					if heroId == v.configid then
						self.index = i
						break
					end
				end
				local node1 = nil
				if g_learn_id == 1015 then
					node1 = g_manager:find("UIBag"):getItemNode()
				elseif g_learn_id == 1019 or g_learn_id == 1033  then
					node1 = g_manager:find("UIMyHeroBag"):getItemNode()
				else
					node1 = g_manager:findMore("UILine",guildData.Fight):getHeroNode()	
				end
				-- node1 = g_manager:findMore("UILine",GameConst.FIGHT_TYPE_1001).ListView_hero:getItems()
				
				dump(self.canTouchUINodes)
				table.insert(self.canTouchUINodes,node1)
				table.insert(self.drawUINodes,node1)

				
		elseif guildData.Operate == 3 then 
				local className = guildData.u_ExecuteScript[1]
				local node = nil
				for i ,v in ipairs (guildData.u_ExecuteScript) do
					-- if i ~= 1 then
						node = g_seekWidgetByName(g_manager:findMore("UILine",guildData.Fight),v)
					-- end
				end
				dump(self.canTouchUINodes)
				table.insert(self.canTouchUINodes,node)
				table.insert(self.drawUINodes,node)
		
		elseif guildData.Operate == 5 then 
			-- self:delayFunc(function ( ... )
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
				dump(self.canTouchUINodes)
				table.insert(self.canTouchUINodes,node1)
				table.insert(self.drawUINodes,node1)

				-- self:drawFindEffect()
				-- self:drawStencilNode()
			-- end,1)
			
		end
		
		if guildData.u_Close[1] == 1 then
			if guildData.u_Close[2] == 2 then
				
			elseif guildData.u_Close[2] == 1 then
				
			end
		end
		-- if guildData.Operate == 1   then
			dump(self.canTouchUINodes)
			print(g_learn_id)
			if #self.canTouchUINodes == 0 then
				self:close()
				return 
			end
			if not self.canTouchUINodes[1]:isVisible() then
				self:close()
				return 
			end
			self:drawFindEffect()
			self:drawStencilNode()
		-- end
		
	end,0.65)
	
end

function UIGuildTask:playEff()
	if self.guideTaskData and self.guideTaskData.Locked == 1 then
		if self.pos and not self.effect then
			self.effect  = GameEffect.createEffect(self,4,85,nil,function()
				self.effect = nil
			end,false,false)
			self.effect :addTo(self._root)
			self.effect :setPosition(self.pos.x,self.pos.y)
			self.effect .effect:setAnimation(0,"animation",false)
			self.effect .effect:setGlobalZOrder(1000)
		end	
		self.grayLayer:setOpacity(self.mask)  --opacity  设置成0 关闭裁剪
	else
		-- g_isNotShowGuide = true
		-- self:close()	
	end
	

end

function UIGuildTask:drawFindEffect()
	print("-------self.finderEffect",self.finderEffect)
	local guildData = g_tab("TAB_Guide",g_learn_id)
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
				print("chuangjian===========================================")
				self.panel = BubbleText:create()
				self.panel:addTo(self)
				self.panel:setZOrder(100)
				local width = self.panel:getContentSize().width
				local height = self.panel:getContentSize().height
				self.panel:setPosition(pos)
			end
		end
		
		-- if self.drawUINodes[2] then
		-- 	local toNode = self.drawUINodes[2]
		-- 	local toPos = toNode:getParent():convertToWorldSpace(cc.p(toNode:getPosition()))
		-- 	toPos.x = toPos.x - (toNode:getContentSize().width*(toNode:getAnchorPoint().x)) + toNode:getContentSize().width/2
	    -- 	toPos.y = toPos.y - (toNode:getContentSize().height*(toNode:getAnchorPoint().y)) + toNode:getContentSize().width/2

		-- 	local speed = 150
		-- 	local lenth = math.sqrt((toPos.x - pos.x)*(toPos.x - pos.x) + (toPos.y - pos.y)*(toPos.y - pos.y))
		-- 	local time = lenth/100
		-- 	local cal = cc.CallFunc:create(function ( ... )
		-- 		effect.effect:setAnimation(0,"animation",false)
		-- 	end)
		-- 	local dey = cc.DelayTime:create(0.2)
		-- 	local move1 = cc.MoveTo:create(1,toPos)
		-- 	local move2 = cc.MoveTo:create(1,pos)
		-- 	local seq = cc.Sequence:create(cal,dey,move1,move2)
		-- 	local repe = cc.RepeatForever:create(seq)
		-- 	effect.effect:runAction(repe)
		-- end
	end
end

function UIGuildTask:drawStencilNode()
	
	-- dump(self.drawUINodes)
	if not self.drawUINodes then
	else
		for i,node in ipairs(self.drawUINodes) do
			local pos = node:getParent():convertToWorldSpace(cc.p(node:getPosition()))
			local grayColor = cc.c4b(0, 0, 0,0)
			local layer = cc.LayerColor:create(grayColor)
			pos.x = pos.x - (node:getContentSize().width*(node:getAnchorPoint().x)) +  self.Abscissa
			pos.y = pos.y - (node:getContentSize().height*(node:getAnchorPoint().y)) - 10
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
			dump(self.canTouchUINodes)
			draw_manager:setScale(self.canTouchUINodes[1]:getScale())

		end
	end
	
end

function UIGuildTask:touchBeginFunc(touch)
	-- if self.finderEffect then
	-- 	self.touchListener:setSwallowTouches(true)
	-- 	return 
	-- end


	local guildData = g_tab("TAB_Guide",g_learn_id)
	dump(guildData)
	if guildData and (guildData.Operate == 1 or guildData.Operate == 2) and not g_manager:find(guildData.u_ExecuteScript[1]) then
		g_learn_id = guildData.JumpId
        local reader = player_pb.MSG_PLAYER_GUIDID_REQ()
        reader.guidid2 = g_main_task_id
        reader.guidid = g_learn_id
        NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_GUIDID_REQ,reader)
		self:close()
		return
	end
	if self.canTouchUINodes then
		if #self.canTouchUINodes == 0 then
			self._root:setSwallowTouches(true)
			return true
		end
		for i,node in ipairs(self.canTouchUINodes) do
			local beginpos = touch.target:getTouchBeganPosition()
			if node then
				local pos = cc.p(node:getPosition())
				pos = node:getParent():convertToWorldSpace(pos)
				pos.x = pos.x - (node:getContentSize().width*(node:getAnchorPoint().x))+  self.Abscissa
				pos.y = pos.y - (node:getContentSize().height*(node:getAnchorPoint().y))
				local ret = cc.rect(pos.x , pos.y, node:getContentSize().width, node:getContentSize().height)
				if cc.rectContainsPoint(ret,beginpos) then
					self._root:setSwallowTouches(false)
				else
					local Locked = g_tab("TAB_Guide",g_learn_id,"Locked")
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

function UIGuildTask:touchEndFunc(touch,_type)
	print("aaaaaqqqqqqq")
	-- for i,v in ipairs(self.canTouchUINodes) do
	-- 	v:setEnabled(false)
	-- end
	return true
end

function UIGuildTask:touchMoveFunc(touch,_type)

end

function UIGuildTask:onExit( ... )
	
end

function UIGuildTask:closeUI( ... )
	self:close()
end

return UIGuildTask