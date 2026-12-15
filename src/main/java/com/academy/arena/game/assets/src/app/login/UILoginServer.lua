local UILoginServer = class("UILoginServer",UIBase)

local SERVERNUM = 20
function UILoginServer:onInit()
	self.csbPath = "res/ccs/UILoginServer.csb"
	self:createNode()

	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_74.png",self)
	g_seekWidgetByName(self._root,"Panel_close_server",handler(self,self.close))
	g_seekWidgetByName(self._root,"Button_back",handler(self,self.close))
	
	self.Panel_all_server_item = g_seekWidgetByName(self._root,"Panel_all_server_item") 	--服务器item
	self.ListView_all_server = g_seekWidgetByName(self._root,"ListView_all_server") 		--服务器列表

	self.ListView_some_server = g_seekWidgetByName(self._root,"ListView_some_server") 		--战区列表
	self.Panel_some_server_item = g_seekWidgetByName(self._root,"Panel_some_server_item") 	--战区item
	self:updateLeft()
end

function UILoginServer:getZoneServers()
	local zoneServer = {}
	for i,v in ipairs(LoginCache.servers) do
		if v.status ~= 0 then
			zoneServer[v.zoneIndex] = zoneServer[v.zoneIndex] or {}
			zoneServer[v.zoneIndex].zoneIndex = v.zoneIndex
			zoneServer[v.zoneIndex].servers = zoneServer[v.zoneIndex].servers or {}
			table.insert(zoneServer[v.zoneIndex].servers,v)
		end
	end
	local zonesort = {}
	for k,v in pairs(zoneServer) do
		table.insert(zonesort, v)
	end
	-- dump(zoneServer)
	table.sort( zonesort, function (a,b)
		return a.zoneIndex > b.zoneIndex
	end )

	-- dump(zoneServer)

	for i,v in ipairs(zonesort) do
		table.sort( v,function (a,b)
			return a.idname > b.idname
		end)
	end

	return zonesort
end

function UILoginServer:updateLeft()
	local zoneServer = self:getZoneServers()
	local newServer = LoginCache.getNewServer() --推荐服放在新服第一，同样显示新服
	local actorServer = LoginCache.getHavePlayerServers()

	table.sort(newServer, function(a, b)
		if a.flag ~= b.flag then
			return a.flag > b.flag
		end
		if a.zoneIndex ~= b.zoneIndex then
			return a.zoneIndex > b.zoneIndex
		end
		if a.idname ~= b.idname then
			return a.idname > b.idname
		end
	end)
	self.nodes.Button_recommend.servers = newServer  --新服
	UIBase:addTouchEventListenerWithType(self.nodes.Button_recommend,handler(self,self.touchLeft))

	table.sort(actorServer, function(a, b)
		if a.logintime ~= b.logintime then
			return a.logintime > b.logintime
		end
	end)
	local Panel_some_server_item = self.Panel_some_server_item:clone()
	local Image_selected = g_seekWidgetByName(Panel_some_server_item,"Image_selected"):hide()
	local Text_some_server = g_seekWidgetByName(Panel_some_server_item,"Text_some_server")
	Text_some_server:setString(g_getStrById(1592)) --角色
	Panel_some_server_item.servers = actorServer
	self.ListView_some_server:pushBackCustomItem(Panel_some_server_item)
	UIBase:addTouchEventListenerWithType(Panel_some_server_item,handler(self,self.touchLeft))

	-- dump(zoneServer)
	for i,v in ipairs(zoneServer) do
		table.sort(v.servers, function(a, b)
			if a.id ~= b.id then
				return a.id > b.id
			end
		end)
		local Panel_some_server_item = self.Panel_some_server_item:clone()
		Panel_some_server_item.servers = v.servers
		local Image_selected = g_seekWidgetByName(Panel_some_server_item,"Image_selected"):hide()
		local Text_some_server = g_seekWidgetByName(Panel_some_server_item,"Text_some_server")
		Text_some_server:setString(v.servers[1].zone)
		self.ListView_some_server:pushBackCustomItem(Panel_some_server_item)
		UIBase:addTouchEventListenerWithType(Panel_some_server_item,handler(self,self.touchLeft))
	end

	self:touchLeft(self.nodes.Button_recommend)
end

