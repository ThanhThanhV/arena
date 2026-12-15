local UILoginMain = class("UILoginMain",UIBase)

-- function UILogin:resetCacheData()
-- 	g_sdkChannelId = 0
-- 	g_player = {}
-- 	g_player.lv = 0
-- 	g_player.last_lv = 0

-- end

function UILoginMain:onInit()
	g_language = g_language or device.language
	print(debug.traceback( ))
	print(g_language)
	if not self._args.switchAcount then
		g_reloadLanguage()
	end
	g_is_need_re_connect = false
	self.csbPath = "res/ccs/UILoginMain.csb"
	self:createNode()
	
	
	g_closeDlgWithName("UILoadResouse")
	g_closeDlgWithName("UIUpdate")
	g_closeMoreDlgWithName("UISureAgain",10086)
	g_can_not_to_re_connect = nil 
	g_auto_enter_not_request_actlist = nil
	-- self:resetCacheData()
	-- print("-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=--=-=-=-=-=")
	-- print("-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=--=-=-=-=-=")
	g_sdk_phoneType = "windows"
	g_sdk_phoneversion = ""
	g_outGuild = false
	-- print("-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=--=-=-=-=-=",g_sdk_phoneType)
	g_main_task_id = 0
	g_actors_jump_learn = 0
	g_openfirst_popup = {}

	--断线重连 切换账号
	g_city_activity = nil
	g_main_home_title = nil
	g_main_home = nil
	g_city = nil
	g_main_chat = nil
	
	initCacheFile()
	self.Image_loading_bg = g_seekWidgetByName(self._root,"Image_loading_bg")
	g_loadTextureByCode(self.Image_loading_bg,"res/images/login_bg.png",self)
	self.Text_verson = g_seekWidgetByName(self._root,"Text_verson")
	self.Button_change_login = g_seekWidgetByName(self._root,"Button_change_login",handler(self,self.showLogin)):show()
	self.Button_clean = g_seekWidgetByName(self._root,"Button_clean")
	if self.Button_clean then
		self.Button_clean:hide()
		self:addTouchEventListenerWithType(self.Button_clean, handler(self,self.showClean))
	end
	self.Button_service_login = g_seekWidgetByName(self._root,"Button_service_login")
	if not g_is_ios_check then
		if self.Button_service_login then
			self.Button_service_login:hide()
			self:addTouchEventListenerWithType(self.Button_service_login, handler(self,self.openfacebook))
		end
	end
	if FAXINGNAME == "xmt" or FAXINGNAME == "xmt2" then
		if self.nodes.Button_clean then
			self.nodes.Button_clean:hide()
		end
		if self.nodes.Image_16 then
			self.nodes.Image_16:hide()
		end
		if self.nodes.Text_decl1 then
			self.nodes.Text_decl1:hide()
			self.nodes.Text_decl2:hide()
			self.nodes.Text_decl0:hide()
		end
	end
	if  (FAXINGNAME == "xmt" or FAXINGNAME == "xmt2") and device.platform ~= "windows" and not g_is_ios_check then
		if self.Button_clean then
			self.Button_clean:hide()
		end
		if self.Button_service_login then
			self:addTouchEventListenerWithType(self.Button_service_login, handler(self,self.openfacebook))
			self.Button_service_login:show()
		end
	end
	if self.nodes.Image_16 then
		self:addTouchEventListenerWithType(self.nodes.Image_16, function()
			g_openDlgWithName('UIRightAgeTips')
		end)
	end
	
	self.Text_verson:setString(g_getVersionId())
	self.Button_enter_game = g_seekWidgetByName(self._root,"Button_enter_game",handler(self,self.enterGame))
	self.Button_login_show = g_seekWidgetByName(self._root,"Button_login_show",handler(self,self.showLogin)):show()
	self.Panel_ready_login = g_seekWidgetByName(self._root,"Panel_ready_login"):hide()

	self.Text_server_name_fu = g_seekWidgetByName(self._root,"Text_server_name_fu")
	self.Text_server_name = g_seekWidgetByName(self._root,"Text_server_name")
	self.Text_change_server = g_seekWidgetByName(self._root,"Text_change_server",handler(self,self.showOtherServer)):setString(g_getStrById(50))
	self.Image_change_server = g_seekWidgetByName(self._root,"Image_change_server",handler(self,self.showOtherServer))

	self:addTouchEventListenerWithType(self.nodes.Text_help_3, handler(self, self.openUserAgreement))
	self.nodes.Text_help_3:setString(g_tab("TAB_local",2007,"s_Describe_cn",true))
	self.nodes.Text_help_4:setString(g_tab("TAB_local",1990,"s_Describe_cn",true))
	self.nodes.Text_decl0:setString(g_tab("TAB_local",1992,"s_Describe_cn",true))
	self.nodes.Text_decl1:setString(g_tab("TAB_local",1155,"s_Describe_cn",true))
	self.nodes.Text_decl2:setString(g_tab("TAB_local",1156,"s_Describe_cn",true))
	self.nodes.Text_decl3:setString(g_tab("TAB_local",1157,"s_Describe_cn",true))
	self.nodes.Text_decl4:setString(g_tab("TAB_local",1158,"s_Describe_cn",true))
	self:addTouchEventListenerWithType(self.nodes.Text_help_4, handler(self, self.openUserAgreement))
	self.ischeckbox = true
	self:addTouchEventListenerWithType(self.nodes.CheckBox_help, handler(self, self.checkUserAgreement))

	self:addTouchEventListenerWithType(self.nodes.Button_announcement, handler(self, self.openNiotice))

	g_EntGame = false
	if self._args.switchAcount then
	else
		self:initLastLogin()
	end

	if device.platform == "android" or device.platform == "ios" then
		self.Button_change_login:hide()
		if device.platform == "ios" and FAXINGNAME ~= "xmt" and FAXINGNAME ~= "xmt2" then
			-- IOS_CHECK_PACK_VERSION = 4
		 	local url = console_ip_address.."/master/GM/api/get_honest?accountid="..GameUserDefault.getString("userID_"..FAXINGNAME).."&edition="..IOS_CHECK_PACK_VERSION
		 	print('-url', url)
	     	GameHttp:create(url, nil, function(returnType, response)
	     		--print(response)
	     		g_authentication = tonumber(response)
				print('----g_authentication------', g_authentication)
	        	if g_sdkThirdPlatUserId then --sdk登陆过
					self:userLogin()
				else
					sdk_UserLogin()
				end
				
	        end )
	    else
	    	g_authentication = 0
	    	if g_sdkThirdPlatUserId then --sdk登陆过
				self:userLogin()
			else
				sdk_UserLogin()
			end
	    end
	else
		self:userLogin()
	end
	AudioUtils.playMusic('login')

	self.nodes.Panel_effect:removeAllChildren()
	local effect = GameEffect.createEffect(self,4, 91, nil, nil, false, true)
	effect:setScale(0.6)
	effect:setPosition(cc.p(self.nodes.Panel_effect:getContentSize().width / 2, 0))
	effect:setAnimation(0,"animation",true)
	effect:addTo(self.nodes.Panel_effect)

	if g_is_ios_check then
		self.nodes.Panel_effect:hide()
	end


	if g_is_ios_check then
	else
		local url = console_ip_notice_address .."/master/GM/api/switchpay"
		GameHttp:create(url, nil, function(returnType, response)
			if tonumber(response) == 1 then
				g_server_is_closed = false
			else
				g_server_is_closed = true
			end
	    end )
    end

	-- local grayColor = cc.c4b(0, 0, 0,1)
	-- local layer = cc.LayerColor:create(grayColor)
	-- -- pos.x = pos.x - (node:getContentSize().width*(node:getAnchorPoint().x)) +  self.Abscissa
	-- -- pos.y = pos.y - (node:getContentSize().height*(node:getAnchorPoint().y))
	-- layer:setPosition(100,100)
	-- layer:setContentSize(100,100)
	-- self._root:addChild(G_test:icon(8001))
	-- self._root:addChild(G_test:icon(1400411))
		-- G_test:icon(8001)
		-- G_test:icon(1400411)
	-- local draw_manager = cc.DrawNode:create() 

	-- layer:addChild(draw_manager)

	-- draw_manager:drawDot(cc.p(100,100),100,cc.c4b(0,0,0,1))
