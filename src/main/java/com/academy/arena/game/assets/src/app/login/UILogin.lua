local UILogin = class("UILogin",UIBase)


function UILogin:onInit()
	self.csbPath = "res/ccs/UILogin.csb"
	self:createNode()
	g_loadTextureByCode(self.nodes.Image_9,"res/icon/UITitle/title_76.png",self)
	local account =  GameUserDefault.getString("userID_"..FAXINGNAME)
	local passwd =  GameUserDefault.getString("userPwd_"..FAXINGNAME)
	self.Panel_action = g_seekWidgetByName(self,"Panel_action",handler(self,self.close))

	local TextField_1 = g_seekWidgetByName(self._root,"TextField_1")
	self.TextField_1 = g_replaceInputFiled(TextField_1, "UILogin (12).png", TextField_1:getColor(), 18,nil,nil,nil,1,account)
	local TextField_2 = g_seekWidgetByName(self._root,"TextField_2")
	self.TextField_2 = g_replaceInputFiled(TextField_2, "UILogin (12).png", TextField_2:getColor(), 18,nil,nil,nil,1,passwd)

	self.TextField_1:setString(account)
	self.TextField_2:setString(passwd)
	local Button_regist = g_seekWidgetByName(self._root,"Button_regist", handler(self,self.userRegist))
	local Button_login = g_seekWidgetByName(self._root,"Button_login", handler(self,self.userLogin))
	
end

function UILogin:userRegist()
	print("=====Regist======",self.TextField_1:getString())
	print("=====Regist======",self.TextField_2:getString())
	if g_isHaveSpecialCharacters(self.TextField_2:getString()) then
		g_showTipsById(494)
		return
	end
	if  self.TextField_1:getString() == "" or self.TextField_2:getString() == "" then
		-- print("请输入账号和密码")
		g_showTipsById(2185)
		return
	end

	local reader = login_pb.MSG_LOGIN_CREATE_ACCOUNT_REQ()
	reader.account = self.TextField_1:getString()
	reader.passwd = self.TextField_2:getString()
	reader.version = g_getVersionId()
	reader.channel = ""
	reader.mac		= ""
	reader.platform = ""
	reader.net = ""
	reader.device = ""
	reader.device_type = ""
	reader.imei = ""
	reader.uuid = ""
	self.account = reader.account
	self.passwd = reader.passwd
	NetWorkManager.sendMsg(msg_pb.MSGID_LOGIN_CREATE_ACCOUNT_REQ,reader)

end

function UILogin:userLogin()
	if  self.TextField_1:getString() == "" or self.TextField_2:getString() == "" then
		-- print("请输入账号和密码")
		g_showTipsById(2185)
		return
	end

	g_manager:find("UILoginMain"):setAccountAnPsd(self.TextField_1:getString(),self.TextField_2:getString())
	g_manager:find("UILoginMain"):userLogin()
end

function UILogin:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_LOGIN_CREATE_ACCOUNT_RESP then
		if reader.returncode == 0 then
			print("注册成功")
			if g_authentication == 1 then
				g_openDlgWithName("UIRealName",nil,{1,self.account})
			end	
			g_manager:find("UILoginMain"):setAccountAnPsd(self.account,self.passwd)
			self:userLogin()
		end
	end
end


return UILogin