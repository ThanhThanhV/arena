local UIGuildQuit = class("UIGuildQuit",UIBase)

function UIGuildQuit:onInit()
	self.csbPath = "res/ccs/UIGuildQuit.csb"
	self:createNode()
	self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.closeUI))
	self.Button_Close = g_seekWidgetByName(self._root,"Button_Close",handler(self,self.closeUI))
	self.Button_Sure = g_seekWidgetByName(self._root,"Button_Sure",handler(self,self.sureAgain))
	self.Text_sure = g_seekWidgetByName(self._root,"Text_sure")
	self.Text_sure:setString(g_getStrById(73))
	self.Text_close = g_seekWidgetByName(self._root,"Text_close")
	self.Text_close:setString(g_getStrById(74))
	self.Image_title = g_seekWidgetByName(self._root,"Image_title")
	self.Text_tips_quit = g_seekWidgetByName(self._root,"Text_tips_quit")
	self.Text_tips_warning = g_seekWidgetByName(self._root,"Text_tips_warning")
	self._actions:play("window_open",false)
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_31.png",self)
end

function UIGuildQuit:setData(callBack,_type)
	if _type == 1 then --退出
		self.Text_tips_quit:setString(string.format(g_getStrById(455),GuildCache.myGuildData.name))
		if GuildCache.myGuildData.exitcount == 0 then
			self.Text_tips_warning:setString(g_getStrById(457))
		else
			self.Text_tips_warning:setString(g_getStrById(458))
		end
		g_loadTextureByCode(self.Image_title,"res/icon/UITitle/title_"..31 ..".png",self)
	else --解散
		self.Text_tips_quit:setString(string.format(g_getStrById(456),GuildCache.myGuildData.name))
		self.Text_tips_warning:setString(g_getStrById(459))
		g_loadTextureByCode(self.Image_title,"res/icon/UITitle/title_"..32 ..".png",self)
	end
	self.callBack = callBack
	
end

function UIGuildQuit:closeUI()
	self:close()
end

function UIGuildQuit:sureAgain()
	self.ostime = string.split(os.date("%w %H",g_server_time), ' ')
    if (tonumber(self.ostime[1]) == 1 or tonumber(self.ostime[1]) == 3 or tonumber(self.ostime[1]) == 5) then
        g_showTipsById(1915)
        return
    end
	self.callBack()
	self:close()
end

return UIGuildQuit