local InstanceCache = {}

InstanceCache.info = {}
InstanceCache.localData = {}

function InstanceCache.initData(reader)
	InstanceCache.initLocalData()
	InstanceCache.info = {}
	for i,v in ipairs(reader.instancelist) do
		local data = {}
		data.instancetype = v.instancetype
		data.difficulty = v.difficulty
		data.count = v.count
		data.buycount = v.buycount
		table.insert(InstanceCache.info,data)
	end
	--dump(InstanceCache.info)
end

function InstanceCache.getDataByType(_type)
	for i,v in ipairs(InstanceCache.info) do
		if v.instancetype == _type then
			return v
		end
	end
end

function InstanceCache.initLocalData()
	InstanceCache.localData = {}
	-- if FAXINGNAME ~= "yunding" and FAXINGNAME ~= "cxw" and FAXINGNAME ~= "jiuyou" and g_is_ios_check then 
	-- 	return
	-- end
	for i,v in pairs(g_tabSrc("TAB_Instance")) do
		InstanceCache.localData[v.Type] = InstanceCache.localData[v.Type] or {}
		table.insert(InstanceCache.localData[v.Type],v)
	end
end

function InstanceCache.getLocalData(_type,def)
	for i,v in ipairs(InstanceCache.localData[_type]) do
		if v.Difficulty == def then
			return v
		end
	end
end

function InstanceCache.updateInfo(reader)
	local instance = reader.instance
	for i,v in ipairs(InstanceCache.info) do
		if v.instancetype == instance.instancetype then
			v.count = instance.count
			v.difficulty = instance.difficulty 
			v.buycount = instance.buycount
		end
	end
end

function InstanceCache.onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_INSTANCE_CHALLENGE_RESP then
		if reader.returncode == 0 then
			InstanceCache.updateInfo(reader)
		end
	elseif msgId == msg_pb.MSGID_INSTANCE_AUTOCHALLENGE_RESP then
		if reader.returncode == 0 then
			InstanceCache.updateInfo(reader)
		end
	elseif msgId == msg_pb.MSGID_INSTANCE_BUY_CHALLENGE_RESP then
		if reader.returncode == 0 then
			InstanceCache.updateInfo(reader)
		end
	end
end

--日常
function InstanceCache.reddotAdvDaily()
	for i,v in ipairs(InstanceCache.info) do
		if g_player.lv >= g_tab("TAB_Source",45+i,"NeedPlayerLv") then
			if InstanceCache.reddotAdvDailyIns(1, {type = v.instancetype}) then
				return true
			end
		end
	end
end

--日常类型
function InstanceCache.reddotAdvDailyIns(pushtype, args)
	local mathtype
	for i,v in ipairs(g_tabSrc('TAB_Instance')) do
		if mathtype ~= nil and v.Type ~= mathtype then
			return
		end
		if v.Type == args.type then
			mathtype = v.Type 
			if InstanceCache.reddotAdvDailyInsType(pushtype, {diffid = v.id}) then
				return true
			end
		end
	end
end

--日常类型栏目
function InstanceCache.reddotAdvDailyInsType(pushtype, args)
	local tab = g_tab('TAB_Instance', args.diffid)
	if g_player.maxfightpower >= tab.FightValueRecommend then --开启
		local ins = InstanceCache.getDataByType(tab.Type)
		if ins.difficulty == 0 then
			return true
		end
		if ins.difficulty >= tab.Difficulty and ins.count > 0 then
			return true
		end
	end
end

return InstanceCache
