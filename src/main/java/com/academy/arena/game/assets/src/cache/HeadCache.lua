--
-- Author: lxx
-- Date: 2019-05-14 16:28:18
-- 头像

local HeadCache = {}

HeadCache.haveHeads = {}   --已有头像
HeadCache.haveheadLines = {}    --已有头像框
HeadCache.havebodys = {}    --已有形象
HeadCache.haveTitle = {}  --已有称号
HeadCache.havepets = {}
HeadCache.newData = {
	-- {appearancetype = 0, configid = 1005},
	-- {appearancetype = 1, configid = 2005},
	-- {appearancetype = 2, configid = 4},
	-- {appearancetype = 3, configid = 11002}
	
}

function HeadCache.findDataAndDel(appearancetype, configid )
	for i,v in ipairs(HeadCache.newData) do
		if v.appearancetype == appearancetype and v.configid == configid then
			table.remove(HeadCache.newData, i)
			-- PushManager.checkPushs()
			return 
		end
	end
end
-- HeadCache.havepets = {}    --已有宠物


--[[
message AppearanceData
{
	optional uint32		appearancetype  = 1;
	optional uint32		configid     	= 2;
	optional uint32		starlevel		= 3;
	optional uint32		gettime         = 4;
	optional uint32		overtime        = 5;
}

HistoryCache.haveHero(item.id)

]]
function HeadCache.initData(_data)
	-- dump(_data)
	for i,v in ipairs(_data) do
		-- printLog(v)
		local data = {}
		data.appearancetype = v.appearancetype
		data.configid = v.configid
		data.starlevel = v.starlevel
		data.gettime = v.gettime
		data.overtime = v.overtime
		if v.appearancetype == 0 then--头像
			table.insert(HeadCache.haveHeads, data)
		elseif v.appearancetype == 1 then--头像框
			table.insert(HeadCache.haveheadLines, data)
		elseif v.appearancetype == 2 then--模型
            table.insert(HeadCache.havebodys, data)
        elseif v.appearancetype == 3 then--称号
			table.insert(HeadCache.haveTitle, data)
		end

	end



end


--头像是否激活
function HeadCache.isHaveHead(headId)
	for i,v in ipairs(HeadCache.haveHeads) do
		if v.configid == headId then
			return true
		end
	end
	return false
end

--头像框是否激活
function HeadCache.isHaveHeadLine(headId)
	if headId == 2001 then
		return true
	end
	for i,v in ipairs(HeadCache.haveheadLines) do
		if v.configid == headId then
			return true
		end
	end
	return false
end

--人物是否激活
function HeadCache.isHaveBody(headId)
	for i,v in ipairs(HeadCache.havebodys) do
		if v.configid == headId then
			return true
		end
	end
	return false
end

--宠物是否激活
function HeadCache.isHavePet(headId)
	return HistoryCache.haveHero(headId)
end

--获取头像使用时间
function HeadCache.getHeadTime(headId)
	for i,v in ipairs(HeadCache.haveHeads) do
		if v.configid == headId then
			return v.overtime
		end
	end

	return -1
end

--获取头像框使用时间
function HeadCache.getHeadLineTime(headId)
	for i,v in ipairs(HeadCache.haveheadLines) do
		if v.configid == headId then
			return v.overtime
		end
	end
	
	return -1
end

--获取头像框使用时间
function HeadCache.getTitleTime(titleId)
	for i,v in ipairs(HeadCache.haveTitle) do
		if v.configid == titleId then
			return v
		end
	end
	
	return -1
end

--获取模型使用时间
function HeadCache.getBodyTime(headId)
	for i,v in ipairs(HeadCache.havebodys) do
		if v.configid == headId then
			return v.overtime
		end
	end
	
	return -1
end


--头像是否使用中
function HeadCache.isUseHead(headId)
	return headId == HeadCache.getCurUseHeadId()
end

--头像框是否使用中
function HeadCache.isUseHeadLine(headId)
	return headId == HeadCache.getCurUseHeadLineId()
end

--人物是否使用中
function HeadCache.isUseBody(headId)
	return headId == HeadCache.getCurUseBodyId()
end

--宠物是否使用中
function HeadCache.isUsePet(headId)
	return headId == HeadCache.getCurUsePetId()
end

--当前使用的头像
function HeadCache.getCurUseHeadId()
	return g_player.configid  --1001
end

--当前使用的头像框
function HeadCache.getCurUseHeadLineId()
	if g_player.head_frame  == 0 then
		g_player.head_frame = 2001
	end
	return g_player.head_frame 
end


function HeadCache.getBodyStarNum( configId )
	for i,v in ipairs(HeadCache.havebodys) do
		if v.configid == configId  then
			return v.starlevel
		end
	end
	
	return g_tab("TAB_CharacterImage", configId, "InitialStar")
end

function HeadCache.getBodyNextStarNum( configId )
	local curStarNum = HeadCache.getBodyStarNum(configId)
	local _data = {}
	for i,v in ipairs(g_tabSrc("TAB_Protagonist")) do
		if v.Num == configId then
			_data[v.Starlevel] = v.Starlevel
		end
	end

	return _data[curStarNum+1] or 999
end

function HeadCache.getAttrs(configId, lv)
	local data = {}
	for i,v in ipairs(g_tabSrc("TAB_Protagonist")) do
		if v.Num == configId and lv >= v.Starlevel then
			for _, _addAttrs in ipairs(v.u_Ability) do
				local _attrType = _addAttrs[1]
				local _attrAddNum = _addAttrs[2]
				data[_attrType] = data[_attrType] or 0
				data[_attrType] = data[_attrType] + _attrAddNum
			end
		end
	end
	return data
end


