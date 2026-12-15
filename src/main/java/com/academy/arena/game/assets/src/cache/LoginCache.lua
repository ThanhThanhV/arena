local LoginCache = {}
LoginCache.servers = {}

function LoginCache.initLoginInfo(reader)
	LoginCache.servers = {}
	LoginCache.actors = {}
	LoginCache.last_server = reader.account.last_server
	for i,v in ipairs(reader.servers) do
		-- print('-------------------------')
		-- printLog(v)
		local data = {}
		data.id 			= v.id 						--服务器id
	    data.name 			= v.name 					--服务器用名
		data.flag			= v.flag					--标志 1-3 新服|推荐|无标志
		data.status			= v.status					--状态 0-6 0关闭不显示
		data.title			= v.title					--服务器区服名
		data.zone			= v.zone					--战区名
		data.zoneIndex		= v.zoneIndex				--战区id
		data.idname 		= v.idname 					--战区id名称排序
		table.insert(LoginCache.servers,data)
		-- print(i, v)
	end

	for i,v in ipairs(reader.account.actors) do
		local data = {}
		data.id				= v.id			
		data.name			= v.name		
		if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
	        data.name = g_name_decode(v.name)
	    end	
		data.lv				= v.lv			
		data.configid		= v.configid	
		data.serverid		= v.serverid	
		data.logintime		= v.logintime	
		table.insert(LoginCache.actors,data)
	end
	print('--=-=-=-reader.account.last_server.id=-=-=-=-=:', reader.account.last_server)
end

function LoginCache.getServerInfoById(id)
	for i,v in ipairs(LoginCache.servers) do
		if v.id == id then
			return v
		end
	end
end

function LoginCache.getLastServer()
	return LoginCache.getServerInfoById(LoginCache.last_server) or LoginCache.getNewServer()[1]
end

function LoginCache.getNewServer()
	local datas = {}
	for i,v in ipairs(LoginCache.servers) do
		if (v.flag == 1 or v.flag == 2) and v.status ~= 0 then
			table.insert(datas,v)
		end
	end
	table.sort(datas, function(a, b)
		if a.flag ~= b.flag then
			return a.flag > b.flag
		end
		if a.id ~= b.id then
			return a.id > b.id
		end
	end)
	return datas
end

function LoginCache.getHavePlayerServers()
	local servers = {}
	for i,v in ipairs(LoginCache.actors) do
		local data = LoginCache.getServerInfoById(v.serverid)
		table.insert(servers,data)
	end
	return servers
end

function LoginCache.serverIsHaveRole(serverid)
	for i,v in ipairs(LoginCache.actors) do
		if v.serverid == serverid then
			return v
		end
	end
end

function LoginCache.onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_LOGIN_LOGIN_ACCOUNT_RESP or msgId == msg_pb.MSGID_LOGIN_AUTOENTER_GAME_RESP then
		if reader.returncode == 0 then
			LoginCache.initLoginInfo(reader)
		end
	elseif  msgId == msg_pb.MSGID_LOGIN_ENTER_GAME_RESP then
		g_zone_subtime = reader.subTime
	end
end

return LoginCache