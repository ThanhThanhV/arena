local FriendCache = {}

FriendCache.myFriendData = {}
FriendCache.myFriendFindList = {}
FriendCache.giftFriend = {}
FriendCache.myApplyList = {}
FriendCache.myBlackList = {}
FriendCache.presentnum = 0
FriendCache.getpresentnum = 0
FriendCache.myApplyedList = {}

FriendCache.myFriend = {
    FriendCache.myFriendData,
    FriendCache.giftFriend,
    FriendCache.myApplyList,
    FriendCache.myBlackList
}
function FriendCache.initFriendData(reader)
	FriendCache.myFriendData = {}
	FriendCache.giftFriend = {}
	FriendCache.myApplyList = {}
	FriendCache.myBlackList = {}
	-- printLog(reader)
	FriendCache.presentnum = reader.presentnum
	FriendCache.getpresentnum = reader.getpresentnum
	local friends = reader.player
	for i,v in ipairs(friends) do
		local data = {}
		data.id = v.id
		data.lv = v.lv
		data.name = v.name
	    if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
		    data.name = g_name_decode(v.name)
		end
		data.configid = v.configid
		data.power = v.power
		data.offtime = v.offtime
		data.ftype = v.ftype  
        data.headframe = v.headframe
        data.present = v.present
        data.serverId = v.serverid
        if data.ftype == 0 then
			table.insert(FriendCache.myFriendData,data)
		elseif data.ftype == 1 then
			table.insert(FriendCache.myBlackList,data)
		elseif data.ftype == 3 then
            table.insert(FriendCache.myApplyList,data)
        elseif data.ftype == 2 then
            table.insert(FriendCache.giftFriend,data)
		end
	end
	-- printLog(reader)
end

function FriendCache.updateFindFriend(reader)
	FriendCache.myFriendFindList = {}
	local friends = reader.player
	for i,v in ipairs(friends) do
		local data = {}
		data.id = v.id
		data.lv = v.lv
		data.name = v.name
	    if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
		    data.name = g_name_decode(v.name)
		end
		data.configid = v.configid
		data.power = v.power
		data.offtime = v.offtime
        data.headframe = v.headframe
        data.present = v.present
        data.serverId = v.serverid
		table.insert(FriendCache.myFriendFindList,data)
	end
end

function FriendCache.isFriendList(playerId)
	for i,v in ipairs(FriendCache.myFriendData) do
		if playerId == v.id then
			return true
		end
	end
end

function FriendCache.getFriendName(playerId)
	for i,v in ipairs(FriendCache.myFriendData) do
		if playerId == v.id then
			return v.name
		end
	end
	return ""
end

function FriendCache.isInAppList(playerId)
	for i,v in ipairs(FriendCache.myApplyedList) do
		if playerId == v then
			return true
		end
	end
end

function FriendCache.isInBlackList(playerId)
	for i,v in ipairs(FriendCache.myBlackList) do
		if playerId == v.id then
			return true
		end
	end
end

function FriendCache.updateFriend(reader)
	print('=============================================================FriendCache.updateFriend')
	local friend = reader
	dump(friend)
	if not friend  then
		return 
	end
	local data = {}
	data.id = friend.id
	data.lv = friend.lv
	data.name = friend.name
	data.configid = friend.configid
	data.power = friend.power
	data.offtime = friend.offtime
	data.ftype = friend.ftype  
	data.headframe = friend.headframe
	data.present = friend.present
	data.serverId = friend.serverid

	local isUpdate = false
	if data.id == g_player.id then
		return 
	end
	-- dump(data)
---

---
	
	for i,v in ipairs(FriendCache.myFriendData) do
		if v.id == data.id then
			if friend.ftype == v.ftype then
				v = data
				isUpdate = true
			else
				-- table.remove(FriendCache.myFriendData,i)
			end
		end
	end

	for i,v in ipairs(FriendCache.giftFriend) do
		if v.id == data.id then
			if friend.ftype == v.ftype then
				v = data
				isUpdate = true
			else
				table.remove(FriendCache.giftFriend,i)
			end
		end
	end

	for i,v in ipairs(FriendCache.myBlackList) do
		if v.id == data.id then
			if friend.ftype == v.ftype then
				v = data
				isUpdate = true
			else
				table.remove(FriendCache.myBlackList,i)
			end
		end
	end

	for i,v in ipairs(FriendCache.myApplyList) do
		if v.id == data.id then
			if friend.ftype == v.ftype then
				v = data
				isUpdate = true
			else
				table.remove(FriendCache.myApplyList,i)
			end
		end
	end	

	if friend.ftype == 1 or friend.ftype == 2 then
		local index = 0
		for i,v in ipairs(FriendCache.myApplyedList) do
			if v == data.id then
				index = i
			end
		end	
		table.remove(FriendCache.myApplyedList,index)
	end
	if isUpdate then
		return
	end
	if data.ftype == 0 then --同意好友请求
		-- g_showFloatText(string.format( g_getStrById(889),data.name))
		table.insert(FriendCache.myFriendData,data)
	elseif data.ftype == 1 then --拉黑
		table.insert(FriendCache.myBlackList,data)
	elseif data.ftype == 3 then --好友请求
		table.insert(FriendCache.myApplyList,data)
	elseif data.ftype == 2 then --礼物
		table.insert(FriendCache.giftFriend,data)	
	end
