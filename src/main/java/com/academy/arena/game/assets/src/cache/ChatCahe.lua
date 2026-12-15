local ChatCahe = {}

ChatCahe.chatAllInfo = {}
ChatCahe.chatPrivateAllInfo = {}
ChatCahe.chatPrivateSortInfo = {}
ChatCahe.chatUnreadNum = {}

function ChatCahe.checkWorldPush()
	local num = 0
	for i,v in ipairs(ChatCahe.chatAllInfo) do
		if v.channel == 1 then
			if v.isnew then
				num = num + 1
			end
		end
	end
	
	if num > 0 then
		return true,num
	else
		return false,0
	end
end

function ChatCahe.checkCrossPush()
	local num = 0
	for i,v in ipairs(ChatCahe.chatAllInfo) do
		if v.channel == 2 then
			if v.isnew then
				num = num + 1
			end
		end
	end
	
	if num > 0 then
		return true,num
	else
		return false,0
	end
end

function ChatCahe.checkSystemPush()
	local num = 0
	for i,v in ipairs(ChatCahe.chatAllInfo) do
		if v.channel == 4 then
			if v.isnew then
				num = num + 1
			end
		end
	end
	
	if num > 0 then
		return true,num
	else
		return false,0
	end
end

function ChatCahe.checkPrivatePush()
	local num = 0
	for i,v in ipairs(ChatCahe.chatPrivateSortInfo) do
		for k,info in ipairs(v.info) do
			if info.isnew then
				num = num + 1
			end
		end
	end
	
	if num > 0 then
		return true,num
	else
		return false,0
	end
end

function ChatCahe.checkGuildPush()
	local num = 0
	for i,v in ipairs(ChatCahe.chatAllInfo) do
		if v.channel == 3 then
			if v.isnew then
				num = num + 1
			end
		end
	end
	if GuildCache.myGuildData and GuildCache.myGuildData.log and #GuildCache.myGuildData.log > 0 then
		local time = GameUserDefault.getString("chatGuildPushTime"..g_player.id)
		if time == "" then
			time = 0
		end
		time = tonumber(time)
		for i,v in ipairs(GuildCache.myGuildData.log) do
			if v.create_time > time then
				num = num + 1
			end
		end
	end

	if GuildCache.redPackData then
		for i,v in ipairs(GuildCache.redPackData) do
			if v.endTime > g_server_time and not v.isrob and v.maxNum - #v.member > 0  then
				num = num + 1
			end
		end
	end

	if num > 0 then
		return true,num
	else
		return false,0
	end
end

function ChatCahe.checkAllPush()
	local push1 , num1 = ChatCahe.checkPrivatePush() 
	local push2 , num2 = ChatCahe.checkSystemPush() 
	local push3 , num3 = ChatCahe.checkWorldPush() 
	local push4 , num4 = ChatCahe.checkGuildPush() 
	local push5 , num5 = ChatCahe.checkCrossPush() 
	local num = num1 + num2 + num3 + num4 + num5
	if num > 0 then
		return true,num
	else
		return false
	end
end

function ChatCahe.singleFormat(chat, reader)
	chat.playerid		= reader.playerid			
	chat.configid		= reader.configid
	chat.name 			= reader.name
	if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" then
        chat.name = g_name_decode(reader.name)
    end
	chat.lv				= reader.lv		
	chat.factionid		= reader.factionid			
	chat.servername 	= reader.servername 
	chat.serverinstance	= reader.serverinstance	

	chat.channel 		= reader.channel
	chat.context  		= reader.context
	chat.param 			= reader.param
	chat.create_time 	= reader.create_time
	chat.headframe 		= reader.headframe
	chat.viplv 			= reader.viplv

	chat.targerid		= reader.targerid
	chat.targerlv		= reader.targerlv
	chat.targername		= reader.targername
	chat.targerconfigid	= reader.targerconfigid
	chat.targerheadid	= reader.targerheadid
	chat.targerheadframe = reader.targerheadframe
	chat.titleid        = reader.titleid
	chat.headid			= reader.headid
	chat.province       = reader.province
	chat.city       	= reader.city
	chat.gender			= reader.gender
	chat.platform       = reader.platform
	chat.textCOnfigid	= reader.chatconfigid