end

function UILoginMain:openUserAgreement(sender)
	if sender == self.nodes.Text_help_3 then
		g_openDlgWithName('UILoginAgree', nil, {sender = 'Privacy'})
	elseif sender == self.nodes.Text_help_4 then
		g_openDlgWithName('UILoginAgree', nil, {sender = 'UserAgree'})
	end
end

function UILoginMain:openfacebook()
	sdk_openUrl(g_tab("TAB_local",2012 ,"s_Describe_cn"))
end

function UILoginMain:openNiotice()
	g_openDlgWithName('UILoginNotice', nil, {sender = 'UserAgree'})
end

function UILoginMain:showClean()
	g_openDlgWithName("UISureAgain"):setData(g_getStrById(3037), function()
		local pathToSave = cc.FileUtils:getInstance():getWritablePath()
        g_rmdir(pathToSave.."src/")
        g_rmdir(pathToSave.."res/")
        local bigVersion = 0
	    if cc.FileUtils:getInstance():isFileExist("src/version_big") then
	        bigVersion = cc.FileUtils:getInstance():getStringFromFile("version_big")
	    else
	        bigVersion = cc.FileUtils:getInstance():getStringFromFile(cc.ZipUtils:EncryptStr("version_big",AESKEY))
	    end
	    dump(bigVersion)
	    g_versonByRemove = bigVersion

	    g_manager:cleanAll()
	    g_openDlgWithName("Logo"):playAcitonHealthyEnd()
	end)