end

-- FriendCache.myFriendData = {}
-- FriendCache.myFriendFindList = {}
-- FriendCache.myApplyList = {}
-- FriendCache.myBlackList = {}

function FriendCache.removeFriend(reader)
	local canremove = false
	if reader.ftype == 0 then
		for i,v in ipairs(FriendCache.myFriendData) do
			if v.id == reader.playerid then
				table.remove(FriendCache.myFriendData,i)
				canremove = true
				break
			end
		end
		for i,v in ipairs(FriendCache.giftFriend) do
			if v.id == reader.playerid then
				-- table.remove(FriendCache.giftFriend,i)
				table.removebyvalue(FriendCache.giftFriend,v)
				canremove = true
				break
			end
		end
	end
	
	if reader.ftype == 3 then
		for i,v in ipairs(FriendCache.myApplyList) do
			if v.id == reader.playerid then
				table.remove(FriendCache.myApplyList,i)
				break
			end
		end
	end
	
	if reader.ftype == 1 then
		for i,v in ipairs(FriendCache.myBlackList) do
			if v.id == reader.playerid then
				table.remove(FriendCache.myBlackList,i)
				canremove = true
				break
			end
		end
	end
	

	if canremove then
		for i,v in ipairs(FriendCache.myApplyedList) do
			if v == reader.playerid then
				table.remove(FriendCache.myApplyedList,i)
				break
			end
		end
	end
end

function FriendCache.checkHaveNotDoneApply()
	return #FriendCache.myApplyList > 0
end

function FriendCache.onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_NFRIEND_LIST_RESP then
		if reader.returncode == 0 then
			FriendCache.initFriendData(reader)
		end
	elseif msgId == msg_pb.MSGID_NFRIEND_RECOMMEND_RESP then --推荐好友
		if reader.returncode == 0 then
			FriendCache.updateFindFriend(reader)
		end
	elseif msgId == msg_pb.MSGID_NFRIEND_UPDATE_RESP then
		if reader.returncode == 0 then
			printLog(reader)
		-- for i,v in ipairs(reader.player) do
			FriendCache.updateFriend(reader.player)
			g_manager:showReddot('')
		-- end
		end
	elseif msgId == msg_pb.MSGID_NFRIEND_DELETE_RESP then
		if reader.returncode == 0 then
			FriendCache.removeFriend(reader)
		end
	elseif msgId == msg_pb.MSGID_NFRIEND_REMOVE_RESP then
		if reader.returncode == 0 then
			FriendCache.removeFriend(reader)
		end
	elseif msgId == msg_pb.MSGID_NFRIEND_PRESENT_RESP then
		if reader.returncode == 0 then
			FriendCache.upDataMyFriend(reader)
			FriendCache.presentnum = reader.presentnum
		end
	elseif msgId == msg_pb.MSGID_NFRIEND_DO_APPLY_RESP then

		if reader.returncode == 0 then
			FriendCache.updateFriend(reader.player)
			g_manager:showReddot('')
		end
	elseif msgId == msg_pb.MSGID_NFRIEND_GETPRESENT_RESP then
		printLog(reader)
		if reader.returncode == 0 then
			for i,v in ipairs(reader.friendid) do
				FriendCache.upDataGiftFriend(v)
			end

			FriendCache.getpresentnum = reader.getpresentnum

		end
	end
end


function FriendCache.upDataMyFriend(reader)
	printLog(reader)
	for i,v in ipairs(FriendCache.myFriendData) do
		for k,p in ipairs(reader.friendid) do
			if v.id == p then
				v.present = 1
			end
		end
	end
end

function FriendCache.upDataGiftFriend(reader)
	for i,v in ipairs(FriendCache.giftFriend) do
		if v.id == reader then
			table.remove( FriendCache.giftFriend, i )
		end
	end
end

--好友红点
function FriendCache.reddotFriendMain()
	local gift, giftnum = FriendCache.reddotGiftNum()
	local apply, applynum = FriendCache.reddotApplyNum()
	if giftnum + applynum > 0 then
		return true, giftnum + applynum
	end
end

--好友礼物数量
function FriendCache.reddotGiftNum()
	-- local presentnum = 0
	-- for i,v in ipairs(FriendCache.giftFriend) do
	-- 	if v.ftype == 2 and v.present == 0 then
	-- 		presentnum = presentnum + 1
	-- 	end
	-- end
	return #FriendCache.giftFriend > 0, #FriendCache.giftFriend
end

--申请数量
function FriendCache.reddotApplyNum()
	return #FriendCache.myApplyList > 0, #FriendCache.myApplyList
end

return FriendCache