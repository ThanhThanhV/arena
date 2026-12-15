local sSGP_4 = "SGP\4"
local sSysKey = "f6fef1f09a413b7be0b7b260ed9541a5"
local serverSysKey = "a1sn5514a47j01acf6x9yqi4jcfe2f9p"

local NetWorkManager = class("NetWorkManager")
local sInstance = nil
local sStatus = Network_Status_NoConnect
local PACKET_FLAGS_LEN = 0
local PACKET_PAYLOAD_LEN = 4
local PACKET_MESSAGE_ID_LEN = 2
local PACKET_MESSAGE_INDEX = 4
local PACKET_HEADER_LEN = (PACKET_FLAGS_LEN + PACKET_PAYLOAD_LEN + PACKET_MESSAGE_ID_LEN + PACKET_MESSAGE_INDEX)

Network_Status_NoConnect 			= 1
Network_Status_Connected 			= 2
Network_Status_ConnectFailed 		= 3
Network_Status_Closed 				= 4
Network_Status_SGPing				= 5
Network_Status_Authing				= 6
Network_Status_InGame				= 7

SERVER_TIME = nil
g_requireByDecode("sgp_pb")

NetWorkManager._buf = cc.utils.ByteArrayVarint.new(cc.utils.ByteArrayVarint.ENDIAN_BIG)


local scheduler = cc.Director:getInstance():getScheduler()
function NetWorkManager:ctor()
	cc.GameObject.extend(NetWorkManager):addComponent("behavior.EventProtocol"):exportMethods()

	print('')
	print('---------------------')
	print('NetWorkManager - NEW NetWorkManager - NEW  NetWorkManager - NEW ')
	print('NetWorkManager - NEW NetWorkManager - NEW  NetWorkManager - NEW ')
	print('NetWorkManager - NEW NetWorkManager - NEW  NetWorkManager - NEW ')
	print('---------------------')
	print('')
end

function NetWorkManager.sharedInstance()
	if sInstance == nil then
	    sInstance = NetWorkManager.new()
		NetWorkResponse.register(sgp_pb.MSGID_AUTHENTICATE,sgp_pb.MSG_AUTHENTICATE_RESP)
		NetWorkResponse.register(sgp_pb.MSGID_KEEPALIVE,NetWorkManager._receiveKeepAlive)
		NetWorkResponse.register(sgp_pb.MSGID_HTTP_RESPONE,sgp_pb.MSG_HTTP_RESPONE)
		NetWorkResponse.register(sgp_pb.MSGID_CLOSE,NetWorkManager._sgpClose)
		
		
	end
	return sInstance
end

function NetWorkManager._sgpClose()
	print('-=-=-=-=-=--=游戏服重连-=-=-=-=-=-=-=')
	g_createLoadingImg()
	-- NetWorkManager.reConnect()
end

function NetWorkManager._receiveKeepAlive()
	g_last_receivekeep =  socket.gettime()
	-- print("-------------->心跳接受")
	-- print("------------",NetWorkManager.lastReceiveTime , g_server_time)
end

function NetWorkManager.onConnected(event)
	print("服务器链接成功", event.name)
	NetWorkManager._disconnect = nil
	NetWorkManager.lastReceiveTime = g_server_time
	-- NetWorkManager.setStatus(Network_Status_SGPing)
	-- NetWorkManager.socket:send(sSGP_4)
	NetWorkManager.sendAuth()
end

function NetWorkManager.onConnectFailed(event)
	print("服务器链接失败", event.name)
	print("socket status 2", event.name)
   
	
	-- NetWorkManager:dispatchEvent({name = tostring(NET_MSG_CONNECT_FAILED), result_code = 0})
end

function NetWorkManager.onClose(event)
	print("服务器链接失败", event.name)
	print("socket status 3", event.name)

	-- if not g_manager:find("MapRoad") then
		-- g_openDlgWithName("UISureAgain", DlgManager._border):setData("掉线了",function ( ... )
			-- g_enterGameAfterConnect(false)
	-- end)
	-- end
	if g_network_reconnet then
		g_scheduleNodeAction(g_manager,function ( ... )
                    -- funcDes,callBack,needExit,_type,time, cacelCall,moreUIType
                   g_offline_time = g_offline_time or g_server_time
					NetWorkManager.connect(CONNECT_IP_ADDRESS)
        end,1,false,10089)
	end
