
--
--                            _ooOoo_
--                           o8888888o
--                           88" . "88
--                           (| -_- |)
--                           O\  =  /O
--                        ____/`---'\____
--                      .'  \\|     |//  `.
--                     /  \\|||  :  |||//  \
--                    /  _||||| -:- |||||-  \
--                    |   | \\\  -  /// |   |
--                    | \_|  ''\---/''  |   |
--                    \  .-\__  `-`  ___/-. /
--                  ___`. .'  /--.--\  `. . __
--               ."" '<  `.___\_<|>_/___.'  >'"".
--              | | :  `- \`.;`\ _ /`;.`/ - ` : | |
--              \  \ `-.   \_ __\ /__ _/   .-` /  /
--         ======`-.____`-.___\_____/___.-`____.-'======
--                            `=---='
--        ^^^^^^^^^^佛主保佑^^^^^^^^^^^^^^^^^永无bug^^^^^^^^^^^^^^^^^^

local UIBase = class("UIBase", cc.Node)

local fileUtils = cc.FileUtils:getInstance()
g_ui_base_need_delay_close = true
g_need_clean_up = true
function UIBase:ctor(args)
	self.openTime = socket.gettime()
	self._root = nil
	self._actions = nil
	self._args = args or {}
	self.csbPath = nil
	self.needLoad = true
	self.action_over = false
	self:init()
	self.needPlayUIAction = true
	self.needRealease = true
	self:onInit()
	self:playWindowsActions()
	self._closeFunc = nil  --关闭调用
	if self.needHideTop then
		if GAME_NAME == "xiyou" then
			g_manager:find("UIMainHome"):hide()
		end
	end
end

function UIBase:init()
	self:enableNodeEvents()
	self:onUpdate(handler(self,self.update))
end

function UIBase:playWindowsActions()
	if self._actions and self.needPlayUIAction then
		self._actions:play("windows_action",false)
	end
end

function UIBase:addUIEffect(panelName,effectId,isRemove)
	if not self[panelName] then
		self[panelName] = g_seekWidgetByName(self._root,panelName)
	end
	local effect = g_playUIeffect(effectId,nil,nil,isRemove)
	effect:setPosition(self[panelName]:getContentSize().width/2,self[panelName]:getContentSize().height/2)
	effect:addTo(self[panelName])
	return effect
end

function UIBase:onInit()
	
end

function UIBase:startUp()
end

function UIBase:update()

end

function UIBase:addUpdate()

end

function UIBase:setBtnState1(btn)
	local params = btn.params
	if params then
		btn.text:setFontSize(params.fontSize1)
		if not btn.text.noChangeFontColor then
			btn.text:setColor(params.fontColor1)
		end
		btn.text:setString(params.str1)
		if params.isEffect1 then
			btn.text:enableOutline(params.outline1,params.outlineXp1)
		else
			btn.text:disableEffect()
		end
	end
end

function UIBase:setBtnState2(btn)
	local params = btn.params
	if params then
		btn.text:setFontSize(params.fontSize2)
		if not btn.text.noChangeFontColor then
			btn.text:setColor(params.fontColor2)
		end
		btn.text:setString(params.str2)
		if params.isEffect2 then
			btn.text:enableOutline(params.outline2,params.outlineXp2)
		else
			btn.text:disableEffect()
		end
	end
end

function UIBase:initZOder(root)
	for k,v in pairs(root:getChildren()) do
		v:setZOrder(1)
		self:initZOder(v)
	end
end

function UIBase:addTouchEventListenerWithType(btn,func,params,scale,issound)
	btn.initScale = btn.initScale or btn:getScale()
	-- print('--btn:getDescription()--', btn:getDescription(), btn.initScale)
	if btn:getDescription() == "Button" then
		scale = scale or btn.initScale*1.1	
	else
		scale = scale or btn.initScale
	end
	btn.params = params
	local str = ""
	local fontName = "res/font/kuhei.ttf"
	fontName = g_getdecode(fontName)
	if params then
		str = params.str1
		fontName = params.fontName
	end

	if not btn.text then
		local text = g_seekWidgetByName(btn,"Text_btn")
		btn.text = text or ccui.Text:create()
		btn.text:setFontName(fontName)
		btn.text:setString(str)
		if not text then
			btn.text:setPosition(cc.p(btn:getContentSize().width/2,btn:getContentSize().height/2))
			btn:addChild(btn.text)
		end
	end
	self:setBtnState1(btn)
	if issound == nil then
		issound = true
	end
	
    btn:onTouch(function(event)
    	if event.name == "began" then
    		if issound then
    			AudioUtils.playButtonEffect()
    		end
			-- self:setBtnState2(btn)
			print("=============",btn:getName(),scale,btn.initScale)
			if btn:getDescription() == "Button" then
    			btn:setScale(scale)
    		end
    		print("touch " .. event.name .. ":" .. event.target:getName())
    	elseif event.name == "ended" then
    		self:setBtnState2(btn)
    		self:setReddotLive(btn)
    		print("touch " .. event.name .. ":" .. event.target:getName())
    	elseif event.name == "cancelled" then
			-- self:setBtnState1(btn)
			if btn:getDescription() == "Button" then
				btn:setScale(btn.initScale)
			end
    		print("touch " .. event.name .. ":" .. event.target:getName())
    	end
		if event.name == "ended" then
			print("=============",btn:getName(),scale,btn.initScale)
			if btn:getDescription() == "Button" then
				btn:setScale(btn.initScale)
			end
    		if func then 
                func(event.target)
            end 
    	end
    end)
    btn.touchFuncCallBack = func
    btn:setTouchEnabled(true)
    return func
end

-- 移除红点
function UIBase:remReddot(node)
	if node and node.imagePush then
		if node.imagePush.parent == nil or node.imagePush:getParent() == nil then
		else
			node.imagePush:removeFromParent()
		end
		node.imagePush = nil
	end
end

--红点
--@root 	根节点
--@parent 	红点容器
--@offx   	x轴偏移
--@offy   	y轴偏移
--@func   	检测红点达成函数
--@pushType 显示类型 1-5  1/始终显示 2/点击一次永久消除 3/点击一次下次上线 4/点击一下次日上线 5/数字
--@args 	检测辅助条件
--@clickarg 点击参数
--@Todo     同list下pushType做限定时，需加index限定name标识，否则clone的item名字相同  --[Done]增加clickarg
--@noinsert 是否添加到刷新列表
function UIBase:addReddot(root,parent,offx,offy,func,pushType,args,clickarg,noinsert)
	if g_is_ios_check then
        return
    end
	if parent.imagePush then
		if parent.imagePush.parent == nil or parent.imagePush:getParent() == nil then
		else
			parent.imagePush:removeFromParent()
		end
		parent.imagePush = nil
	end
	local image = nil
	if pushType == 5 then
	 	image = g_createImage("res/icon/UIMain/push_image_num.png")
	 	image.text = ccui.Text:create()
	 	image.text:setFontSize(16)
	 	image.text:setFontName(g_getdecode("res/font/kuhei.ttf"))
	 	image.text:setPosition(image:getContentSize().width/2,image:getContentSize().height/2)
	 	image.text:addTo(image)
	 	image.text:setString("...")
	 	image:setName("imagePushNode")
	else
		image = g_createImage("res/icon/UIMain/push_tips.png")
	end
	image.root = root
	image.args = args or {}
	image:hide()
	image.parent = parent
	image.func = func
	image.clickarg = clickarg or ''
	image.pushType = pushType
	offx = offx or 0
	offy = offy or 0
	image:setPosition(parent:getContentSize().width + offx,parent:getContentSize().height + offy)
	parent.imagePush = image
	image:addTo(parent)
	if noinsert ~= nil then
		image:show()
		image:setZOrder(999)
	else
		table.insert(PushManager.pushImages,image)
	end
end



function UIBase:showReddot(delaytime)
	if self._root then
		if delaytime == 0 then
			g_manager:showReddot(self.__cname)
		else
			delaytime = delaytime or 0.1
			local delay = cc.DelayTime:create(delaytime)
			local call = cc.CallFunc:create(function ()
				g_manager:showReddot(self.__cname)
			end)
			local seq = cc.Sequence:create(delay,call)
			self._root:runAction(seq)
		end
	end
end

function UIBase:setReddotLive(btn)
	-- print('btn.imagePush', btn.imagePush)
	-- if btn.imagePush then
	-- 	print('btn.imagePush.pushType', btn.imagePush.pushType)
	-- end
	if btn.imagePush and btn.imagePush.pushType ~= 1 and g_player.entertimes  then
		btn.imagePush.clickarg = btn.imagePush.clickarg or ""
		GameUserDefault.setString(btn.imagePush.root..'_'..btn:getName()..btn.imagePush.clickarg..'_'..g_player.id, os.date("%j",socket.gettime())..'~'..g_player.entertimes..'~'..math.floor(socket.gettime()))
		-- print('[UIBase:setReddotLive]', btn.imagePush.root..'_'..btn:getName()..btn.imagePush.clickarg..'_'..g_player.id)
	end
	-- self:showReddot()
end

--0点刷新
function UIBase:midnightRefresh()
end

function UIBase:setBtnBright(btn, isBool)
	btn:setBright(isBool)
	if btn.params then
		if isBool then
			btn.text:setString(btn.params.str1)
			if btn.params.outline1 then
				btn.text:enableOutline(btn.params.outline1,1)
			end
			
		else
			btn.text:setString(btn.params.str2)
			if btn.params.outline2 then
				btn.text:enableOutline(btn.params.outline2,1)
			end
			
		end
		
	end
end

function UIBase:UnityToCocosCsb(csbPath)
	if string.find(csbPath,"Prefabs") then
    	local str = string.split(csbPath,"/")
    	local name =  string.gsub(str[#str],'prefab','csb')
    	return g_getdecode('res/ccs/'.. name)
    else
    	return csbPath
    end
end

function UIBase:createNode(csbPath,notNeedChangeX)
	if g_rem_cost and device.platform == "windows" then
		GameUserDefault.saveLocalData("rem_cost",g_rem_cost)
	end
    if self._csbRoot then
        self._csbRoot:removeSelf()
        self._csbRoot = nil
    end
    if notNeedChangeX == nil then
    	notNeedChangeX = true
    end
    csbPath = csbPath  or self.csbPath
    if not csbPath then
    	return
    end
    csbPath = self:UnityToCocosCsb(csbPath)
    if 	self.__cname == "Item" or 
    	self.__cname == 'HookHero' or 
    	self.__cname == 'ItemHero' or 
    	self.__cname == 'ItemEquip' or 
    	self.__cname == 'ItemShow' or 
    	self.__cname == 'ItemImprint' or 
    	self.__cname == 'ItemPet' or 
    	self.__cname == 'ItemGold' or 
    	self.__cname == 'ItemGoldEquip' or 
    	self.__cname == 'ItemShards' or
    	self.__cname == 'Hero'  or
    	self.__cname == 'UIFirstHero' or
    	self.__cname == 'Weapon'  or
    	self.__cname == 'Skill' or
    	self.__cname == 'Hearten' then
    else
    	local __add_ = ''
		if self.__city_model then
			__add_ = __add_..self.__city_model
		end
	  	local plistPath = g_getdecode("res/plist/".. self.__cname..__add_ .. ".plist")
		local plistPng = g_getdecode("res/plist/".. self.__cname..__add_ .. ".png")
		if (NODECODE or g_isFileExist(plistPath) )and self.needLoad then
			display.loadSpriteFrames(plistPath,plistPng)
		end
		if NEED_RECORD_RESOURCE then
			if g_isFileExist(plistPath) then
				g_writeResoucePath(plistPath)
				g_writeResoucePath(plistPng)
			end
			g_writeResoucePath(csbPath)
		end
		g_print('UIBase', debug.getinfo(1).currentline, 'create class:'..self.__cname)
    end

	if UILoading and UILoading.uiCsbs then
		for i,v in ipairs(UILoading.uiCsbs) do
			if v.name == csbPath then
				self._csbRoot = v.csb
				if self._root:getParent() then
					self._root:retain()
					self._root:removeFromParent()
				end
			end
		end
	end

	self.nodes = {}
	csbPath = g_getdecode(csbPath)
	print('即将创建新页面 csbPath = ', csbPath)
 	if not self._csbRoot then
    	self._csbRoot = cc.CSLoader:createNode(csbPath, function(ref)
    		self.nodes[ref:getName()] = ref
    		local descrip = ref:getDescription()
    		if descrip == "Label" then
    			if ref:getTag() ~= 0 then
	                local str = g_getStrById(ref:getTag())
	                if str ~= "???" then
	                    ref:setString(str)
	                end
	            end
	        elseif descrip == "ScrollView" or descrip == "ListView" then
	            ref:setScrollBarEnabled(false)
	            end
    	end)
    end
    -- FixUIUtils.setFixScale(self._csbRoot);
    -- FixUIUtils.fixScene(self._csbRoot);
    local visibleSize = cc.Director:getInstance():getVisibleSize()
    local set_width = CC_DESIGN_RESOLUTION.width
    local set_height = CC_DESIGN_RESOLUTION.height
    self:setContentSize(visibleSize)
    if isliuhaiping then
    else
	    if GameUserDefault.getString("Is_hasLiuH") == 'true' then
	    	isliuhaiping = true
	    else
	    	isliuhaiping = false
	    end
	end
    if isliuhaiping and string.find(self.__cname,"UI") then
    	if device.platform == "windows" then
    		self._csbRoot:setContentSize(visibleSize.width,visibleSize.height - 79 - 15)
    	else
	    	self._csbRoot:setContentSize(visibleSize.width,visibleSize.height - sdk_getBangsSize() - 15)
	    end
    	self._csbRoot:setPositionY(15)
    else
    	self._csbRoot:setContentSize(visibleSize)
    end
	ccui.Helper:doLayout(self._csbRoot)
    self._root = g_seekWidgetByName(self._csbRoot,"Panel_root")
    if notNeedChangeX and self._root then
    	local ratio = visibleSize.width / visibleSize.height
    	if ratio <= 0.5 then
    		if isliuhaiping and string.find(self.__cname,"UI") then
    			self._root:setPositionY((visibleSize.height-set_height)/2 +15)
    		else
    			self._root:setPositionY((visibleSize.height-set_height)/2)
    		end
    	else
    		self._root:setPositionX((visibleSize.width-set_width)/2)
    	end
    end
    if not self._root then
    	self._root = self._csbRoot
    end
   	assert(self._root, string.format("UIBase:createNode() - load resouce node from file \"%s\" failed", csbPath))
    -- print("-------------CSLoader2",socket.gettime())
    
    self:addChild(self._csbRoot)
    -- print("-------------CSLoader_addChild",socket.gettime())

    -- print("-----------------loadTouch1",socket.gettime())
	self:loadTouch(self._csbRoot)
	-- print("-----------------loadTouch2",socket.gettime())

	if 	self.__cname == "Item" or 
    	self.__cname == 'HookHero' or 
    	self.__cname == 'ItemHero' or 
    	self.__cname == 'ItemEquip' or 
    	self.__cname == 'ItemShow' or 
    	self.__cname == 'ItemImprint' or 
    	self.__cname == 'ItemPet' or 
    	self.__cname == 'ItemGold' or 
    	self.__cname == 'ItemGoldEquip' or 
    	self.__cname == 'ItemShards' or
    	self.__cname == 'Hero'  or
    	self.__cname == 'UIFirstHero' or
    	self.__cname == 'Weapon'  or
    	self.__cname == 'Skill' or
    	self.__cname == 'Hearten' then

    else

		self._actions = cc.CSLoader:createTimeline(csbPath)

		if self._actions then
	 		self._csbRoot:runAction(self._actions)
			self._actions:setFrameEventCallFunc(handler(self,self.actionsCallBackEventBase))
		-- else
		-- 	g_checkLearnTaskEnd()	
	 	end
	 end

 	return self._csbRoot
end

function UIBase:loadIcon(go, iconAtlas, spriteName,callback)
	if string.find(spriteName, ".png") == nil then
		spriteName = spriteName .. ".png"
	end
	local iconPath = "res/icon/"..iconAtlas.."/"..spriteName;
	g_loadTextureByCode(go,iconPath,self)
end

function UIBase:loadSprite(go, spritePath,sync)
	local str = string.split(spritePath,"/")
	local png = str[#str]
	if string.find(spritePath, ".png") == nil then
		png = png .. '.png'
	end
	go:loadTexture(png,1)
end

function UIBase:actionsCallBackEventBase(frame)
	local eventName = frame:getEvent()  
    if eventName == "window_open" then
    	
    elseif eventName == "window_open_over" then
    	
    elseif eventName == "window_close" then
    	
    elseif eventName == "window_close_over" then

	elseif eventName == "action_over" then
		print("窗口开启动画完毕")
    	self.action_over = true
		self.isAllCanTouchLock = true
		-- if g_manager:find("UIGuildTask") then
		-- 	g_manager:find("UIGuildTask"):drawStencilNode()
		-- 	-- g_closeDlgWithName("UIGuildTask")
		-- 	-- g_openDlgWithName("UIGuildTask")
		-- 	-- g_checkLearnTaskEnd()
		-- end
    end  
end

function UIBase:isOpenActionOver()
	if  not self.needPlayUIAction then
		return true
	end
	return self.action_over
end

function UIBase:loadTouch(root)
	if NOT_SHOW_PRINTINFO then
		return
	end
	if root == nil then
		print("in UIBase:loadTouch() root is nill")
		return
	end

	for k,v in pairs(root:getChildren()) do
		if v.isTouchEnabled and v:isTouchEnabled() then
			-- print(v:getName() .. "is can touch")
			v:onTouch(function(event)
		    	if event.name == "began" then
		    		print("touch " .. event.name .. ":" .. event.target:getName())
		    	elseif event.name == "ended" then
		    		print("touch " .. event.name .. ":" .. event.target:getName())
		    	end
		    end)
		end
		self:loadTouch(v)
	end
	
end

function UIBase:onEnter()
	if self.openTime then
		-- print("openTime -------> ",self.__cname,self.openTime - socket.gettime())
	end
end

function UIBase:onExit()
	self:stopAllActions()
	if self.__cname == 'UIReward' then
    		print(debug.traceback())
    end		
	if self.__cname == "Item" then
	elseif self.__cname == "HookHero" then
	elseif self.__cname == 'ItemHero' or 
    	self.__cname == 'ItemEquip' or 
    	self.__cname == 'ItemShow' or 
    	self.__cname == 'ItemImprint' or 
    	self.__cname == 'ItemPet' or 
    	self.__cname == 'ItemGold' or 
    	self.__cname == 'ItemGoldEquip' or 
    	self.__cname == 'Skill' or

    	self.__cname == 'ItemShards'  then
	else
		print("onExit:",self.__cname)
	end
end

function UIBase:onCleanup()

	if self.needHideTop then
		if GAME_NAME == "xiyou" then
			g_manager:find("UIMainHome"):show()
		end
	end

	if not self.needRealease then
		return
	end


	if device.platform == "android" then
		return
	end
	-- print("close className:",self.__cname)


	if 	self.__cname == 'ItemHero' or 
    	self.__cname == 'ItemEquip' or 
    	self.__cname == 'ItemShow' or 
    	self.__cname == 'ItemImprint' or 
    	self.__cname == 'ItemPet' or 
    	self.__cname == 'ItemGold' or 
    	self.__cname == 'ItemShards'  or
    	self.__cname == 'Hero'  or
    	self.__cname == 'UIFirstHero' or
    	self.__cname == 'HookHero'  or
    	self.__cname == 'Weapon'  or
    	self.__cname == 'ItemGoldEquip'  or
    	self.__cname == "Item" or
    	self.__cname == 'Hearten' then
    elseif self.__cname == "UIAdventureTrialSelect" or self.__cname == 'UICity' then
    	g_realease_cname_textures()
    else
		g_realease_cname_textures()
		local plistPath = g_getdecode("res/plist/".. self.__cname .. ".plist")
		local plistPng = g_getdecode("res/plist/".. self.__cname .. ".png")
		display.removeSpriteFrames(plistPath, plistPng)

	end
	-- cc.CSLoader:destroyInstance()
end


function UIBase:close()
	-- local plistPath = "res/plist/".. self.__cname .. ".plist"
	-- local plistPng = "res/plist/".. self.__cname .. ".png"
	-- local notRealease = self.notRealease

	self:stopAllActions()
	if UILoading and UILoading.uiCsbs then
		for i,v in ipairs(UILoading.uiCsbs) do
			if v.name == self.csbPath then
				self._csbRoot:retain()
			end
		end
	end
	-- if self._csbRoot then
	-- 	self._csbRoot:removeFromParent(g_need_clean_up)
	-- end

	if self._closeFunc then
		self._closeFunc()
	end
	if g_closeDlgWithName(self.__cname) then

		-- g_manager:findGuideFunc()
		return
	end

	self:removeFromParent()
	
	-- g_manager:findGuideFunc()
end

function UIBase:onMessage(msgId,reader)
	-- print("消息传入ui界面",self.__cname,msgId,reader)
	-- printLog(reader)
end

function UIBase:releaseChildren()
end

function UIBase:addSingleReddot(item,x,y,func)
	if g_is_ios_check then
        return
    end
	if not item.pushNode then
		item.pushNode = g_createImage("res/icon/UIMain/push_tips.png")
		item.pushNode:setPosition(item:getContentSize().width+x,item:getContentSize().height+y)
		item:addChild(item.pushNode)
	end
	if func() then
		item.pushNode:show()
	else
		item.pushNode:hide()
	end
end

--example
function UIBase:delayClose(time)
	if g_ui_base_need_delay_close then
		time = time or 0.02
		self:hide()
		local de = cc.DelayTime:create(time)
		local ca = cc.CallFunc:create(handler(self,self.close))
		local se = cc.Sequence:create(de,ca)
		self:runAction(se)
		print('------delayClose-',self.__cname)
	else
		self:close()
	end
end

function UIBase:delayFunc(func,time)
	time = time or 0.02
	local de = cc.DelayTime:create(time)
	local ca = cc.CallFunc:create(func)
	local se = cc.Sequence:create(de,ca)
	self:runAction(se)
end

return UIBase