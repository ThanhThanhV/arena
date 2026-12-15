local UIRole = class("UIRole",UIBase)

function UIRole:onInit()
	self.csbPath = "res/ccs/UIRole.csb"
	self:createNode()

	self.Button_role = g_seekWidgetByName(self._root,"Button_role",handler(self,self.sureCreate))
	self.Button_role:setTouchEnabled(false)
	self.Text_role = g_seekWidgetByName(self._root,"Text_role")

	
	UIBase:addTouchEventListenerWithType(self._root,handler(self,self.closeUI))
	
	self.selectIndex = 1
	self.Button_man = g_seekWidgetByName(self._root,"Button_man",handler(self,self.selectPlayer))
	self.Button_man.index = 1
	self.Button_women = g_seekWidgetByName(self._root,"Button_women",handler(self,self.selectPlayer))
	self.Button_women.index = 2

	self.Text_man = g_seekWidgetByName(self._root,"Text_man")
	self.Text_women = g_seekWidgetByName(self._root,"Text_women")

	self.name = self:roleName()
	g_sdk_uploadDatasByServer('ui_role')
	if FAXINGNAME == 'moya' then
		self.nodes.Text_role_tips:setString('')
	end

	self.Button_change = g_seekWidgetByName(self._root,"Button_change",handler(self,self.randomName))
	self:setButton()

    local TextField_name = g_seekWidgetByName(self._root,"TextField_name")
	self.TextField_name = g_replaceInputFiled(TextField_name, "", TextField_name:getColor(), TextField_name:getFontSize(),nil,nil,nil,1)

	local TextField_code = g_seekWidgetByName(self._root,"TextField_code")
	self.TextField_code = g_replaceInputFiled(TextField_code, "", TextField_code:getColor(), TextField_code:getFontSize(),nil,nil,nil,0,g_getStrById(1677))
	self.TextField_code:hide()
	self.gameEffect = GameEffect.createEffect(self,4, 135, nil, function(event)
        if event.animation == 'animation' then
            self.gameEffect:setAnimation(0, 'animation2', true)
			self.TextField_name:setString(self.name)
			self.TextField_code:show()
        end
    end, false, true)
    self.gameEffect:addTo(self.nodes.Panel_effect_show)
    self.gameEffect:setPosition(self.nodes.Panel_effect_show:getContentSize().width / 2, self.nodes.Panel_effect_show:getContentSize().height / 2)
    self.gameEffect:setAnimation(0, 'animation', false)

 --    initScene2Scripts()
	-- initScene3Scripts()
	-- initScene4Scripts()
	self.Button_role:setTouchEnabled(true)
end

function UIRole:randomName(  )
	self.name = self:roleName()
	self.TextField_name:setString(self.name)
	g_sdk_uploadDatasByServer('rod_name')
end