end

function ChatCahe.initChatinfo(reader)
	ChatCahe.chatAllInfo = ChatCahe.chatAllInfo or {}
	for i,v in ipairs(reader.chat) do
		if v.platform and v.platform ~= 0 then
			local chat = {}
			ChatCahe.singleFormat(chat, v)
			chat.index 			= i
			-- chat.textCOnfigid	= 
			local isInsert = true
			for k,p in ipairs(ChatCahe.chatAllInfo) do
				if p.create_time == v.create_time and p.playerid == v.playerid  then
					isInsert = false
					break
				end
			end
			if isInsert then
				table.insert(ChatCahe.chatAllInfo,chat)
			end
		end
		-- printLog(v)
		-- if #ChatCahe.chatAllInfo > 30 then
		-- 	table.remove(ChatCahe.chatAllInfo,1)
		-- end
	end
	ChatCahe.checkChannelMsgMax()
	
	for i,v in ipairs(reader.chatlist) do
		ChatCahe.chatPrivateAllInfo[v.playerid] = ChatCahe.chatPrivateAllInfo[v.playerid] or {}
		for m,p in ipairs(v.chatlist) do
			local data = {}
			ChatCahe.singleFormat(data, p)
			--p.playerid  发送者id
			if p.playerid ~= g_player.id then
				data.toplayerid = g_player.id
				data.playerid = v.playerid
			else
				data.toplayerid = p.playerid
				data.playerid = g_player.id
			end
			
			ChatCahe.chatPrivateAllInfo[v.playerid].info = ChatCahe.chatPrivateAllInfo[v.playerid].info or {}
			-- dump(ChatCahe.chatPrivateAllInfo[v.playerid].info)
			-- dump(data)
			ChatCahe.chatPrivateAllInfo[v.playerid].chatPlayerId =  v.playerid
			table.insert(ChatCahe.chatPrivateAllInfo[v.playerid].info , data )
			ChatCahe.addUnreadAllNum(data)
			dump(data)
		end
		-- dump(ChatCahe.chatPrivateAllInfo)
	end
end

function ChatCahe.insertChat( id )
	for i,v in pairs(ChatCahe.chatPrivateAllInfo) do
		if i == id then
			return true
		end
	end
end

function ChatCahe.checkTime( id ,time)
	for i,v in pairs(ChatCahe.chatPrivateAllInfo) do
		if i == id and v.create_time == time then
			return true
		end
	end
end

function ChatCahe.addChatInfo(reader)
	local chat = {}
	printLog(reader)
	chat.playerid	= reader.chat.playerid		
	chat.platform = reader.chat.platform	
	ChatCahe.singleFormat(chat, reader.chat)
	
	chat.index = #ChatCahe.chatAllInfo + 1
	chat.toplayerid = reader.playerid
	if chat.playerid == g_player.id then
		chat.isnew = false
	else
		chat.isnew = true
	end
	local isInsert = true
	for k,p in ipairs(ChatCahe.chatAllInfo) do
		if p.create_time == chat.create_time and p.playerid == chat.playerid  then
			isInsert = false
			break
		end
	end
	if isInsert then
		table.insert(ChatCahe.chatAllInfo,chat)
		ChatCahe.addUnreadAllNum(reader)
	end
	-- table.insert(ChatCahe.chatAllInfo,chat)

	ChatCahe.checkChannelMsgMax()
	
end

function ChatCahe.checkChannelMsgMax()
	if #ChatCahe.chatAllInfo > 100 then
		--channelId = {{2}, {1}, {3}, {5}, {4,6},{7}}
		table.sort( ChatCahe.chatAllInfo,function (a,b)
			return a.create_time < b.create_time or a.create_time == b.create_time and a.index < b.index
		end)
		local chats = {{}, {}, {}, {}, {}, {}}
		for i,v in ipairs(ChatCahe.chatAllInfo) do
			if v.channel == 2 then
				table.insert(chats[1], v )
			elseif v.channel == 1 then
				table.insert(chats[2], v )
			elseif v.channel == 3 then
				table.insert(chats[3], v )
			elseif v.channel == 5 then
				table.insert(chats[4], v )
			elseif v.channel == 4 or v.channel == 6 then
				table.insert(chats[5], v )
			elseif v.channel == 7 then
				table.insert(chats[6], v )
			end
		end
		for i,channel in ipairs(chats) do
			while #channel > 100 do
				if ChatCahe.readworldTotal then
					table.removebyvalue(ChatCahe.readworldTotal, channel[1])
				end
				ChatCahe.remUnreadAllNum(channel[1])
				table.removebyvalue(ChatCahe.chatAllInfo, channel[1])
				table.removebyvalue(channel, channel[1])
			end
		end
	end