end

function UILoginMain:checkUserAgreement()
	-- print('---------self.ischeckbox:', self.ischeckbox)
	if self.ischeckbox == true then
		self.ischeckbox = false
		self.nodes.CheckBox_help:setSelected(true)
	else
		self.ischeckbox = true
		self.nodes.CheckBox_help:setSelected(false)
	end
	-- print('---------self.ischeckbox:', self.ischeckbox)
end

function UILoginMain:showOtherServer()
	if g_is_ios_check then
	else
		g_openDlgWithName("UILoginServer")
	end
end

function UILoginMain:setAccountAnPsd(account,passwd)
	self.account = account
	self.passwd = passwd
end

function UILoginMain:userLogin()
	print("-----self.account----",self.account)
	print("-----self.passwd----",self.passwd)
	if self.account and self.account ~= "" then
		local reader = login_pb.MSG_LOGIN_LOGIN_ACCOUNT_REQ()
		reader.account = self.account
		reader.passwd = self.passwd
		reader.version = g_getVersionId()
		reader.channel = tostring(g_sdkChannelId)
		reader.mac		= ""
		reader.platform = ""
		reader.net = ""
		reader.device = ""
		reader.device_type = ""
		reader.imei = ""
		reader.uuid = ""
		if g_is_ios_check then
			reader.uuid = "1"
		end
		self.account = reader.account
		self.passwd = reader.passwd
		print('g_authentication', g_authentication == 1, g_authentication)
		reader.needidcard = g_authentication or 0
		NetWorkManager.sendMsg(msg_pb.MSGID_LOGIN_LOGIN_ACCOUNT_REQ, reader)
	end
end

function UILoginMain:sdkUserLogin(userId,g_sdkTokenId)
	print("-sdk 登录服务器---------------------",userId,g_sdkChannelId)
	local reader = login_pb.MSG_LOGIN_AUTOENTER_GAME_REQ()
	reader.account = userId
	reader.passwd = userId
	reader.token = g_sdkTokenId
	reader.version = g_getVersionId()
	reader.channel = tostring(g_sdkChannelId)
	reader.mac		= ""
	reader.platform = ""
	reader.relogin = 0
	reader.net = ""
	reader.device = ""
	reader.device_type = ""
	reader.imei = ""
	if g_is_ios_check then
		reader.uuid = "1"
	else
		reader.uuid = ""
	end

	self.account = userId
	self.passwd = userId
	reader.needidcard = g_authentication or 0
	NetWorkManager.sendMsg(msg_pb.MSGID_LOGIN_AUTOENTER_GAME_REQ, reader)
