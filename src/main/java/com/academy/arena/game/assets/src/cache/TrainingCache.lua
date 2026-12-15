local TrainingCache = {}

TrainingCache.TrainingCacheData = {}

function TrainingCache.initData(reader)
	TrainingCache.TrainingCacheData.chapterid = reader.chapterid
	TrainingCache.TrainingCacheData.bossindex = reader.bossindex
	TrainingCache.TrainingCacheData.rewardflag = reader.rewardflag
	TrainingCache.TrainingCacheData.chapterlist = {}
	TrainingCache.TrainingCacheData.sinfo = reader.sinfo

	-- print('-=-=-=-=-=TrainingCache.TrainingCacheData.bossindex-=-=-=-=', TrainingCache.TrainingCacheData.bossindex)

	for i,v in ipairs(reader.chapterlist) do
		local data = {}
		data.chapterid = v.chapterid
		data.bossindex = v.bossindex
		data.endimte = v.endimte
		data.logs = {}
		for k,m in ipairs(v.logs) do
			local logData = {}
		    logData.playerid                = m.playerid    
		    logData.name                    = m.name     
		    if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
		        logData.name = g_name_decode(m.name)
		    end	   
		    logData.lv                      = m.lv          
		    logData.headframe               = m.headframe   
		    logData.headid                  = m.headid      
		    logData.modelid                 = m.modelid     
		    logData.fightpower              = m.fightpower  
		    logData.battleid                = m.battleid    
		    logData.create_time             = m.create_time 
		    table.insert(data.logs,logData)
		end
		data.reward = {}
		for k,m in ipairs(v.reward) do
			local tab = {}
			tab.configid = m.configid
			tab.count = m.count
			tab.rewardtype = m.rewardtype
			table.insert(data.reward, m)
		end

		table.insert(TrainingCache.TrainingCacheData.chapterlist,data)
	end
	-- dump(TrainingCache.TrainingCacheData)
end

function TrainingCache.getEndTime()
	if TrainingCache.TrainingCacheData.chapterlist and #TrainingCache.TrainingCacheData.chapterlist > 0 then
		return TrainingCache.TrainingCacheData.chapterlist[#TrainingCache.TrainingCacheData.chapterlist].endimte
	end
	return 0
end

function TrainingCache.getTrainingRed()
	
end

function TrainingCache.getEndTimeByChapterId(id)
	for i,v in ipairs(TrainingCache.TrainingCacheData.chapterlist) do
		if v.chapterid == id then
			return v.endimte
		end
	end
	return 0 
end

function TrainingCache.getReport(index)
	for i,v in ipairs(TrainingCache.TrainingCacheData.chapterlist) do
		if v.chapterid == TrainingCache.TrainingCacheData.chapterid and v.bossindex == index then
			return v.logs
		end
	end
	return {}
end

function TrainingCache.onMessage(msgid,reader)
	if msgid == msg_pb.MSGID_ACTIVITY_EXTREMETRAINING_RESP then
		-- printLog(reader)
		if reader.returncode == 0 then
			TrainingCache.initData(reader)
		else
			g_closeDlgWithName("UITraining")
			TrainingCache.TrainingCacheData.chapterid = nil
		end
	elseif msgid == msg_pb.MSGID_ACTIVITY_EXTREMETRAINING_CHALLENGE_RESP then
		if reader.returncode == 0 then
			TrainingCache.TrainingCacheData.chapterid = reader.chapterid
			TrainingCache.TrainingCacheData.bossindex = reader.bossindex
		end
	elseif msgid == msg_pb.MSGID_ACTIVITY_EXTREMETRAINING_GETREWARD_RESP then
		if reader.returncode == 0 then
			TrainingCache.TrainingCacheData.chapterid = reader.chapterid
			TrainingCache.TrainingCacheData.bossindex = reader.bossindex
			TrainingCache.TrainingCacheData.rewardflag = reader.rewardflag
			if reader.award and #reader.award >0 then
				HistoryCache.checkAward(reader.award)
			end
		end
	end
end

return TrainingCache