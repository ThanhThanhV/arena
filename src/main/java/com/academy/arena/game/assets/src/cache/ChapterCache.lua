local  ChapterCache = {}

ChapterCache.nowChapter = 0
ChapterCache.nowLevel = 0
ChapterCache.lastHookRewardTime = 0
ChapterCache.lastHookSpeRewardTime = 0

ChapterCache.box = {}
ChapterCache.fastReward = {}

function ChapterCache.getLevelState(level)
	if level and ChapterCache.MaxLevel then
		if level <= ChapterCache.MaxLevel then
			return true
		end
	end
	
	return false
	-- assert(false,"关卡数据错误")
end

function ChapterCache.getNowChapter()
	return ChapterCache.nowChapter
end

function ChapterCache.getNowLevel()
	-- print("----------ChapterCache.nowChapter",ChapterCache.nowChapter)
	local levelData = ChapterCache.getLevelDataByChapterId(ChapterCache.nowChapter)
	for k,level in ipairs(levelData) do
		if ChapterCache.getLevelState(level.id) == false then
			return level.id
		end
	end
	return levelData[#levelData].id
end

function ChapterCache.getLevelDataByChapterId(chapterId)
	local datas = {}
	for i,v in ipairs(g_tabSrc("TAB_Level")) do
		if v.ChapterId == chapterId then
			table.insert(datas,v)
		end
	end
	table.sort(datas, function (a,b)
		return a.id < b.id
	end)
	return datas
end

function ChapterCache.getChapterProcess(chapterId)
	local process = 0
	local levelData = ChapterCache.getLevelDataByChapterId(chapterId)

	local total = #levelData
	for i,level in ipairs(levelData) do
		local passed = ChapterCache.getLevelState(level.id)
		if passed then
			process = process + 1
		end
	end
	return process,total
end

function ChapterCache.getChapterStatus(chapterId)
	local chapteraward = ChapterCache.chapteraward or ""
	local strReward = chapteraward .. "2"
	local len = string.utf8len(strReward)
	local strs = {}
	for i=1,len do
		strs[i] = string.sub(strReward,i,i)
	end

	for i,v in ipairs(strs) do
		if i == chapterId then
			if tonumber(v) == 0 then
				return 1
			elseif tonumber(v) == 1 then
				return 2
			elseif tonumber(v) == 2 then
				return 0
			end
		end
	end	
	return -1
end

function ChapterCache.isHaveChapterReward()
	if not ChapterCache.chapteraward then
		return
	end
	for k,v in ipairs(g_tabSrc("TAB_Chapter")) do
		local status = ChapterCache.getChapterStatus(k)
		if status == 1 then
			return true
		end
	end
	return false
end

function ChapterCache.setBox(reader)
	ChapterCache.lastbox = table.clone(ChapterCache.box)
	 
	for i,v in ipairs(reader.box) do
		local boxData = {
			id = v.id,
			itemid = v.itemid,
			itemcount = v.itemcount
		}

		local isAdd = false
		for j,box in ipairs(ChapterCache.box) do
			if v.id == box.id and v.itemid == box.itemid then
				box.itemcount = v.itemcount
				isAdd = true
			end
		end
		if not isAdd then
			table.insert(ChapterCache.box,boxData)
		end
	end
end

function ChapterCache.calChangeBoxData()
	local boxDatas = {}
	for i,new in ipairs(ChapterCache.box) do
		local boxData = {
			id = new.id,
			itemid = new.itemid,
			itemcount = new.itemcount,
			Quality = g_tab("TAB_Item",new.itemid,"Quality"),
			Icon = g_tab("TAB_Item",new.itemid,"Icon"),
			name = g_tab("TAB_Item",new.itemid,"s_Name"),
		}
		
		for j,old in ipairs(ChapterCache.lastbox) do
			if new.id == old.id and new.itemid == old.itemid then
				boxData.itemcount = new.itemcount - old.itemcount
			end
		end

		if boxData.itemcount > 0 then
			table.insert(boxDatas,boxData)
		end
	end
	ChapterCache.newGetHandlerData = boxDatas
	return boxDatas	
end

function ChapterCache.getNowChapterShowMonster()
	return g_tab("TAB_Chapter",ChapterCache.nowChapter,"u_MonsterShow")
end

function ChapterCache.onMessage(msgId,reader)
		-- printLog(reader)
	if msgId == msg_pb.MSGID_PLAYER_ENTER_SECEN_RESP then -- 
		ChapterCache.MaxLevel = reader.player.levelid -- 玩家当前关卡
		ChapterCache.chapteraward	=  reader.player.chapteraward -- 章节奖励领取状态 0000
		ChapterCache.nowChapter = reader.player.hangup_chapter
		ChapterCache.nowLevel = ChapterCache.getNowLevel()
		g_manager:findGuideFunc()
		ChapterCache.lastHookRewardTime = reader.player.hanguprestime -- 上次挂机资源结算时间

		if reader.player.extend and reader.player.extend.box then
			ChapterCache.box = {}
			ChapterCache.setBox(reader.player.extend)
		end
		ChapterCache.boxaward_time = reader.player.boxaward_time
		print("loading uihook....",os.clock())
		-- g_main_home = g_openDlgWithName("MainHome")
		print("loading uihook....end",os.clock())
		
	elseif msgId == msg_pb.MSGID_PLAYER_UPDATE_RESP then 
		ChapterCache.chapteraward	=  reader.player.chapteraward -- 章节奖励领取状态 0000
		ChapterCache.nowChapter = reader.player.hangup_chapter
		ChapterCache.nowLevel = ChapterCache.getNowLevel()
		ChapterCache.MaxLevel = reader.player.levelid -- 玩家当前关卡
		g_manager:findGuideFunc()
		ChapterCache.lastHookRewardTime = reader.player.hanguprestime -- 上次挂机资源结算时间
		ChapterCache.boxaward_time = reader.player.boxaward_time

	elseif msgId == msg_pb.MSGID_CHAPTER_AWARD_RESP then
		HistoryCache.checkAward(reader.award)
	elseif msgId == msg_pb.MSGID_CHAPTER_HANGUP_AWARD_RESP then
		-- printLog(reader)
		ChapterCache.setBox(reader)
		ChapterCache.calChangeBoxData()
	elseif msgId == msg_pb.MSGID_CHAPTER_FAST_RESP then -- 快速战斗返回
		print("快速战斗返回")
		-- printLog(reader)
		if reader.award and #reader.award >0 then
			-- HistoryCache.checkAward(reader.award)
			g_openDlgWithName("UIReward",DlgManager._border,reader.award):setIsHook()
		end
	end
end


return ChapterCache