end

function UILoginMain:initLastLogin()
	local account =  GameUserDefault.getString("userID_"..FAXINGNAME)
	local passwd =  GameUserDefault.getString("userPwd_"..FAXINGNAME)
	print("self.account",self.account)
	if account and account ~= "" then
		self.account = account
		self.passwd = passwd
	end
end

function UILoginMain:showLogin()
	if device.platform == "android" or device.platform == "ios" then
		sdk_UserLogin()
	else
		g_openDlgWithName("UILogin")
	end
end

function UILoginMain:enterGame()

	if self.ischeckbox == true then

		local time = tonumber(os.date("%H",g_server_time))
		local weak = os.date("%w",g_server_time)
		local age = 0
		local isHoliday = false
		
		print("进入游戏成功,开始创建角色",g_id_card)
		if #g_id_card >= 15 and FAXINGNAME ~= "xmt" then
			local year = tonumber(os.date("%Y",g_server_time)) - tonumber(string.sub(g_id_card,7,10))
			local month = tonumber(os.date("%m",g_server_time)) - tonumber(string.sub(g_id_card,11,12))
			local day = tonumber(os.date("%d",g_server_time)) - tonumber(string.sub(g_id_card,13,14))
			age = year
			if (month == 0 and day < 0) or month < 0 then
				age = year - 1
			end

			for i,v in ipairs(g_tab("TAB_Holiday")) do
				if v.Year == tonumber(os.date("%Y",g_server_time)) and v.Month == tonumber(os.date("%m",g_server_time)) and v.Day == tonumber(os.date("%d",g_server_time))  then
					if v.IsHoliday == 1 then
						isHoliday = true
					end
					break
				end
			end
		end
		
		if not isHoliday and (time ~= 20) and (#g_id_card < 15 or age < 18) and g_authentication == 1 and device.platform == "ios" then
			g_openDlgWithName("UISureAgain", DlgManager._tips):setData(g_getStrById(3262),function ( ... )
				-- os.exit()
			end)
			return 
		end

		if not g_EntGame then
			g_EntGame = true
			local reader = login_pb.MSG_LOGIN_ENTER_GAME_REQ()
			reader.serverid = self.selectServerId
			NetWorkManager.sendMsg(msg_pb.MSGID_LOGIN_ENTER_GAME_REQ,reader)
		end
		
	else
		g_showTipsById(1603)
	end
end

function UILoginMain:changeServer(serverid)
	g_EntGame = false
	self.selectServerId = serverid
	LoginCache.last_server = serverid
	local server = LoginCache.getServerInfoById(serverid)
	self.Text_server_name_fu:setString(server.title)
	self.Text_server_name:setString(server.name)
	self.svrstate = self.svrstate or {3, 5, 2, 1} --爆满/火热/流畅/维护
	local StateIndex = table.indexOf(self.svrstate, server.status)
	if not StateIndex then
		self.nodes.Image_server_icon:hide()
	else
		self.nodes.Image_server_icon:show()
		self.nodes.Image_server_icon:loadTexture('ui_loginserver_'..StateIndex..'.png', 1)
	end
	if server.flag == 1 or server.flag == 2 then
		self.nodes.Image_23:show()
	else
		self.nodes.Image_23:hide()
	end
	print("changeServerid ",serverid)

end

function UILoginMain:updateDraw()
	local server = LoginCache.getLastServer()
	if server then
		self.Panel_ready_login:show()
		self.Button_login_show:hide()
		self.Button_change_login:show()
		self.Text_server_name_fu:setString(server.title)
		self.Text_server_name:setString(server.name)
		self.selectServerId = server.id
		if device.platform == "android" or device.platform == "ios" then
			self.Button_change_login:hide()
		end
		g_serverid = self.selectServerId
	  	g_server_name = server.name
	end
end

function UILoginMain:switchAcount( ... )
	self.account = ""
	self:userLogin()
end

function UILoginMain:update()
	-- if g_loadingImg then
	-- 	self:delayFunc(function ()
	-- 		NetWorkManager.reConnect()
	-- 	end, 2)
	-- end
end

function UILoginMain:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_LOGIN_LOGIN_ACCOUNT_RESP or msgId == msg_pb.MSGID_LOGIN_AUTOENTER_GAME_RESP then
		if reader.returncode == 0 then
			g_account = self.account
			g_passwd = self.passwd
			g_id_card = reader.account.idcard
			-- g_summonrecharge = 0
			g_server_time = reader.servertime
			print("登录成功")
			GameUserDefault.setString("userID_"..FAXINGNAME,self.account)
			GameUserDefault.setString("userPwd_"..FAXINGNAME,self.passwd)
			self:updateDraw()
			g_closeDlgWithName("UILogin")

			g_sdkChannelId = g_sdkChannelId or 0
	    	local url = console_ip_notice_address.."/master/GM/api/getresource?version="..g_getBigVersionId().."&channel="..g_sdkChannelId
	    	print("===url==",url)
			GameHttp:create(url, nil, function(returnType, response)
				print("response",response)
				if response == "" or response == "null" then
					return
				end
				response = string.gsub(response, "\\", "")
	        	local versionData = json.decode(response)
	        	dump(versionData)
	        	g_dowload_small_net_data = versionData

			    if GameUserDefault.getString("is_compressed"..#g_dowload_small_net_data.downurls) == "ok" then
			    	g_is_commpress_over = true
			    end

		    end )
			if g_authentication == 1 and reader.authentication == 0 and FAXINGNAME ~= "xmt" and  device.platform == "ios" then
				g_openDlgWithName("UIRealName",DlgManager._tips,{1,g_sdkUserId})
			end
		else
			if reader.returncode == 1269 and FAXINGNAME ~= "xmt" then
				-- g_openDlgWithName("UIRealName",DlgManager._tips,{1,g_account})
				g_openDlgWithName("UISureAgain", DlgManager._tips):setData(g_getStrById(3261), nil, nil, nil, nil, nil, nil, true)
			end
		end
	elseif msgId == msg_pb.MSGID_LOGIN_ENTER_GAME_RESP then
		if reader.returncode == 0 then
			g_EntGame = true
		else
			g_EntGame = false
		end

		if reader.returncode == msg_pb.ERR_PLAYER_NO_EXIST then
			print("开始创角")

			local time = tonumber(os.date("%H",g_server_time))
			local weak = os.date("%w",g_server_time)
			local age = 0
			local isHoliday = false
			
			print("进入游戏成功,开始创建角色",g_id_card)
			if #g_id_card >= 15 and FAXINGNAME ~= "xmt" then
				local year = tonumber(os.date("%Y",g_server_time)) - tonumber(string.sub(g_id_card,7,10))
		        local month = tonumber(os.date("%m",g_server_time)) - tonumber(string.sub(g_id_card,11,12))
		        local day = tonumber(os.date("%d",g_server_time)) - tonumber(string.sub(g_id_card,13,14))
		        age = year
		        if (month == 0 and day < 0) or month < 0 then
		            age = year - 1
		        end

				for i,v in ipairs(g_tab("TAB_Holiday")) do
					if v.Year == tonumber(os.date("%Y",g_server_time)) and v.Month == tonumber(os.date("%m",g_server_time)) and v.Day == tonumber(os.date("%d",g_server_time))  then
						if v.IsHoliday == 1 then
							isHoliday = true
						end
						break
					end
				end
		    end
			
			if not isHoliday and (time ~= 20) and (#g_id_card < 15 or age < 18) and g_authentication == 1 and device.platform == "ios" then
				g_openDlgWithName("UISureAgain", DlgManager._tips):setData(g_getStrById(3262),function ( ... )
					-- os.exit()
				end)
			else
				if GAME_NAME == "xiyou" then
					g_openDlgWithName("UIRole", DlgManager._border)
				else
					-- if device.platform == 'windows' then
						if g_is_ios_check then
							g_openDlgWithName('UILoading', DlgManager._touchLayer, {open = true})
						else
							g_openDlgWithName("UITheFirst", DlgManager._border, {battleId = 1})
							self:close()
						end
					-- else
						-- g_openDlgWithName('UILoading', DlgManager._touchLayer, {open = true})
					-- end
				end
			end	
			
		elseif reader.returncode == 0 then
			print("进入游戏成功,有角色")
			-- if device.platform == 'windows' then
			-- 	local reader = player_pb.MSG_PLAYER_ENTER_SECEN_REQ()
			-- 	reader.channel = 0
			-- 	NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_ENTER_SECEN_REQ,reader)
			-- else
				g_openDlgWithName('UILoading', DlgManager._touchLayer, {msg = true})
				self:close()
			-- end
		else
			print("进入游戏失败")
		end
		-- self:textFight()
    elseif msgId == msg_pb.MSGID_PLAYER_ENTER_SECEN_RESP then
		-- g_id_card = reader.id_card
		-- g_summonrecharge = reader.summonrecharge
		-- g_catchcount = reader.catchcount
		-- if reader.returncode == 0 then
			print("到登录界面")
			self:setUserEntertimes(reader)
		-- elseif reader.returncode == msg_pb.ERR_LOGINTIMEOUT then
		-- 	g_openDlgWithName("UIRealName",nil,{5})
		-- else
		-- 	if reader.sumlogintime ~= 0 then
		-- 		g_openDlgWithName("UIRealName",nil,{3})
		-- 	end
		-- 	if reader.growup ~= 0 then
		-- 		g_openDlgWithName("UIRealName",nil,{4})
		-- 	end
		-- end

		
	elseif msgId == msg_pb.MSGID_ITEM_BAG_RESP then
		g_closeDlgWithName('UILogin')
		
		-- g_city_activity = g_openDlgWithName("UICityActivity",DlgManager._ui, nil, 999)
		-- g_main_home_title = g_openDlgWithName("UIMainHomeTitle")
		-- g_main_home = g_openDlgWithName("UIMainHome")
		-- g_city = g_openDlgWithName("UICity",DlgManager._view)
		-- g_main_chat = g_openDlgWithName("UIMainHomeChat")
		-- if g_tab("TAB_Source",74 ,"NeedPlayerLv") > g_player.lv then
		-- 	if g_main_chat then
		-- 		g_main_chat:hide()
		-- 	end
			
		-- else
		-- 	if g_main_chat then
		-- 		g_main_chat:show()
		-- 	end
		-- 	-- g_main_chat:show()  
		-- end
		self:close()
	end
end

function UILoginMain:onEnter( ... )
	if not g_is_ios_check then
		g_openDlgWithName('UILoginNotice', nil, {sender = 'UserAgree'})
	end
end

function UILoginMain:onExit( ... )
end

function UILoginMain:setUserEntertimes(reader)
	local defaultva = GameUserDefault.getString("userenter_"..reader.player.id)
    if defaultva ~= "" then
    	local strs = string.split(defaultva, '~')
    	local years = tonumber(strs[1])
    	local times = tonumber(strs[2])
    	if years ~= tonumber(os.date("%j",socket.gettime())) then
    		g_player.entertimes = 1
    		GameUserDefault.setString("userenter_"..reader.player.id,os.date("%j",socket.gettime())..'~'..1)
    		GameUserDefault.setString('tre_remind_'..g_player.id, 'false')
    		GameUserDefault.setString('tre_remind_else_'..g_player.id, 'false')
    	else
    		times = times + 1
    		g_player.entertimes = times
    		-- print('----------------userenter_------------times:'..times)
    		GameUserDefault.setString("userenter_"..reader.player.id,os.date("%j",socket.gettime())..'~'..times)
    	end
    else
    	g_player.entertimes = 1
    	GameUserDefault.setString("userenter_"..reader.player.id,os.date("%j",socket.gettime())..'~'..1)
    end
end

return UILoginMain