function HeadCache.getSpecialAttrs(configId, lv)
	local data = {}
	for i,v in ipairs(g_tabSrc("TAB_Protagonist")) do
		if v.Num == configId and lv >= v.Starlevel then
			data.heroType = v.u_AbilityExx[1][1]
			if data.heroType then
				data.attrId = v.u_AbilityExx[2][1]
				data.attrSum = data.attrSum or 0
				data.attrSum = data.attrSum + v.u_AbilityExx[2][2]
			end
		end
	end
	return data
end

function HeadCache:getUpLvTools(configId, curLv)
	for i,v in ipairs(g_tabSrc("TAB_Protagonist")) do
		if v.Num == configId and (curLv+1) == v.Starlevel then
			return v.u_NeedItemNum
		end
	end
end

--当前使用的模型
function HeadCache.getCurUseBodyId()
	return g_player.modelid
end


--当前使用的宠物跟随
function HeadCache.getCurUsePetId()
	if g_player.follow_hero_id and g_player.follow_hero_id>0 then
		return g_player.follow_hero_id
	end

	return 22011
	  --11011--
end



function HeadCache.onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_PLAYER_CHANGE_APPEARANCE_RESP then

	elseif msgid == msg_pb.MSGID_PLAYER_GET_APPEARANCE_RESP then
	
		if reader.returncode == 0 then
			local d = {}

			for i,v in ipairs(reader.data) do
				local data = {}
				data.appearancetype = v.appearancetype
				data.configid = v.configid
				data.starlevel = v.starlevel
				data.gettime = v.gettime
				data.overtime = v.overtime
				table.insert( d, data )

			end
			
			HeadCache.initData(d)

			-- for i,v in ipairs(HeadCache.havebodys) do
			-- 	if v.configid ==data.configid  then
			-- 		HeadCache.havebodys[i] = data
			-- 		return
			-- 	end
			-- end

			-- table.insert(HeadCache.havebodys, data)		
			-- dump(HeadCache.havebodys)
		end
	elseif msgid == msg_pb.MSGID_HERO_FOLLOW_RESP then--宠物跟随变化
		

	elseif msgid == msg_pb.MSGID_PLAYER_UPDATE_APPEARANCE_RESP then
		local data = {}
			data.appearancetype = reader.appearance.appearancetype
			data.configid = reader.appearance.configid
			data.starlevel = reader.appearance.starlevel
			data.gettime = reader.appearance.gettime
			data.overtime = reader.appearance.overtime

			local _list = {}
			if data.appearancetype == 0 then
				_list = HeadCache.haveHeads    --已有头像
			elseif data.appearancetype == 1 then
				_list = HeadCache.haveheadLines    --已有头像框
			elseif data.appearancetype == 2 then
				_list = HeadCache.havebodys    --已有形象
			elseif data.appearancetype == 3 then
				_list = HeadCache.havepets 
			end
			
			for i,v in ipairs(_list) do
				if v.configid ==data.configid  then
					_list[i] = data
					return
				end
			end

			table.insert(_list, data)		
			if data.appearancetype == 3 then
				local isFollow = g_tab("TAB_Hero", data.configid, "Follow")
				if isFollow == 1 then
					table.insert(HeadCache.newData, data)	
				end
			else
				table.insert(HeadCache.newData, data)	
			end
			
	elseif msgid ==  msg_pb.MSGID_PLAYER_APPEARANCE_UPDATE_RESP then
	
		if reader.returncode == 0 then
			
				local data = {}
				data.appearancetype = reader.data.appearancetype
				data.configid = reader.data.configid
				-- data.starlevel = v.starlevel
				data.gettime = reader.data.gettime
				data.overtime = reader.data.overtime
				dump(data)
				if reader.data.appearancetype == 0 then--头像
					table.insert(HeadCache.haveHeads, data)
				elseif reader.data.appearancetype == 1 then--头像框
					table.insert(HeadCache.haveheadLines, data)
				elseif reader.data.appearancetype == 2 then--模型
					table.insert(HeadCache.havebodys, data)
				elseif reader.data.appearancetype == 3 then--称号
					local owned = nil
					for i,v in ipairs(HeadCache.haveTitle) do
						if v.configid == reader.data.configid then
							v.gettime = reader.data.gettime
							v.overtime = reader.data.overtime
							owned = true
						end
					end
					if not owned then
						table.insert(HeadCache.haveTitle, data)
					end
				end
			-- end
			
		end
	elseif msgid ==  msg_pb.MSGID_PLAYER_APPEARANCE_DELETE_RESP then	
		if reader.appearancetype == 0 then--头像
			-- table.insert(HeadCache.haveHeads, data)
			for i,v in ipairs(HeadCache.haveHeads) do
				if v.configid == reader.configid then
					table.remove( HeadCache.haveHeads,i )
				end
			end
		elseif reader.appearancetype == 1 then--头像框
			-- table.insert(HeadCache.haveheadLines, data)
			for i,v in ipairs(HeadCache.haveheadLines) do
				if v.configid == reader.configid then
					table.remove( HeadCache.haveheadLines,i )
				end
			end
		elseif reader.appearancetype == 2 then--模型
			-- table.insert(HeadCache.havebodys, data)
			for i,v in ipairs(HeadCache.havebodys) do
				if v.configid == reader.configid then
					table.remove( HeadCache.havebodys,i )
				end
			end
		elseif reader.appearancetype == 3 then--称号
			-- table.insert(HeadCache.haveTitle, data)
			for i,v in ipairs(HeadCache.haveTitle) do
				if v.configid == reader.configid then
					table.remove( HeadCache.haveTitle,i )
				end
			end
		end
	end

end



return HeadCache