end

function NetWorkManager.onClosed(event)
	print("socket status 4", event.name)
	-- NetWorkManager:dispatchEvent({name = tostring(NET_MSG_CONNECT_CLOSED), result_code = 0})
    NetWorkManager.setStatus(Network_Status_Closed)
     if g_network_reconnet then
    	g_scheduleNodeAction(g_manager,function ( ... )
                    -- funcDes,callBack,needExit,_type,time, cacelCall,moreUIType
                   g_offline_time = g_offline_time or g_server_time
					NetWorkManager.connect(CONNECT_IP_ADDRESS)
        end,1,false,10092)
	end
end

function NetWorkManager.sendAuth()
	if not g_is_Authentucate then
		g_is_Authentucate = true
		local reader = sgp_pb.MSG_AUTHENTICATE_REQ()
		reader.AuthKey = serverSysKey
		NetWorkManager.sendMsg(sgp_pb.MSGID_AUTHENTICATE,reader) 
	end 
end

function NetWorkManager._parsePackets(byteString)
	local msgs = {}
	-- print("-----------------getMsg",byteString)
	NetWorkManager._buf:setPos(NetWorkManager._buf:getLen() + 1)
	NetWorkManager._buf:writeStringBytes(byteString)
	NetWorkManager._buf:setPos(1)
	-- local flags = nil
	local payloadLen = 0
	local messageId = 0
	-- print("-------协议长度为 1：",NetWorkManager._buf:getAvailable())
	if NetWorkManager._buf:getAvailable() >= 2048 then
		-- release_print("|-------协议长度为",NetWorkManager._buf:getAvailable()/1024 ,"kb","id:",messageId)
	end
	while NetWorkManager._buf:getAvailable() >= PACKET_HEADER_LEN do
		-- flags = NetWorkManager._buf:readByte()
		payloadLen = NetWorkManager._buf:readInt()
		messageId = NetWorkManager._buf:readUShort()
		g_rem_cost = g_rem_cost or GameUserDefault.getLocalData("rem_cost")
		g_rem_cost[messageId] = g_rem_cost[messageId] or 0
		release_print("|-------协议长度为",NetWorkManager._buf:getAvailable()/1024 ,"kb","id:",messageId)
		g_rem_cost[messageId] = g_rem_cost[messageId] + NetWorkManager._buf:getAvailable()/1024
		local index = NetWorkManager._buf:readInt()
		-- print("receive msgId:", messageId,socket.gettime())
		if NetWorkManager._buf:getAvailable() < payloadLen then
			NetWorkManager._buf:setPos(NetWorkManager._buf:getPos() - PACKET_HEADER_LEN)
			break
		else
			local msg = {}
			msg.id = messageId
			msg.payload = nil
			local msgId = msg.id
			if payloadLen > 0 then
				msg.payload = NetWorkManager._buf:readStringBytes(payloadLen)
			end

			msgs[#msgs+1] = msg
		end
	end

	if NetWorkManager._buf:getAvailable() <= 0 then
		NetWorkManager._buf = nil
		NetWorkManager._buf = cc.utils.ByteArrayVarint.new(cc.utils.ByteArrayVarint.ENDIAN_BIG)
	else
		local bytes = NetWorkManager._buf:readStringBytes(NetWorkManager._buf:getLen()- NetWorkManager._buf:getPos()+1)
		NetWorkManager._buf = nil
		NetWorkManager._buf = cc.utils.ByteArrayVarint.new(cc.utils.ByteArrayVarint.ENDIAN_BIG)
		NetWorkManager._buf:writeBuf(bytes)		
		-- local tmp = cc.utils.ByteArrayVarint.new(cc.utils.ByteArrayVarint.ENDIAN_BIG)
		-- NetWorkManager._buf:readBytes(tmp, 1, NetWorkManager._buf:getAvailable())
		-- NetWorkManager._buf = tmp
	end
	if #msgs > 1 then
		print('|收到协议|#'..#msgs, 'time:'..math.floor(socket.gettime()))
	end
	return msgs
end


function NetWorkManager.onData(event)
	NetWorkManager.lastReceiveTime = socket.gettime()
	-- if sStatus == Network_Status_SGPing then
	-- 	if event.data == sSGP_4 then
	--         NetWorkManager.setStatus(Network_Status_Authing)
	-- 		NetWorkManager.sendAuth()
	-- 	end
	-- 	return
	-- end

	local msgs = NetWorkManager._parsePackets(event.data)
	for i=1,#msgs do
		NetWorkManager._receiveKeepAlive()
		local msgId , reader = NetWorkManager.parseMsg(msgs[i])
		if msgId ~= 1001 then
			-- printLog("Recv", msgId, reader)
			print("[RecvMsg]:"..msgId, 'time:'..math.floor(socket.gettime()))
		end
		if msgId ~= sgp_pb.MSGID_KEEPALIVE then
			NetWorkManager.onMessageCache(msgId,reader)
			NetWorkManager._parseMessage(msgId,reader)
			g_manager:onMessage(msgId,reader)
		end
	end
end

function NetWorkManager.setStatus(newStatus)
	sStatus = newStatus
end

function NetWorkManager.sendMsg(msgId,reader)
	if not msgId then
		return
	end
	local payloadData = nil
	local payloadLen = 0
	
	if reader then
		payloadData = reader:SerializeToString()
		payloadLen = string.len(payloadData)
	end
	if not NetWorkManager.isConnected() then
		-- if msgId >= 2000 and sStatus ~= Network_Status_InGame then
		-- 	NetWorkManager.send_messageId = msgId
		-- 	NetWorkManager.sendReader = reader
		-- end
	else
		if msgId ~= sgp_pb.MSGID_KEEPALIVE then
			-- print("send msgId server:", msgId,socket.gettime())
		end
		local buf = cc.utils.ByteArrayVarint.new(cc.utils.ByteArrayVarint.ENDIAN_BIG)
		-- buf:writeUByte(0xC0)
		
		buf:writeInt(payloadLen)
		buf:writeUShort(msgId)
		buf:writeInt(g_msg_index)
        -- print("payloadLen:",payloadLen)
		if payloadData ~= nil then
			buf:writeBuf(payloadData)
		end
		-- print("send data:", cc.utils.ByteArray.toString(buf:getBytes(), 16))
		-- print("sendMsg-------------",socket.gettime())
		if msgId ~= 1001 then
			-- printLog('Send', msgId, reader)
			print("[SendMsg]:"..msgId, 'time:'..math.floor(socket.gettime()))
		end
		NetWorkManager.socket:send(buf:getBytes())
		g_msg_index = g_msg_index + 1
	end
end

function NetWorkManager.parseMsg(msg)
	if msg.id == sgp_pb.MSGID_KEEPALIVE then
		return msg.id , {returncode = 0}
	end
	if msg.id == sgp_pb.MSGID_CLOSE then
		return msg.id , {returncode = 0}
	end
	if not NetWorkResponse.responseFunc[msg.id] then
		print("----------------回包 msg.id没有---responseFunc---",msg.id)
	end
	-- print('-=-=-=-=-=-=--msg.id, msg.payload-----=-=-=-')
	-- print('msg.id:', msg.id, 'msg.payload:', msg.payload)
	-- print("--------msg.id----",msg.id)
	local reader = NetWorkResponse.responseFunc[msg.id]()
	reader:ParseFromString(msg.payload)
	return msg.id , reader
end

function NetWorkManager._parseMessage(msgId,reader)

	--恢复逻辑独立处理
	-- print("-------恢复逻辑独立处理--------",msgId)
	if msgId == sgp_pb.MSGID_AUTHENTICATE then
		if reader ~= nil and reader.Result == 0 then
			print("验证成功")
			NetWorkManager.startKeepAlive()
			print('g_network_reconnet', g_network_reconnet)
			if g_network_reconnet == true then  --断线重连
				if g_manager:find("UILoginMain") then
					g_closeMoreDlgWithName("UISureAgain",10086)
					if LoginCache.getLastServer() then --掉线重入界面，没SDK登录，这里重新绘制默认服
						g_manager:find("UILoginMain"):updateDraw() 
					else
						g_manager:find("UILoginMain"):sdkUserLogin(tostring(g_sdkUserId),g_sdkTokenId)
					end
				else
					UIMessageList.loginAutoEnter()
				end
			else
				print('g_show_login_UI()')
				g_show_login_UI()
			end
			-- g_enterGameAfterConnect(true)
		end
	end
end


function NetWorkManager.isConnected()
	if NetWorkManager.socket ~= nil and NetWorkManager.socket.isConnected == true then
		return true
	end

	return false
end

function NetWorkManager.connect(ipStr)
	local tabs = {}
	tabs = string.split(ipStr,":")
	local ip = tabs[1]
	local port = tonumber(tabs[2]) or 7000
	if not NetWorkManager.socket then
		-- ip = "192.168.0.104"
		-- NetWorkManager.socket = cc.net.SocketTCP.new("47.92.71.45", 7000, false) -- wai 发布
		print("链接服务器",ip)
		NetWorkManager.socket = cc.net.SocketTCP.new(ip, port, false) -- wai 发布
		NetWorkManager.socket:addEventListener(cc.net.SocketTCP.EVENT_CONNECTED, NetWorkManager.onConnected)
		NetWorkManager.socket:addEventListener(cc.net.SocketTCP.EVENT_CLOSE, NetWorkManager.onClose)
		NetWorkManager.socket:addEventListener(cc.net.SocketTCP.EVENT_CLOSED, NetWorkManager.onClosed)
		NetWorkManager.socket:addEventListener(cc.net.SocketTCP.EVENT_CONNECT_FAILURE, NetWorkManager.onConnectFailed)
		NetWorkManager.socket:addEventListener(cc.net.SocketTCP.EVENT_DATA,  NetWorkManager.onData)
	end
	g_msg_index = 0
	NetWorkManager.socket:connect()
end

function NetWorkManager.startKeepAlive()
	if NetWorkManager._keepAliveHandler == nil then
		NetWorkManager.sendMsg(sgp_pb.MSGID_KEEPALIVE)
		local scheduler = cc.Director:getInstance():getScheduler()
		NetWorkManager._keepAliveHandler = scheduler:scheduleScriptFunc(function()
			NetWorkManager.sendMsg(sgp_pb.MSGID_KEEPALIVE)
			NetWorkManager.lastReceiveTime = NetWorkManager.lastReceiveTime or 0
			if NetWorkManager.lastReceiveTime then
				if g_network_reconnet == true or socket.gettime() > NetWorkManager.lastReceiveTime + 15 then
					print('心跳超时!!!', g_network_reconnet, socket.gettime() , NetWorkManager.lastReceiveTime)
					g_createLoadingImg()
					if g_network_reconnet == true and math.floor(socket.gettime() - NetWorkManager.lastReceiveTime) % 15 == 0 then
						NetWorkManager.reConnect()
					elseif not g_network_reconnet then
						NetWorkManager.reConnect()
					end
				end
			end
		end, 3,false)
	end
end

function NetWorkManager.reConnect(sdkin)
	if NetWorkManager._disconnect then

	elseif sdkin then --切后台
		if g_loadingImg then
			print('SDK重连一下')
			g_network_reconnet = true
			if NetWorkManager.socket then
				NetWorkManager.socket:disconnect()
			end
			-- NetWorkManager.connect(CONNECT_IP_ADDRESS)
		end
	else
		print('断线中，尝试重连！！！-=-=-=-=-==-=断线中，尝试重连！！！-=-=-=-=-=-=-=-断线中，尝试重连！！！')
		if g_manager:find("UILoginMain") then
			--强制重启
			g_network_reconnet = true
		else
			print('重连一下')
			g_network_reconnet = true
			if NetWorkManager.socket then
				NetWorkManager.socket:disconnect()
			end
			-- NetWorkManager.connect(CONNECT_IP_ADDRESS)
		end
	end
end

function NetWorkManager.resetGame()
	NetWorkManager._disconnect = true 
	NetWorkManager.lastReceiveTime = socket.gettime()
	NetWorkManager.socket:disconnect()
	NetWorkManager._sessionKey = nil
	NetWorkManager.setStatus(Network_Status_NoConnect)
	g_manager:sureReset()
end

function NetWorkManager.onMessageCache(msgId,reader)
	if reader.returncode and reader.returncode > 0 then
		g_showError(reader.returncode,reader)
	end
end

return NetWorkManager