function UIRole:roleName()
	self.data = g_tabSrc("TAB_RandomName")
	self.fristName = self.data[math.random( 1,#self.data )].s_FirstName
	if self.selectIndex == 1 then
		self.lastName = self.data[math.random( 1,#self.data )].s_LastName
	else
		self.lastName = self.data[math.random( 1,#self.data )].s_GirlLastName
	end
	local str = self.fristName..self.lastName
	local s , l = g_name_check_Tai(str)
	if l > 64 then
		return self:roleName()
	end
	return self.fristName..self.lastName
end

function UIRole:selectPlayer(sender)
	self.selectIndex = sender.index
	self:setButton()
end

function UIRole:setButton( ... )
	self.Button_man:setBright(false)
	self.Button_women:setBright(false)
	self.nodes.Image_man_select:hide()
	self.nodes.Image_women_select:hide()
	if self.selectIndex == 1 then
		self.Button_man:setBright(true)
		self.nodes.Image_man_select:show()
		-- self.nodes.Image_4:loadTexture('ui_role_5.png', 1)
		g_loadTextureByCode(self.nodes.Image_4,"res/icon/Role/role_1.png",self)
	else
		self.Button_women:setBright(true)
		self.nodes.Image_women_select:show()
		-- self.nodes.Image_4:loadTexture('ui_role_6.png', 1)
		g_loadTextureByCode(self.nodes.Image_4,"res/icon/Role/role_2.png",self)
	end
end

function UIRole:closeUI( ... )
	NetWorkManager.sendMsg(msg_pb.MSGID_LOGIN_BACK_REQ)
	self:close()
end

function UIRole:sureCreate( ... )
	if self.createsucc then
		return
	end
	if not self.TextField_name then
		return
	end
	if self.TextField_name:getString() == "" then
		print("dd--")
		return
	end

	if not g_checkDesIsOk(self.TextField_name:getString()) then
		g_showTipsById(494)
		return
	end
	
	if string.find(self.TextField_name:getString()," ") then
		g_showTipsById(494)
		return
	end

	local ProvinceId = tonumber(g_versionData.proCode) or 110000
    local CityId = tonumber(g_versionData.cityCode) or 110101
    if not LocalData.areaData[ProvinceId] then
        ProvinceId = 110000
    end
    if not LocalData.areaData[ProvinceId][CityId] then
        for k,v in pairs(LocalData.areaData[ProvinceId]) do
            CityId = v.CityId
            break
        end
    end
    if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
    	self.weiName,len = g_name_check_Tai(self.TextField_name:getString())
    	if len > 64 then
    		g_showTipsById(3843)
    		return
    	end
    else
	    if filter_spec_chars(self.TextField_name:getString()) then
	    	g_showTipsById(2737)
	    	return
	    end
	end

	local readerReq = player_pb.MSG_PLAYER_CREATE_PLAYER_REQ()
	if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
		dump(weiName,"weiName")
		dump(self.weiName,"self.weiName")
		readerReq.name = self.weiName
	else
		readerReq.name = self.TextField_name:getString()
	end
	
	readerReq.configid = self.selectIndex
	readerReq.province = ProvinceId
	readerReq.city = CityId
	if g_is_ios_check then
		readerReq.versionid = IOS_CHECK_PACK_VERSION
	else
		readerReq.versionid = 0
	end
	g_player = g_player or {}
	g_player.name = self.TextField_name:getString()
	-- g_player.configid = self.selectPanel.index
	g_player.lv = 1
	g_sdk_uploadDatasByServer('crate_role')
	NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_CREATE_PLAYER_REQ,readerReq)

	if FAXINGNAME == 'moya' then
		self.nodes.Text_role_tips:setString(g_getStrById(3778))
	end
end

function UIRole:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_PLAYER_CREATE_PLAYER_RESP then
		if reader.returncode == 0 then
			self.createsucc = true
			print("创建角色返回")
			g_role_create_time = reader.createtime
			g_player.id = reader.playerid
			printLog(reader)
			-- g_sdkChannelId = tonumber(g_sdkChannelId) or 0
			local reader = player_pb.MSG_PLAYER_ENTER_SECEN_REQ()
			if not g_sdkChannelId then
				reader.channel = ''
			else
				reader.channel = g_sdkChannelId..''
			end
			reader.language = ''
			reader.languageType = g_lang_classtype()..''
			NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_ENTER_SECEN_REQ,reader)
			if device.platform == "android" or device.platform == "ios" then
				sdk_updateUserInfo("CreateRole")
			end
			g_bindImeiID()
			if sdk_reportInfo then
				sdk_reportInfo("create")
			end
			if FAXINGNAME == 'moya' then
				sdk_moyaevent('CreateGameRole', '')
			end
			g_sdk_uploadDatasByServer('end_role')
		else
			print("创建角色失败")
			g_sdk_uploadDatasByServer('repeat_name')
		end
	elseif msgId == msg_pb.MSGID_LOGIN_BACK_RESP then
		-- printLog(reader)
	elseif msgId == msg_pb.MSGID_PLAYER_ENTER_SECEN_RESP then
		if reader.returncode == 0 then
			print(" 开始加载进入游戏")
			-- self:close()
		end
	elseif msgId == msg_pb.MSGID_ITEM_BAG_RESP then
		print(" 开始加载进入游戏")
		
		g_needReplaceRes()
    
		g_city_activity = g_openDlgWithName("UICityActivity",DlgManager._ui, nil, 999)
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
		self:close()
	end
end

return UIRole