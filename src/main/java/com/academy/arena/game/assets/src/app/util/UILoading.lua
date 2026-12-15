local UILoading = class("UILoading",UIBase)

function UILoading:onInit()
	self.csbPath = "res/ccs/UILoading.csb"
	self:createNode()


	self.nodes.LoadingBar_p:setPercent(0)
	self.nodes.Text_loading:setString("0%")
	self.nodes.Text_loading:setString(g_tab('TAB_Loading', math.random(#g_tabSrc('TAB_Loading')), 's_Describe_cn'))

	self.pnges = {

	}
	if device.platform == 'android' and GameUserDefault.isHighPic then
		local groundlist = {}
		for i,v in ipairs(g_tabSrc("TAB_FightGround")) do
			if GameUserDefault.isHighPic then
				if not table.indexOf(groundlist, v.Ground) then
					table.insert(groundlist, v.Ground)
					table.insert(self.pnges,"res/images/UIFight/fight_bg_"..v.Ground..".png")
				end
			end
		end
	end
	dump(self.pnges)
	self.eachnum = 5
	self.pngEnum = 3
	self.scriptsnum = 0
	self.csbnum = 7
	self:getloadAnimations()
	self.loadingIndex = 1
	self.loadingMax = self.csbnum + self.scriptsnum + math.ceil(#self.loadAnimations / self.eachnum)  + math.ceil(#self.pnges/self.pngEnum)-- csb   UICity...
	self:loadCityCsb()

	if self._args.msg then
		-- g_sdkChannelId = tonumber(g_sdkChannelId) or 0
		if g_is_ios_check then
			g_sdkChannelId = tonumber(g_sdkChannelId) or 0
			local reader = player_pb.MSG_PLAYER_ENTER_SECEN_REQ()
			reader.channel = tonumber(g_sdkChannelId)
			reader.language = ''
			reader.languageType = g_lang_classtype()
			NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_ENTER_SECEN_REQ,reader)
		else
			local reader = player_pb.MSG_PLAYER_ENTER_SECEN_REQ()
			if not g_sdkChannelId then
				reader.channel = ''
			else
				reader.channel = g_sdkChannelId..''
			end
			reader.language = ''
			reader.languageType = g_lang_classtype()..""
			NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_ENTER_SECEN_REQ,reader)
		end
	end
	if g_is_ios_check then
		g_loadTextureByCode(self.nodes.Image_loading_Bg, 'res/images/login_bg_2.png',self)
	else
		g_player.lv = g_player.lv or 1
		for i,v in ipairs(g_tabSrc('TAB_LoadingPic')) do
			if v.Type == 1 and g_player.lv >= v.LevelMin and g_player.lv <= v.LevelMax then
				local random = math.random(#v.u_Picid)
				if g_is_ios_check then
				else
					g_loadTextureByCode(self.nodes.Image_loading_Bg, 'res/images/UILoading/loding_bg_'..random..'.png',self)
				end
				break
			end
		end
	end
	g_closeDlgWithName('UILoginServer')
end

function UILoading:getloadAnimations()
	self.loadAnimations = {}
	-- for k,v in pairs(g_tabSrc('TAB_StarModel')) do
	-- 	local shapesid = v.RoleShapesID
	-- 	local fileTitle = "sbody"	
	-- 	local path = fileTitle.."/"..fileTitle .."_".. shapesid
	-- 	if not table.indexof(SkeletonCache.caches, path) then
	-- 		table.insert(SkeletonCache.caches, path)
	-- 		g_isFileExist(path..".atlas")
	-- 		g_isFileExist(path..".png")
	-- 		g_isFileExist(path..".json")
	-- 		if not g_isFileExist(path..".atlas") then
	-- 			g_print('[SkeletonCache]', debug.getinfo(1).currentline, '创建失败！！', 'fileTitle:'..fileTitle, 'effectId:'..shapesid)
	-- 		else
	-- 			table.insert(self.loadAnimations, {fileTitle, shapesid, path})
	-- 		end
	-- 	end

	-- 	if device.platform == "ios" then
	-- 	else
	-- 		shapesid = v.RoleShapesID
	-- 		fileTitle = "sanim"	
	-- 		path = fileTitle.."/"..fileTitle .."_".. shapesid
	-- 		if not table.indexof(SkeletonCache.caches, path) then
	-- 			table.insert(SkeletonCache.caches, path)
	-- 			g_isFileExist(path..".atlas")
	-- 			g_isFileExist(path..".png")
	-- 			g_isFileExist(path..".json")
	-- 			if not g_isFileExist(path..".atlas") then
	-- 				g_print('[SkeletonCache]', debug.getinfo(1).currentline, '创建失败！！', 'fileTitle:'..fileTitle, 'effectId:'..shapesid)
	-- 			else
	-- 				table.insert(self.loadAnimations, {fileTitle, shapesid, path})
	-- 			end
	-- 		end
	-- 	end
	-- end
	dump(self.loadAnimations)
end

function UILoading:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_PLAYER_ENTER_SECEN_RESP and reader.returncode == 0 then
		-- for i,v in ipairs(g_tabSrc('TAB_LoadingPic')) do
		-- 	if v.Type == 1 and g_player.lv >= v.LevelMin and g_player.lv <= v.LevelMax then
		-- 		local random = math.random(#v.u_Picid)
		-- 		if g_is_ios_check then
		-- 		else
		-- 			g_loadTextureByCode(self.nodes.Image_loading_Bg, 'res/images/UILoading/loding_bg_'..random..'.png',self)
		-- 		end
		-- 		self:show()
		-- 		break
		-- 	end
		-- end
		self:setUserEntertimes(reader)
		self:delayFunc(function ()
			self:dataLoadComplete()
		end, 6)
	end
end

function UILoading:setUserEntertimes(reader)
	local defaultva = GameUserDefault.getString("userenter_"..reader.player.id)
    if defaultva ~= "" then
    	local strs = string.split(defaultva, '~')
    	local years = tonumber(strs[1])
    	local times = tonumber(strs[2])
    	if years ~= tonumber(os.date("%j",g_now_time())) then
    		g_player.entertimes = 1
    		GameUserDefault.setString("userenter_"..reader.player.id,os.date("%j",g_now_time())..'~'..1)
    		GameUserDefault.setString('tre_remind_'..g_player.id, 'false')
    		GameUserDefault.setString('tre_remind_else_'..g_player.id, 'false')
    	else
    		times = times + 1
    		g_player.entertimes = times
    		-- print('----------------userenter_------------times:'..times)
    		GameUserDefault.setString("userenter_"..reader.player.id,os.date("%j",g_now_time())..'~'..times)
    	end
    else
    	g_player.entertimes = 1
    	GameUserDefault.setString("userenter_"..reader.player.id,os.date("%j",g_now_time())..'~'..1)
    end
end

function UILoading:loadCityCsb( ... )
	-- cc.CSLoader:createNode(g_getdecode("res/ccs/UICity.csb"))
	self:updateLoadBar()
	self:delayFunc(handler(self, self.loadHookCsb))
end

function UILoading:loadHookCsb( ... )
	cc.CSLoader:createNode(g_getdecode("res/ccs/UIHook.csb"))
	self:updateLoadBar()
	self:delayFunc(handler(self, self.loadHookFunctionCsb))
end

function UILoading:loadHookFunctionCsb( ... )
	cc.CSLoader:createNode(g_getdecode("res/ccs/UIHookFunction.csb"))
	self:updateLoadBar()
	self:delayFunc(handler(self, self.loadMyHeroCsb))
end

function UILoading:loadMyHeroCsb( ... )
	cc.CSLoader:createNode(g_getdecode("res/ccs/UIMyHero.csb"))
	self:updateLoadBar()
	self:delayFunc(handler(self, self.loadArenaHighCsb))
end

function UILoading:loadArenaHighCsb( ... )
	cc.CSLoader:createNode(g_getdecode("res/ccs/UIArenaHigh.csb"))
	self:updateLoadBar()
	self:delayFunc(handler(self, self.loadObtainCsb))
end

function UILoading:loadObtainCsb( ... )
	if GAME_NAME == "xiyou" then
		cc.CSLoader:createNode(g_getdecode("res/ccs/UIObtainNew.csb"))
	else
		cc.CSLoader:createNode(g_getdecode("res/ccs/UIObtain.csb"))
	end
	self:updateLoadBar()
	self:delayFunc(handler(self, self.loadLineCsb))
end

function UILoading:loadLineCsb( ... )
	cc.CSLoader:createNode(g_getdecode("res/ccs/UILine.csb"))
	self:updateLoadBar()

	local func = function (index)
		for i=index,index + self.eachnum - 1 do
			local info = self.loadAnimations[i]
			if not info then
				break
			end
			if not sp.SkeletonAnimation:isExistSkeletonDataInCache(info[1] .."_".. info[2]) then
				sp.SkeletonAnimation:readSkeletonDataToCache(info[1] .."_".. info[2], info[3]..".json", info[3]..".atlas", 1)
			end
			print('[load path]', info[3])
		end
        -- self.loadingIndex = self.loadingIndex + 1
	end
	if #self.loadAnimations >0 then
		g_loadingFunc(self,self.loadAnimations,1,func,handler(self,self.updateLoadBar),handler(self,self.loadScene2Scripts),self.eachnum)
	else
		self:delayFunc(handler(self, self.loadScenePng))
	end
end

function UILoading:loadScene2Scripts( ... )
	initScene2Scripts()
	self:updateLoadBar()
	self:delayFunc(handler(self, self.loadScene3Scripts))
end

function UILoading:loadScene3Scripts( ... )
	initScene3Scripts()
	self:updateLoadBar()
	self:delayFunc(handler(self, self.loadScenePng))
end

function UILoading:loadScenePng( ... )
	-- self:updateLoadBar()
	local func = function (index)
		for i=index,index + self.pngEnum - 1 do
			local info = self.pnges[i]
			if not info then
				break
			end
			display.loadImage(g_getdecode(info))
		end
		
	end

	if g_player.levelid and device.platform == 'android' and GameUserDefault.isHighPic then
		local MapID
		if not g_tab("TAB_Level",g_player.levelid + 1,"ChapterId") then
			MapID = g_tab('TAB_Chapter', g_tab("TAB_Level",g_player.levelid,"ChapterId"), 'MapID')
		else
			MapID = g_tab('TAB_Chapter', g_tab("TAB_Level",g_player.levelid + 1,"ChapterId"), 'MapID')
		end
		display.loadImage(g_getdecode("res/map/map_front_" .. MapID ..".png"))
		display.loadImage(g_getdecode("res/map/map_up_" .. MapID ..".png"))
		display.loadImage(g_getdecode("res/map/map_down_" .. MapID ..".png"))
	end

	if #self.pnges > 0 then
		g_loadingFunc(self,self.pnges,1,func,handler(self,self.updateLoadBar),handler(self,self.preloadComplete),self.pngEnum)
	else
		self:preloadComplete()
	end

end

function UILoading:loadScene4Scripts( ... )
	initScene4Scripts()
	self:updateLoadBar()
	self:delayFunc(handler(self, self.preloadComplete))
end

function UILoading:updateLoadBar()
	self.nodes.Text_dec:setString('Loading  '..math.floor(self.loadingIndex / self.loadingMax * 100).."%")
	self.nodes.LoadingBar_p:setPercent(math.floor(self.loadingIndex / self.loadingMax * 100))
	self.loadingIndex = self.loadingIndex + 1

end

function UILoading:preloadComplete()
	if self._args.open then
		self:close()
		g_closeDlgWithName("UILoginMain")
		g_openDlgWithName("UIRole", DlgManager._border)
	elseif self._args.msg then
		self.loadcomplete = true
		if GAME_NAME == "xiyou" then
			self.datacomplete = true
		end
		if g_is_ios_check then
			self.datacomplete = true
		end
		self:enterGame()
	-- 	local reader = player_pb.MSG_PLAYER_ENTER_SECEN_REQ()
	-- 	reader.channel = 0
	-- 	NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_ENTER_SECEN_REQ,reader)
	end
end

function UILoading:dataLoadComplete()
	self.datacomplete = true
	print('')
	print('活动数据加载完成')
	self:enterGame()
end

function UILoading:enterGame()

	g_needReplaceRes()

	if self.loadcomplete and self.datacomplete then
		g_city_activity = g_openDlgWithName("UICityActivity",DlgManager._ui, nil, 999)
		g_city_activity:drawEventsAct()
		g_main_home_title = g_openDlgWithName("UIMainHomeTitle")
		g_main_home = g_openDlgWithName("UIMainHome")
		g_city = g_openDlgWithName("UICity",DlgManager._view)
		g_main_chat = g_openDlgWithName("UIMainHomeChat")
		if g_tab("TAB_Source",74 ,"NeedPlayerLv") > g_player.lv then
			if g_main_chat then
				g_main_chat:hide()
			end
			
		else
			if g_main_chat then
				g_main_chat:show()
			end
			-- g_main_chat:show()  
		end
		if g_manager:find('UILoading') then
			self:close()
		end
	end
end

return UILoading