function UILoginServer:touchLeft(sender)
	-- dump(sender.servers)
	
	if sender == self.nodes.Button_recommend then
		self.nodes.Button_recommend:setBright(true)
		self.nodes.Image_selected_rec:show()
		for i,v in ipairs(self.ListView_some_server:getChildren()) do
			g_seekWidgetByName(v, 'Image_selected'):hide()
		end
	else
		self.nodes.Button_recommend:setBright(false)
		self.nodes.Image_selected_rec:hide()
		for i,v in ipairs(self.ListView_some_server:getChildren()) do
			if v == sender then
				g_seekWidgetByName(v, 'Image_selected'):show()
			else
				g_seekWidgetByName(v, 'Image_selected'):hide()
			end
		end
	end

	if self.Panel_player_select then
		self.Panel_player_select:removeFromParent()
		self.Panel_player_select = nil
	end
	self.svrstate = self.svrstate or {3, 5, 2, 1} --爆满/火热/流畅/维护
	self.ListView_all_server:removeAllItems()
	local data = table.clone(sender.servers)
	for i,v in ipairs(data) do
		local data = LoginCache.serverIsHaveRole(v.id)
		if data then
			v.lv = data.lv
		else
			v.lv = 0
		end
	end
	table.sort( data, function(a,b) 
		if a.lv ~= b.lv then
			return a.lv > b.lv
		else
			return a.id > b.id
		end
	end)
	for i,v in ipairs(data) do
		local Panel_all_server_item = self.Panel_all_server_item:clone()
		local Image_recommend = g_seekWidgetByName(Panel_all_server_item,"Image_recommend")
		local Image_sign = g_seekWidgetByName(Panel_all_server_item,"Image_sign")
		local Text_name_fu = g_seekWidgetByName(Panel_all_server_item,"Text_name_fu")
		local Text_name = g_seekWidgetByName(Panel_all_server_item,"Text_name")
		local Image_have = g_seekWidgetByName(Panel_all_server_item,"Image_have")
		local Image_sever_select = g_seekWidgetByName(Panel_all_server_item,"Image_sever_select")
		Text_name_fu:setString(v.title)
		Text_name:setString(v.name)
		if v.flag == 1 or v.flag == 2 then
			Image_recommend:show()
		else
			Image_recommend:hide()
		end
		local StateIndex = table.indexOf(self.svrstate, v.status)
		if not StateIndex then
			Image_sign:hide()
		else
			Image_sign:show()
			Image_sign:loadTexture('ui_loginserver_'..StateIndex..'.png', 1)
		end
		if LoginCache.serverIsHaveRole(v.id ) ~= nil then
			Image_have:show()
			Panel_all_server_item.isrole = true
		else
			Image_have:hide()
		end
		Image_sever_select:hide()
		Panel_all_server_item.server = v
		Panel_all_server_item.index = i
		self.ListView_all_server:pushBackCustomItem(Panel_all_server_item)
		UIBase:addTouchEventListenerWithType(Panel_all_server_item,handler(self,self.touchRight))
	end
end

function UILoginServer:touchRight(sender)
	if FAXINGNAME == 'moya' or string.find(FAXINGNAME,"moya") then
		sdk_moyaevent('ChooseGameServer', '')
	end
	if sender.isrole == true then
		if self.Panel_player_select then
			self.ListView_all_server:removeItem(self.index)
			self.Panel_player_select = nil
		end
		local Panel_player_select = self.nodes.Panel_player_select:clone()
		local Panel_hero_head = g_seekWidgetByName(Panel_player_select, 'Panel_hero_head')
		local Text_name_fu = g_seekWidgetByName(Panel_player_select, 'Text_name_fu')
		local Text_name = g_seekWidgetByName(Panel_player_select, 'Text_name')
		local Roleserver = LoginCache.serverIsHaveRole(sender.server.id )
		if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
			Text_name_fu:setString(g_name_decode(Roleserver.name))
		else
			Text_name_fu:setString(Roleserver.name)
		end
		
		Text_name:setString('Lv.'..Roleserver.lv)
		local HeadInfo = g_tab("TAB_RoleHead", Roleserver.configid)
	    if not HeadInfo then
	        HeadInfo = g_tab("TAB_RoleHead", 134051)
	    end            
	    g_loadTextureByCode(Panel_hero_head,"res/icon/HeroHead/herohead_".. HeadInfo.s_HeadIcon ..".png",self)
		Panel_player_select.server = sender.server
		Panel_player_select.isroleenter = true
		self.Panel_player_select = Panel_player_select
		self.ListView_all_server:insertCustomItem(Panel_player_select, sender.index)
		self.index = sender.index
		self.ListView_all_server:refreshView()
		self.ListView_all_server:jumpToItem(sender.index, cc.p(0.5,0.5), cc.p(0,0))
		if  table.indexOf(self._args.isNotPlayer,sender.server.id) then
	    	Panel_hero_head:getVirtualRenderer():setState(1)
	    else
	    	Panel_hero_head:getVirtualRenderer():setState(0)
	    	UIBase:addTouchEventListenerWithType(Panel_player_select,handler(self,self.touchRight))
	    end
	elseif sender.isroleenter == true then
		if g_manager:find("UILoginMain") then
			g_manager:find("UILoginMain"):changeServer(sender.server.id)
			g_manager:find("UILoginMain"):enterGame()
		end
		self:close()
	else
		if g_manager:find("UILoginMain") then
			g_manager:find("UILoginMain"):changeServer(sender.server.id)
			g_manager:find("UILoginMain"):enterGame()
		end
		self:close()
	end
end

return UILoginServer