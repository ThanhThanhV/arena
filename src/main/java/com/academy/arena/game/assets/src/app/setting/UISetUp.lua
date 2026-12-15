--
-- Author: lxx
-- Date: 2019-05-22 11:21:06
-- 设置界面
local UISetUp = class("UISetUp", UIBase)

function UISetUp:onInit()
	self.csbPath = "res/ccs/UISetUp.csb"
	self:createNode()
	g_manager:find("MapRoad"):lockUI()
	g_seekWidgetByName(self._root, "Panel_touch", handler(self, self.closeUI))
	g_seekWidgetByName(self._root, "Text_close")

	g_seekWidgetByName(self._root, "Text_title")
	self.Text_music = g_seekWidgetByName(self._root, "Text_music")
	self.Text_sound = g_seekWidgetByName(self._root, "Text_sound")
	self.Text_frame = g_seekWidgetByName(self._root, "Text_frame")
	self.Text_num = g_seekWidgetByName(self._root, "Text_num")
	
	-- g_seekWidgetByName(self._root, "Text_switch")
	-- g_seekWidgetByName(self._root,"Text_resolution_0")
	-- g_seekWidgetByName(self._root, "Text_service")
	
	local isOpenMusic = GameUserDefault.getString("music") == "open"
	local isOpenEffect = GameUserDefault.getString("effect") == "open"
	local isOpenHurtNum = GameUserDefault.getString("hurtNum") == "open"
	
	self.CheckBox_music = g_seekWidgetByName(self._root, "CheckBox_music")
	self.CheckBox_music:addEventListenerCheckBox(handler(self, self.selectedEvent) )
	self.CheckBox_music:setSelected(isOpenMusic)
	self.CheckBox_music.name = "music"
	local isHighPic = GameUserDefault.getString("highPic") == "open"
	if g_is_ios_check then
	else
		self.CheckBox_frame = g_seekWidgetByName(self._root, "CheckBox_frame")
		self.CheckBox_frame:addEventListenerCheckBox(handler(self, self.selectedEvent) )
		self.CheckBox_frame.name = "highPic"
		self.CheckBox_frame:setSelected(isHighPic)
	end
	self.CheckBox_sound = g_seekWidgetByName(self._root, "CheckBox_sound")
	self.CheckBox_sound:addEventListenerCheckBox(handler(self, self.selectedEvent) )
	self.CheckBox_sound:setSelected(isOpenEffect)
	self.CheckBox_sound.name = "effect"
	-- GameUserDefault.setInteger(g_player.name.."Muc",1)
	-- self.Button_switch = g_seekWidgetByName(self._root, "Button_switch", handler(self, self.swithFunc))

	-- self.Text_id_num = g_seekWidgetByName(self._root,"Text_id_num")
	-- self.Text_id_num:setString(g_player.id)

	-- self.Button_service = g_seekWidgetByName(self._root,"Button_service",handler(self,self.showService)):hide()

	-- if FAXINGNAME == "shandian" and not g_is_ios_check then
	-- 	self.Button_service:show()
	-- 	g_seekWidgetByName(self._root, "Text_switch"):setString(g_getStrById(1821))
	-- elseif FAXINGNAME == "yunding" and not g_is_ios_check then
	-- 	self.Button_service:show()
	-- 	g_seekWidgetByName(self._root, "Text_switch"):setString(g_getStrById(1821))
	-- else
	-- 	self.Button_switch:setPositionX(display.width/2)
	-- end

	-- self.Text_resolution = g_seekWidgetByName(self._root,"Text_resolution")

	self.CheckBox_num = g_seekWidgetByName(self._root, "CheckBox_num")
	self.CheckBox_num:addEventListenerCheckBox(handler(self, self.selectedEvent) )
	self.CheckBox_num:setSelected(isOpenHurtNum)
	self.CheckBox_num.name = "hurtNum"

	self:setText()

end
function UISetUp:closeUI( ... )
	self:close()
    g_manager:find("MapRoad"):unlockUI()
end
function UISetUp:showService( ... )
	sdk_showService()
end

function UISetUp:swithFunc()
	-- if device.platform == "ios" or device.platform == "android" then
	-- 	sdk_UserLoginOut()
	-- else
	if device.platform == "windows" then
		NetWorkManager.sendMsg(msg_pb.MSGID_LOGIN_BACK_REQ)
		g_manager:cleanAll()
		g_openDlgWithName("UILogin")
	elseif tonumber(g_sdkChannelId) == 95 then --应用宝流程特殊
		g_topLayerTouchFalse()
		g_manager:backLogin(true)
	elseif FAXINGNAME == "legu" then
		sdk_UserLoginOut()
		NetWorkManager.sendMsg(msg_pb.MSGID_LOGIN_BACK_REQ)
		g_manager:cleanAll()
		g_openDlgWithName("UILogin")
	elseif FAXINGNAME == "shandian" then
		-- sdk_UserLoginOut()
		-- NetWorkManager.sendMsg(msg_pb.MSGID_LOGIN_BACK_REQ)
		-- g_manager:cleanAll()
		-- g_openDlgWithName("UILogin")
		sdk_showUserCenter()
	elseif FAXINGNAME == "yunding" and g_is_ios_check then
		NetWorkManager.sendMsg(msg_pb.MSGID_LOGIN_BACK_REQ)
		g_manager:cleanAll()
		g_openDlgWithName("UILogin")
	elseif FAXINGNAME == "yunding" or FAXINGNAME == "moya" or string.find(FAXINGNAME,"moya") then
		sdk_showUserCenter()
	elseif device.platform == "ios" then
		sdk_UserLoginOut()
	else
		sdk_UserLoginOut()
	end
end

function UISetUp:selectedEvent(sender, eventType)
	
-- print(eventType,ccui.CheckBoxEventType.selected)
	if sender:getName() == "CheckBox_music" then
		GameUserDefault.setMusicSetting()
	elseif sender:getName() == "CheckBox_sound" then
		GameUserDefault.setEffectSetting()
	elseif sender:getName() == "CheckBox_frame" then
		GameUserDefault.setHighPicSetting()
	elseif sender:getName() == "CheckBox_num" then
		GameUserDefault.setHurtNumSetting()	
	end
	self[sender:getName()]:setSelected(GameUserDefault.getString(sender.name)=="open")
	self:setText()
end

function UISetUp:setText( )
	if GameUserDefault.getString("music") == "open" then
		
		self.Text_music:setString(g_getStrById(142))
	else
		self.Text_music:setString(g_getStrById(143))
	end

	if GameUserDefault.getString("effect") == "open" then
		self.Text_sound:setString(g_getStrById(142))
	else
		self.Text_sound:setString(g_getStrById(143))
	end	
	if GameUserDefault.getString("highPic") == "open" then
		self.Text_frame:setString(g_getStrById(142))
	else
		self.Text_frame:setString(g_getStrById(143))
	end	
	if GameUserDefault.getString("hurtNum") == "open" then
		self.Text_num:setString(g_getStrById(142))
	else
		self.Text_num:setString(g_getStrById(143))
	end	
end

return UISetUp