end


function ChatCahe.getPrivateInfo(playerId)
	for i,v in pairs(ChatCahe.chatPrivateAllInfo) do
		if v.chatPlayerId == playerId then
			return v
		end
	end
end

function ChatCahe.addPrivateChatInfo(reader)
	printLog(reader)
	print("=====================")
	local chat = {}
	chat.playerid	= reader.chat.playerid		
	if FriendCache.isInBlackList(chat.playerid) then
		return
	end	
	ChatCahe.singleFormat(chat, reader.chat)
	
	chat.toplayerid = reader.playerid
	chat.otherPlayName = reader.name
    if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" then
        chat.otherPlayName = g_name_decode(reader.name)
    end
	if chat.playerid == g_player.id then
		chat.isnew 		= false
	else
		chat.isnew 		= true
	end
	local maxNum = g_tab('TAB_GlobleValue', 65, 'Value')
	-- if not reader.chatPlayerId then
	-- 	reader.chatPlayerId = chat.targerid
	-- end
	if chat.toplayerid ~= g_player.id  then
		ChatCahe.chatPrivateAllInfo[chat.targerid] = ChatCahe.chatPrivateAllInfo[chat.targerid] or {}
		ChatCahe.chatPrivateAllInfo[chat.targerid].info = ChatCahe.chatPrivateAllInfo[chat.targerid].info or {}
		ChatCahe.chatPrivateAllInfo[chat.targerid].newTime = 0
		ChatCahe.addUnreadAllNum(reader)
		table.insert(ChatCahe.chatPrivateAllInfo[chat.targerid].info,chat)
		table.sort(ChatCahe.chatPrivateAllInfo[chat.targerid].info, function (a,b)
			return a.create_time < b.create_time
		end )
		if #ChatCahe.chatPrivateAllInfo[chat.targerid].info > maxNum then
			ChatCahe.remUnreadAllNum(ChatCahe.chatPrivateAllInfo[chat.targerid].info[1])
			table.remove(ChatCahe.chatPrivateAllInfo[chat.targerid].info,1)
		end
	else
		ChatCahe.chatPrivateAllInfo[chat.playerid] = ChatCahe.chatPrivateAllInfo[chat.playerid] or {}
		ChatCahe.chatPrivateAllInfo[chat.playerid].info = ChatCahe.chatPrivateAllInfo[chat.playerid].info or {}
		ChatCahe.chatPrivateAllInfo[chat.playerid].newTime = 0
		ChatCahe.addUnreadAllNum(reader)
		table.insert(ChatCahe.chatPrivateAllInfo[chat.playerid].info,chat)
		table.sort(ChatCahe.chatPrivateAllInfo[chat.playerid].info, function (a,b)
			return a.create_time < b.create_time
		end )
		if #ChatCahe.chatPrivateAllInfo[chat.playerid].info > maxNum then
			ChatCahe.remUnreadAllNum(ChatCahe.chatPrivateAllInfo[chat.playerid].info[1])
			table.remove(ChatCahe.chatPrivateAllInfo[chat.playerid].info,1)
		end
	end
	dump(ChatCahe.chatPrivateAllInfo)
	ChatCahe.sortAllPrivate()
end

function ChatCahe.removePrivatePlayerInfo(playerid)
	ChatCahe.chatPrivateAllInfo[playerid] = nil
	-- table.removebyvalue(ChatCahe.chatPrivateAllInfo,ChatCahe.chatPrivateAllInfo[playerid])
	-- local index = 0
	-- for i,v in ipairs(ChatCahe.chatPrivateSortInfo) do
	-- 	if v.chatPlayerId == playerid then
	-- 		index = i
	-- 	end
	-- end

	-- if index > 0 then
	-- 	ChatCahe.chatPrivateSortInfo[index] = nil
	-- end
end

function ChatCahe.setInfoRead(playerid)
	if not ChatCahe.chatPrivateAllInfo[playerid] then
		return
	end
	for i,v in ipairs(ChatCahe.chatPrivateAllInfo[playerid].info) do
	 	v.isnew = false
	end 
	ChatCahe.sortAllPrivate()
end

function ChatCahe.setChatInfoRead(channel)
	for i,v in ipairs(ChatCahe.chatAllInfo) do
		if v.channel == channel then
			v.isnew = false
		end
	end

	for i,v in ipairs(ChatCahe.chatPrivateSortInfo) do
		for k,m in ipairs(v.info) do
			if m.channel == channel then
				m.isnew = false
			end
		end
	end

	if channel == 3 then
		GameUserDefault.setString("chatGuildPushTime"..g_player.id,g_server_time)
	end

	-- PushManager.checkPushs()
end


function ChatCahe.sortAllPrivate()
	ChatCahe.chatPrivateSortInfo = {}
	for i,v in pairs(ChatCahe.chatPrivateAllInfo) do
		local data = v
		data.chatPlayerId = i
		for k,info in ipairs(v.info) do
			if data.newTime == nil then
				data.newTime = 0
			end
			data.newTime = math.max(info.create_time,v.newTime)
		end
		table.insert(ChatCahe.chatPrivateSortInfo,data)
	end
	table.sort( ChatCahe.chatPrivateSortInfo, function (a,b)
		return a.newTime > b.newTime
	end )
end

function ChatCahe.reloadLocalChatInfo()
	if not g_reloadLocal then
		g_reloadLocal = true
		ChatCahe.chatUnreadNum = {}
		ChatCahe.chatPrivateAllInfo = GameUserDefault.getLocalData(g_serverid.."_"..g_player.id.."_".."chat_private_all")
		ChatCahe.chatPrivateSortInfo = GameUserDefault.getLocalData(g_serverid.."_"..g_player.id.."_".."chat_private")

		ChatCahe.chatAllInfo = GameUserDefault.getLocalData(g_serverid.."_"..g_player.id.."_".."chat_all")
		ChatCahe.sortAllPrivate()
		local data =  table.clone(ChatCahe.chatAllInfo)
		ChatCahe.clearNilPlatform(data)
	end
end

function ChatCahe.saveLocalChatInfo()
	GameUserDefault.saveLocalData(g_serverid.."_"..g_player.id.."_".."chat_private",ChatCahe.chatPrivateSortInfo)
	GameUserDefault.saveLocalData(g_serverid.."_"..g_player.id.."_".."chat_private_all",ChatCahe.chatPrivateAllInfo)
	GameUserDefault.saveLocalData(g_serverid.."_"..g_player.id.."_".."chat_all",ChatCahe.chatAllInfo)

end

function ChatCahe.clearNilPlatform(data)
	if not data then
		return
	end
	for i,v in ipairs(data) do
		if v.platform  and v.platform ~= 0 then
		else
			table.remove(ChatCahe.chatAllInfo,i)
		end
	end
end

function ChatCahe.onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_CHAT_INIT_RESP then
		ChatCahe.initChatinfo(reader)
	elseif msgId == msg_pb.MSGID_CHAT_CHANNEL_RESP then
		if reader.returncode ~= 0 then
			return
		end
		local cansave 
		if not g_save_chat_msg or g_save_chat_msg + 10 < g_server_time then
			g_save_chat_msg = g_server_time
			cansave = true
		end
		if reader.chat.channel == 5 then
			ChatCahe.addPrivateChatInfo(reader)
			if cansave then
				GameUserDefault.saveLocalData(g_serverid.."_"..g_player.id.."_".."chat_private",ChatCahe.chatPrivateSortInfo)
				GameUserDefault.saveLocalData(g_serverid.."_"..g_player.id.."_".."chat_private_all",ChatCahe.chatPrivateAllInfo)
			end
			return
		end
		if FriendCache.isInBlackList(reader.chat.playerid) then
			return
		end
		ChatCahe.addChatInfo(reader)
		if cansave then
			GameUserDefault.saveLocalData(g_serverid.."_"..g_player.id.."_".."chat_all",ChatCahe.chatAllInfo)
		end
	end
end

function ChatCahe.addUnreadAllNum(reader)
	if reader.channel == 5 then 
		if g_player.lv >= g_tab("TAB_Chat",reader.channel,"Level") then
			if not ChatCahe.chatUnreadNum[reader.channel] then --聊天未读
				ChatCahe.chatUnreadNum[reader.channel] = {}
				table.insert(ChatCahe.chatUnreadNum[reader.channel], {create_time = reader.create_time, playerid = reader.playerid})
			else
				table.insert(ChatCahe.chatUnreadNum[reader.channel], {create_time = reader.create_time, playerid = reader.playerid})
			end
			if not g_manager:find('UIChat') then
				PushManager.push('')
			else
				local chat = g_manager:find('UIChat')
				if chat and chat.selectPage and chat.getChannelId then
					local channels = chat:getChannelId()[chat.selectPage]
					if table.indexOf(channels, reader.channel) then --处于当前频道不推送
						ChatCahe.chatUnreadNum[reader.channel] = {}
					else
						PushManager.push('')
					end
				end
			end
		end
	end
	if reader.chat then
		-- if reader.chat.channel == 4 and reader.chat.playerid ~= g_player.id or reader.chat.channel ~= 4 then --玩家自身触发的所有系统消息通知(比如抽到高级卡的全服通告,竞技场第一名登录等等),聊天按钮不推送红点
		if reader.chat.channel ~= 4 then --玩家自身触发的所有系统消息通知(比如抽到高级卡的全服通告,竞技场第一名登录等等),聊天按钮不推送红点
			if g_player.lv >= g_tab("TAB_Chat",reader.chat.channel,"Level") then
				if not ChatCahe.chatUnreadNum[reader.chat.channel] then --聊天未读
					ChatCahe.chatUnreadNum[reader.chat.channel] = {}
					table.insert(ChatCahe.chatUnreadNum[reader.chat.channel], {create_time = reader.create_time, playerid = reader.playerid})
				else
					table.insert(ChatCahe.chatUnreadNum[reader.chat.channel], {create_time = reader.create_time, playerid = reader.playerid})
				end
				if not g_manager:find('UIChat') then
					PushManager.push('')
				else
					local chat = g_manager:find('UIChat')
					if chat and chat.selectPage and chat.getChannelId then
						local channels = chat:getChannelId()[chat.selectPage]
						if table.indexOf(channels, reader.chat.channel) then --处于当前频道不推送
							ChatCahe.chatUnreadNum[reader.chat.channel] = {}
						else
							PushManager.push('')
						end
					end
				end
			end
		end
	end
	
end

function ChatCahe.remUnreadAllNum(chat)
	if ChatCahe.chatUnreadNum[chat.channel] then
		for i,v in ipairs(ChatCahe.chatUnreadNum[chat.channel]) do
			if chat.create_time == v.create_time and chat.playerid == v.playerid then
				table.remove(ChatCahe.chatUnreadNum[chat.channel], i)
				break
			end
		end
	end
end

-- 聊天未读红点
function ChatCahe.reddotUnreadAllNum()
	local num = 0
	for k,v in pairs(ChatCahe.chatUnreadNum) do
		if g_tab("TAB_Chat",k,"Level") then
			if g_player.lv >= g_tab("TAB_Chat",k,"Level") then
				if v and #v > 0 then
					num = num + #v
				end
			end
		end
	end
	if num > 0 then
		return true, num
	end
end

function ChatCahe.reddotUnreadChalNum(pushtype, channel)
	local num = 0
	for k,v in pairs(ChatCahe.chatUnreadNum) do
		for i,cha in ipairs(channel) do
			if cha == k then
				if v and #v > 0 then
					num = num + #v
				end
				break
			end
		end
	end
	if num > 0 then
		return true, num
	end
end

return ChatCahe