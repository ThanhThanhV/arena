local ActivityCache 		= {}

--活动
ActivityCache.actlist 					= {}	--活动ID列表，ActivityCache.actIsOnline判断一个活动是否开启唯一依据，datacaches只管数据				
ActivityCache.backendlist 				= {}	--后台活动列表
ActivityCache.openlist 					= {}	--打开活动窗口列表
ActivityCache.datacaches				= {}	--数据缓存，存储所有活动数据
ActivityCache.schedulerAT				= nil
ActivityCache.MsgidFromActid			= {}
ActivityCache.MsgidFromActid[1001] 		= msg_pb.MSGID_ACTIVITY_GETDATA_REQ 					--8天登录
ActivityCache.MsgidFromActid[6001] 		= msg_pb.MSGID_ACTIVITY_EXTREMETRAINING_REQ 			--觉醒试炼
ActivityCache.MsgidFromActid[6002] 		= msg_pb.MSGID_ACTIVITY_MAKEWISH_REQ  					--新年狂欢
ActivityCache.MsgidFromActid[6007] 		= msg_pb.MSGID_ACTIVITY_BARGAINFUND_REQ  				--超值基金
ActivityCache.MsgidFromActid[6008] 		= msg_pb.MSGID_ACTIVITY_THOUSANDAINING_REQ  			--千抽
ActivityCache.MsgidFromActid[6009] 		= msg_pb.MSGID_ACTIVITY_GETNEWAWARED_REQ 				--新服馈赠
ActivityCache.MsgidFromActid[6005] 		= msg_pb.MSGID_ACTIVITY_OPENSUMMON_REQ					--召唤
ActivityCache.MsgidFromActid[6004]		= msg_pb.MSGID_ACTIVITY_TWISTEDEGGINFO_REQ				--扭蛋机
ActivityCache.MsgidFromActid[6003]		= msg_pb.MSGID_ACTIVITY_DIVINATIONINFO_REQ				--占卜
ActivityCache.MsgidFromActid[7001]		= msg_pb.MSGID_ACTIVITY_CROSSLIMITPET_REQ				--跨服抽
ActivityCache.MsgidFromActid[7002]		= msg_pb.MSGID_ACTIVITY_TRIAL_REQ						--跨服试炼 
ActivityCache.MsgidFromActid[7003]		= msg_pb.MSGID_COMPETITION_INFO_REQ						--全民竞技场 
ActivityCache.MsgidFromActid[498]		= msg_pb.MSGID_INVITE_TASK_INFO_REQ						--分享有礼 
--转盘
ActivityCache.luckTurnTable = {}
--点金
ActivityCache.goldDataList = {}
--试炼
ActivityCache.trialData = {}
--扭蛋
ActivityCache.EggData = {}
--1035基金
ActivityCache.PreloadReddotsData = {}

--活动列表
function ActivityCache.initActList(reader)
	-- printLog(reader)
	ActivityCache.actlist 		= {}
	for i,v in ipairs(reader.list) do
		table.insert(ActivityCache.actlist, v)
	end
	ActivityCache.backendlist 	= {}
	for i,v in ipairs(reader.list) do
		table.insert(ActivityCache.backendlist, v)
	end
	ActivityCache.schedulerRefAct()
	ActivityCache.up6000ActidRefresh()
end
function ActivityCache.PreloadReddots()
    --1035基金红点
    for i,v in ipairs(ActivityCache.actlist) do
       if v.activityid == 1035 then
            local reader = activity_pb.MSG_ACTIVITY_REWARD_CONFIG_INFO_REQ()
		    reader.gmid = v.gmid
		    NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_REWARD_CONFIG_INFO_REQ, reader)
       end 
    end
    
end

function ActivityCache.up6000ActidRefresh()
	ActivityCache.PreloadReddots()
	ActivityCache.remByAnyActid(6007)
	NetWorkManager.sendMsg(ActivityCache.MsgidFromActid[6001])
	NetWorkManager.sendMsg(ActivityCache.MsgidFromActid[6002])
	NetWorkManager.sendMsg(ActivityCache.MsgidFromActid[6007])
	NetWorkManager.sendMsg(ActivityCache.MsgidFromActid[6008])
	NetWorkManager.sendMsg(ActivityCache.MsgidFromActid[6009])
	NetWorkManager.sendMsg(ActivityCache.MsgidFromActid[6005])
	NetWorkManager.sendMsg(ActivityCache.MsgidFromActid[6004])
	NetWorkManager.sendMsg(ActivityCache.MsgidFromActid[6003])
	NetWorkManager.sendMsg(ActivityCache.MsgidFromActid[7001])
	NetWorkManager.sendMsg(ActivityCache.MsgidFromActid[7002])
	NetWorkManager.sendMsg(ActivityCache.MsgidFromActid[7003])
	NetWorkManager.sendMsg(ActivityCache.MsgidFromActid[498])
end

--remOradd 0移除 1更新
function ActivityCache.refBackendList(reader, remOradd)
	if remOradd == 1 then
		for i,v in ipairs(reader.changelist) do
			if v.activityid >= 6000 then --id大于6000活动更新
				-- table.insert(ActivityCache.backendlist, v)
				if ActivityCache.MsgidFromActid[v.activityid] then
					NetWorkManager.sendMsg(ActivityCache.MsgidFromActid[v.activityid])
				end
			else
				if ActivityCache.actInBackendlist(v.gmid) == -1 then
					table.insert(ActivityCache.backendlist, v)
				end 
				if ActivityCache.actIsOnline(v.gmid) == -1 then
					table.insert(ActivityCache.actlist, v)
				end
			end
		end
	else
		if reader.gmid > 0 then
			for i,v in ipairs(ActivityCache.openlist) do
				if v.uType == 'AViewBase' then
					v:backendUpdateList()
				elseif v.uType == 'ActBase'  then
					if ActivityCache.actIsOnline(v.gmid) > 0 then
						v:backendUpdate()
					else
						-- g_showTipsById(1097)
					end
				end
			end
			-- ActivityCache.datacaches[reader.gmid] = nil --活动删除再操作，没数据

			local index = -1
			index = ActivityCache.actInBackendlist(reader.gmid)
			if index > 0 then
				table.remove(ActivityCache.backendlist, index)
			end 
			index = ActivityCache.actIsOnline(reader.gmid)
			if index > 0 then
				table.remove(ActivityCache.actlist, index)
			end
			if g_manager:find('UICityActivity') then
				g_manager:find('UICityActivity'):drawEventsAct()
			end
		end
	end
	local cplist = {}
	dump(#ActivityCache.backendlist)
	for i,v in ipairs(ActivityCache.backendlist) do
		if ActivityCache.datacaches[v.gmid] then 
			for m,n in ipairs(g_tabSrc('TAB_ActivityDescribe')) do
				if n.Activityid == v.activityid then
					if n.Refresh == 1 then
						if v.activityid < 5000 then
							local reader = activity_pb.MSG_ACTIVITY_GETDATA_REQ()
							reader.gmid:append(v.gmid)
							NetWorkManager.sendMsg(ActivityCache.MsgidFromActid[1001], reader)
						else
							if ActivityCache.MsgidFromActid[v.activityid] then
								NetWorkManager.sendMsg(ActivityCache.MsgidFromActid[v.activityid])
							end
						end
						table.insert(cplist, i)
					end
					break
				end
			end
		end
	end
	for i,v in ipairs(cplist) do
		table.remove(ActivityCache.backendlist, cplist[#cplist - i + 1])
	end
    dump(#ActivityCache.backendlist)
	for i,v in ipairs(ActivityCache.openlist) do
		if v.uType == 'ActBase' and v.gmid then
			for ii,back in ipairs(ActivityCache.backendlist) do
				if back.gmid == v.gmid then
					if back.activityid < 5000 then
						local reader = activity_pb.MSG_ACTIVITY_GETDATA_REQ()
						reader.gmid:append(back.gmid)
						NetWorkManager.sendMsg(ActivityCache.MsgidFromActid[1001], reader)
					else
						if ActivityCache.MsgidFromActid[back.activityid] then
							NetWorkManager.sendMsg(ActivityCache.MsgidFromActid[back.activityid])
						end
					end
					table.remove(ActivityCache.backendlist, ii)
					break
				end
			end
		end
		if v.__cname == 'UIRechargeTitle' then
			for ii,back in ipairs(ActivityCache.backendlist) do
				if back.activityid == ActBase.ACTID1026 then
					local gmdata = ActivityCache.getGmdataByPicidAndActid(ActBase.ACTID1026, 1)
					if gmdata then
						local reader = activity_pb.MSG_ACTIVITY_GETDATA_REQ()
						reader.gmid:append(gmdata.gmid)
						NetWorkManager.sendMsg(ActivityCache.MsgidFromActid[1001], reader)
						table.remove(ActivityCache.backendlist, ii)
					end
					break
				end
			end
		end
		if v.__cname == 'UIActivityExtraChess' then
			for ii,back in ipairs(ActivityCache.backendlist) do
				if back.activityid == ActBase.ACTID1026 then
					local gmdata = ActivityCache.getGmdataByPicidAndActid(ActBase.ACTID1026, 4)
					if gmdata then
						local reader = activity_pb.MSG_ACTIVITY_GETDATA_REQ()
						reader.gmid:append(gmdata.gmid)
						NetWorkManager.sendMsg(ActivityCache.MsgidFromActid[1001], reader)
						table.remove(ActivityCache.backendlist, ii)
					end
					break
				end
			end
		end
		if v.__cname == 'UIActivityExtraCall' then
			for ii,back in ipairs(ActivityCache.backendlist) do
				if back.activityid == ActBase.ACTID1026 then
					local gmdata = ActivityCache.getGmdataByPicidAndActid(ActBase.ACTID1026, 2)
					if gmdata then
						local reader = activity_pb.MSG_ACTIVITY_GETDATA_REQ()
						reader.gmid:append(gmdata.gmid)
						NetWorkManager.sendMsg(ActivityCache.MsgidFromActid[1001], reader)
						table.remove(ActivityCache.backendlist, ii)
					end
					break
				end
			end
		end
	end
	if not ActivityCache.schedulerAT then
		ActivityCache.schedulerRefAct()
	end
end

--特殊活动移除
function ActivityCache.remSpicialSinfo(sinfo)
	if sinfo.gmid > 0 then
		local index = -1
		index = ActivityCache.actInBackendlist(sinfo.gmid)
		if index > 0 then
			table.remove(ActivityCache.backendlist, index)
		end 
		index = ActivityCache.actIsOnline(sinfo.gmid)
		if index > 0 then
			table.remove(ActivityCache.actlist, index)
		end
		ActivityCache.datacaches[sinfo.gmid] = nil
	end
end

function ActivityCache.onMessage(msgid,reader)
	ActivityCache.eventOnMessage(msgid,reader)
	ActivityCache.turnOnMessage(msgid,reader)
	ActivityCache.goldMessage(msgid,reader)
	
	if msgid == msg_pb.MSGID_ACTIVITY_TWISTEDEGGINFO_RESP then
		ActivityCache.initEggData(reader)
	elseif msgid == msg_pb.MSGID_ACTIVITY_TWISTEDEGGNEXT_RESP then
		ActivityCache.updateEggAward(reader)	
	elseif msgid == msg_pb.MSGID_ACTIVITY_TRIAL_RESP and reader.returncode == 0 then
		ActivityCache.initTrialData(reader)
	elseif msgid == msg_pb.MSGID_ACTIVITY_TRIAL_SAVE_RESP and reader.returncode == 0 then
		ActivityCache.trialData.remaincount = reader.remaincount
	elseif msgid == msg_pb.MSGID_ACTIVITY_TRIALCHALLENGE_RESP and reader.returncode == 0 then
		ActivityCache.trialData.remaincount = reader.remaincount
		ActivityCache.trialData.totalcount = reader.totalcount
	elseif msgid == msg_pb.MSGID_ACTIVITY_TRIAL_BOX_RESP and reader.returncode == 0 then
		ActivityCache.trialData.boxmark = reader.boxmark
	elseif msgid == msg_pb.MSGID_ACTIVITY_MAKEWISH_RESP and reader.returncode == 0 then
		ActivityCache.wishData = reader
	elseif msgid == msg_pb.MSGID_ACTIVITY_LOCKWISH_RESP and reader.returncode == 0 then
		if ActivityCache.wishData then
			ActivityCache.wishData.wishstatus = reader.wishStatus
        end
    elseif msgid == msg_pb.MSGID_INVITE_TASK_INFO_RESP and reader.returncode==0 then
        ActivityCache.taskinfo = reader.info
	elseif msgid == msg_pb.MSGID_ACTIVITY_CROSSLIMITPET_RESP and reader.returncode == 0 then
		-- printLog(reader)
	elseif msgid == msg_pb.MSGID_ACTIVITY_GETNEWAWARED_RESP and reader.returncode == 0 then
	end
end

function ActivityCache.eventOnMessage(msgid,reader)
	if msgid == msg_pb.MSGID_ACTIVITY_LIST_RESP and reader.returncode == 0 then  				--获取活动列表
		print('活动列表')
		for i,v in ipairs(reader.list) do
			print('列表项', i,'v.gmid'..v.gmid, 'v.activityname:'..v.activityname, 'v.outside:'..v.outside, 'v.inside:'..v.inside, 'v.activityid:'..v.activityid)
		end
		if g_manager:find('UILoading') then
			local reders = activity_pb.MSG_ACTIVITY_GETDATA_REQ()
			for i,v in ipairs(reader.list) do
				reders.gmid:append(v.gmid)
			end
			ActivityCache.actlist 		= {}
			for i,v in ipairs(reader.list) do
				table.insert(ActivityCache.actlist, v)
			end

			NetWorkManager.sendMsg(ActivityCache.MsgidFromActid[1001], reders)
			ActivityCache.up6000ActidRefresh()
		else
			ActivityCache.initActList(reader)
		end
	elseif msgid == msg_pb.MSGID_ACTIVITY_REWARD_CONFIG_INFO_RESP and reader.returncode == 0 then 
		    table.insert(ActivityCache.PreloadReddotsData,reader.gmid,reader.is_reward)
	elseif msgid == msg_pb.MSGID_ACTIVITY_NOTICECNANGE_RESP and reader.returncode == 0 then 	--活动改变
		print('活动改变')
		for i,v in ipairs(reader.changelist) do
			print('改变项', i,'v.gmid'..v.gmid, 'v.activityname:'..v.activityname, 'v.outside:'..v.outside, 'v.inside:'..v.inside, 'v.activityid:'..v.activityid)
		end
		if g_manager:find('UILoading') then
		else
			ActivityCache.refBackendList(reader, 1)
		end
	elseif msgid == msg_pb.MSGID_ACTIVITY_DELETE_RESP then 										--删除活动
		print('删除活动')
		print('reader.gmid:', reader.gmid)
		ActivityCache.refBackendList(reader, 0)
	elseif msgid == msg_pb.MSGID_ACTIVITY_ONREWARD_RESP and reader.returncode == 0 then  		--活动领奖
		if ActivityCache.isRechargeActivity(reader) and (FAXINGNAME == "kaibu2" or FAXINGNAME == "kaibu3" or FAXINGNAME == "kaibu4" or FAXINGNAME == "kaibu6") and sdk_Payupdate  then
			if reader.type and reader.type ~= 4 then
		 		sdk_Payupdate(reader)
		 	end
	 	end
		if reader.gmid > 0 then --战令活动同时领取2种奖励，第二次弹出活动界面处理
			if not g_not_show_act_reawrd then
				g_award(reader)
			end
			g_not_show_act_reawrd = nil
			print('活动领奖')
			print('reader.gmid, reader.index, reader.rewardstatus', reader.gmid, reader.index, reader.rewardstatus)
			if ActivityCache.datacaches[reader.gmid] then
				for i,v in ipairs(ActivityCache.datacaches[reader.gmid].rule) do
					if v.index == reader.index then
						v.rewardstatus = reader.rewardstatus
						print('[change v.subid, v.ruletype, v.index, v.rewardstatus]', v.subid, v.ruletype, v.index, v.rewardstatus)
						break
					end
				end
			end
			for i,v in ipairs(ActivityCache.openlist) do
				if v.uType == 'ActBase' and reader.gmid == v.gmid then
					v:updateItem(reader)
				end
			end
			g_manager:showReddot("")
		end
	end
	if ActivityCache.getMsgidByPretable(msgid) then                  --活动详情数据缓存
		if reader.returncode == 0 then
			if g_manager:find('UILoading') then
				if reader.list ~= nil and reader.sinfo == nil then
					for i,v in ipairs(reader.list) do
						ActivityCache.clearoldgm(v)
						ActivityCache.datacaches[v.gmid] = ActivityCache.str_i188n(v)
						print('通用活动数据：', i,'v.gmid'..v.gmid, 'v.activityname:'..v.activityname, 'v.outside:'..v.outside, 'v.inside:'..v.inside, 'v.activityid:'..v.activityid, 'v.picture:'..v.picture)
					end
				end
				if reader.sinfo ~= nil then--防止gmid冲突                   --特殊活动 
					print('特殊活动数据：', 'gmid:', reader.sinfo.gmid, 'actname:', reader.sinfo.activityname, '开启状态status:',reader.sinfo.status, 'outside:'..reader.sinfo.outside, 'inside:'..reader.sinfo.inside, 'activityid:'..reader.sinfo.activityid, 'pictureid:'..reader.sinfo.picture )
					ActivityCache.clearoldgm(reader)
					ActivityCache.datacaches[reader.sinfo.gmid] = ActivityCache.str_i188n(reader)
					if ActivityCache.actIsOnline(reader.sinfo.gmid) == -1 then
						table.insert(ActivityCache.actlist, reader.sinfo)
					end
				end
				ActivityCache.backendlist = {}
				ActivityCache.schedulerAT = nil
			else
				if reader.list ~= nil and reader.sinfo == nil then
					for i,v in ipairs(reader.list) do
						ActivityCache.clearoldgm(v)
						ActivityCache.datacaches[v.gmid] = ActivityCache.str_i188n(v)
						ActivityCache.refBackendCache(v)
						print('通用活动数据：', i,'v.gmid'..v.gmid, 'v.activityname:'..v.activityname, 'v.outside:'..v.outside, 'v.inside:'..v.inside, 'v.activityid:'..v.activityid, 'v.picture:'..v.picture)
					end
				end
				if reader.sinfo ~= nil then--防止gmid冲突                   --特殊活动 
					print('特殊活动数据：', 'gmid:', reader.sinfo.gmid, 'actname:', reader.sinfo.activityname, '开启状态status:',reader.sinfo.status, 'outside:'..reader.sinfo.outside, 'inside:'..reader.sinfo.inside, 'activityid:'..reader.sinfo.activityid, 'pictureid:'..reader.sinfo.picture )
					for i,v in ipairs(ActivityCache.actlist) do
						if v.activityid == reader.sinfo.activityid and v.gmid ~= reader.sinfo.gmid then
							ActivityCache.datacaches[v.gmid] = nil
							table.remove(ActivityCache.actlist, i)
							print('6000+活动重复，移除：', 'actname:', v.activityname, 'activityid:', v.activityid)
							break
						end
					end
					if reader.sinfo.status == 1 then --开启状态
						ActivityCache.clearoldgm(reader)
						ActivityCache.datacaches[reader.sinfo.gmid] = ActivityCache.str_i188n(reader)
						if ActivityCache.actIsOnline(reader.sinfo.gmid) == -1 then
							table.insert(ActivityCache.actlist, reader.sinfo)
						end
					else -- 开了关，改变status
						ActivityCache.clearoldgm(reader)
						ActivityCache.datacaches[reader.sinfo.gmid] = ActivityCache.str_i188n(reader)
					end
					if g_manager:find('UICityActivity') then
						--print('活动缓存刷新完毕 drawEventsAct')
						g_manager:find('UICityActivity'):drawEventsAct()
					end
				end
			end
			if msgid == msg_pb.MSGID_ACTIVITY_GETDATA_RESP and #reader.list > 1 then
				if g_manager:find('UILoading') then
					g_manager:find('UILoading'):dataLoadComplete()
				end
			end
		else 
			-- 6000 + 活动id无效请求直接删除
			local activityid = nil
			for k,v in pairs(ActivityCache.MsgidFromActid) do
				if v + 10000 == msgid then
					activityid = k
					break
				end
			end
			for i,v in ipairs(ActivityCache.actlist) do
				if v.activityid == activityid then
					ActivityCache.refBackendList(v, 0)
					break
				end
			end
			for i,gmdata in pairs(ActivityCache.datacaches) do
				if gmdata and gmdata.sinfo and gmdata.sinfo.activityid == activityid then
					gmdata.sinfo.status = 2
					break
				end
			end
			if g_manager:find('UICityActivity') then
				--print('活动缓存刷新完毕 drawEventsAct')
				g_manager:find('UICityActivity'):drawEventsAct()
			end
		end
	end
end

function ActivityCache.isRechargeActivity(reader)
	if ActivityCache.datacaches[reader.gmid] and reader.gmid > 0 and ActivityCache.datacaches[reader.gmid].rule then
		for i,v in ipairs(ActivityCache.datacaches[reader.gmid].rule) do
			if v.index == reader.index then
				return v.ruletype == 1035 
			end
		end
	end
end

function ActivityCache.clearoldgm(gmdata)
	local activityid
	local pictureid
	if gmdata.sinfo then
		activityid = gmdata.sinfo.activityid
		pictureid = gmdata.sinfo.pictureid
	else
		activityid = gmdata.activityid
		pictureid = gmdata.pictureid
	end
	for k,caches in pairs(ActivityCache.datacaches) do
		if caches.sinfo then
			if caches.sinfo.activityid == activityid and caches.sinfo.picture == pictureid then
				ActivityCache.datacaches[caches.sinfo.gmid] = nil
			end
		else
			if caches.activityid == activityid and caches.picture == pictureid then
				ActivityCache.datacaches[caches.gmid] = nil
			end
		end
	end
end

function ActivityCache.str_i188n(reader)
	if reader.sinfo then
		reader.sinfo.activityname = g_str_i188n(reader.sinfo.activityname)
		reader.sinfo.des = g_str_i188n(reader.sinfo.des)
		if reader.des then
			reader.des = g_str_i188n(reader.des)
		end
	else
		reader.activityname = g_str_i188n(reader.activityname)
		reader.des = g_str_i188n(reader.des)
		for i,v in ipairs(reader.rule) do
			v.describe = g_str_i188n(v.describe)
		end
		for i,v in ipairs(reader.rank) do
			v.describe = g_str_i188n(v.describe)
		end
	end
	return reader
end

--更新缓存数据
function ActivityCache.refBackendCache(reader)
	if ActivityCache.schedulerAT and ActivityCache.schedulerAT.gmid == reader.gmid then
		-- print('回应活动gmid:', reader.gmid)
		ActivityCache.datacaches[reader.gmid] = reader 		--更新活动数据缓存
		if #ActivityCache.backendlist > 0 then
			g_scheduleNodeAction(g_manager, ActivityCache.schedulerRefAct, 1, nil, 9999)  --变动活动更新活动数据
			-- g_city_activity:delayFunc(ActivityCache.schedulerRefAct, 0.01) 						
		else
			--print('活动缓存刷新完毕')
			ActivityCache.schedulerAT = nil
			for i,v in ipairs(ActivityCache.openlist) do
				if v.uType == 'AViewBase' then
					--print('活动缓存刷新完毕 AViewBase')
					v:backendUpdateList()
				elseif v.uType == 'ActBase'  then
					if v.activityid == 6005 then
					elseif ActivityCache.actIsOnline(v.gmid) > 0 then
						--print('活动缓存刷新完毕 backendUpdate')
						-- v:backendUpdate()
					else
						-- g_showTipsById(1097)
					end
				end
			end
			if g_manager:find('UICityActivity') then
				--print('活动缓存刷新完毕 drawEventsAct')
				g_manager:find('UICityActivity'):drawEventsAct()
			end
		end
	end
	for i,v in ipairs(ActivityCache.openlist) do
		if v.uType == 'ActBase' and v.gmid ==  reader.gmid then
			v:backendUpdate()
		end
	end
end

--msgid是否为活动id
function ActivityCache.getMsgidByPretable(msgid)
	for k,v in pairs(ActivityCache.MsgidFromActid) do
		if v + 10000 == msgid then
			return true
		end
	end
	return false
end

-- 试炼活动
function ActivityCache.initTrialData(reader)
	ActivityCache.trialData.remaincount = reader.remaincount
	ActivityCache.trialData.count = reader.count
	ActivityCache.trialData.sinfo = reader.sinfo
	ActivityCache.trialData.myrank = reader.myrank
	ActivityCache.trialData.boxmark = reader.boxmark
	ActivityCache.trialData.rankreward = reader.rankreward
	ActivityCache.trialData.boxlist = reader.boxlist
	ActivityCache.trialData.bosslist = reader.bosslist
	ActivityCache.trialData.previewreward = reader.previewreward
	ActivityCache.trialData.totalcount = reader.totalcount
end

-- 扭蛋数据
function ActivityCache.initEggData(reader)
	ActivityCache.EggData.fightcount = reader.fightcount
	ActivityCache.EggData.starttime = reader.starttime
	ActivityCache.EggData.endtime = reader.endtime
	ActivityCache.EggData.chooseitem = reader.chooseitem
	ActivityCache.EggData.rounds = reader.rounds
	ActivityCache.EggData.bossid = reader.bossid
	ActivityCache.EggData.costitemid = reader.costitemid
	ActivityCache.EggData.costitemnum = reader.costitemnum
	ActivityCache.EggData.costdiamod = reader.costdiamod
	ActivityCache.EggData.gridlist = {}
	ActivityCache.EggData.jackpot = {}
	ActivityCache.EggData.rewardlist = {}
	ActivityCache.EggData.bigreward = {}
	ActivityCache.EggData.getbigrewardid = {}
	ActivityCache.EggData.getbigreward = reader.getbigreward
	ActivityCache.EggData.sinfo = {}
	printLog(reader.sinfo)
	-- for i,v in pairs(reader.sinfo) do
		ActivityCache.EggData.sinfo.gmid             = reader.sinfo.gmid
		ActivityCache.EggData.sinfo.activityid       = reader.sinfo.activityid
		ActivityCache.EggData.sinfo.outside          = reader.sinfo.outside
		ActivityCache.EggData.sinfo.inside           = reader.sinfo.inside
		ActivityCache.EggData.sinfo.activityname     = reader.sinfo.activityname
		ActivityCache.EggData.sinfo.starttime        = reader.sinfo.starttime
		ActivityCache.EggData.sinfo.endimte          = reader.sinfo.endimte
		ActivityCache.EggData.sinfo.status           = reader.sinfo.status
		ActivityCache.EggData.sinfo.picture          = reader.sinfo.picture
		ActivityCache.EggData.sinfo.delayday         = reader.sinfo.delayday
		ActivityCache.EggData.sinfo.des              = reader.sinfo.des
		ActivityCache.EggData.sinfo.effectid         = reader.sinfo.effectid
	-- end
	for i,v in ipairs(reader.gridlist) do
		local data = {}
		data.pos = v.pos
		data.itemid = v.itemid
		data.itemnum = v.itemnum

		table.insert(ActivityCache.EggData.gridlist,data)
	end

	for i,v in ipairs(reader.jackpot) do
		local data = {}
		data.rtype = v.rtype
		data.id = v.id
		data.itemid = v.itemid
		data.itemnum = v.itemnum
		data.rounds = v.rounds

		table.insert(ActivityCache.EggData.jackpot,data)
	end

	for i,v in ipairs(reader.rewardlist) do
		local data = {}
		data.configid = v.configid
		data.count = v.count
		data.rewardtype = v.rewardtype

		table.insert(ActivityCache.EggData.rewardlist,data)
	end

	for i,v in ipairs(reader.bigreward) do
		local data = {}
		data.rtype = v.rtype
		data.id = v.id
		data.itemid = v.itemid
		data.itemnum = v.itemnum
		data.rounds = v.rounds
		-- data.index = v.rounds + i
		table.insert(ActivityCache.EggData.bigreward,data)
	end
	
	for i,v in ipairs(reader.getbigrewardid) do
		table.insert(ActivityCache.EggData.getbigrewardid,v)
	end
end

function ActivityCache.updateEggAward( reader )
	ActivityCache.EggData.chooseitem = reader.chooseitem
	ActivityCache.EggData.rounds = reader.rounds
	ActivityCache.EggData.gridlist = {}
	ActivityCache.EggData.jackpot = {}
	ActivityCache.EggData.chooseitem = 0
	for i,v in ipairs(reader.gridlist) do
		local data = {}
		data.pos = v.pos
		data.itemid = v.itemid
		data.itemnum = v.itemnum

		table.insert(ActivityCache.EggData.gridlist,data)
	end


	for i,v in ipairs(reader.jackpot) do
		local data = {}
		data.rtype = v.rtype
		data.id = v.id
		data.itemid = v.itemid
		data.itemnum = v.itemnum
		data.rounds = v.rounds

		table.insert(ActivityCache.EggData.jackpot,data)
	end
end

--延迟刷新后台发布活动列表
function ActivityCache.schedulerRefAct()
	if #ActivityCache.backendlist > 0 then
		ActivityCache.schedulerAT 				= {}
		ActivityCache.schedulerAT.gmid 			= ActivityCache.backendlist[1].gmid
		ActivityCache.schedulerAT.activityid 	= ActivityCache.backendlist[1].activityid
		ActivityCache.schedulerAT.outside 		= ActivityCache.backendlist[1].outside
		ActivityCache.schedulerAT.inside 		= ActivityCache.backendlist[1].inside
		ActivityCache.schedulerAT.activityname 	= ActivityCache.backendlist[1].activityname
		ActivityCache.requestedBaseAct(ActivityCache.schedulerAT.gmid) 		--更新后台变动id活动
		print('延时刷新 SchedulerAT.activityid = ', ActivityCache.schedulerAT.activityid, 'SchedulerAT.msgid = ', ActivityCache.MsgidFromActid[ActivityCache.schedulerAT.activityid])
		if ActivityCache.schedulerAT.activityid < 5000 then
			ActivityCache.MsgidFromActid[ActivityCache.schedulerAT.activityid] = ActivityCache.MsgidFromActid[1001]
			local reader = activity_pb.MSG_ACTIVITY_GETDATA_REQ()
			reader.gmid:append(ActivityCache.schedulerAT.gmid)
			--print('请求活动gmid:', ActivityCache.schedulerAT.gmid)
			NetWorkManager.sendMsg(ActivityCache.MsgidFromActid[1001], reader)
		else
			if ActivityCache.MsgidFromActid[ActivityCache.schedulerAT.activityid] then
				NetWorkManager.sendMsg(ActivityCache.MsgidFromActid[ActivityCache.schedulerAT.activityid])
			end
		end
		for i,v in pairs(ActivityCache.MsgidFromActid) do
			if ActivityCache.schedulerAT.activityid == i then
				
			end
		end
	end
end

--根据主POS获取所有该位置活动ID列表
function ActivityCache.getPostableBy(outside, nolimit)
	local postable = {}
	for i,v in ipairs(ActivityCache.actlist) do
		local gmdata = ActivityCache.datacaches[v.gmid]
		if gmdata then
			local open          = true
			local activityid 	= gmdata.activityid
			local picture 		= gmdata.picture
			local activityname 	= gmdata.activityname
			if gmdata.sinfo then
				activityid 		= gmdata.sinfo.activityid
				picture 		= gmdata.sinfo.picture
				activityname 	= gmdata.sinfo.activityname
				if gmdata.sinfo.status ~= 1 then
					open 		= false
				end
			end
			--print('activityid,picture,activityname',activityid,picture,activityname)
			if open and ActivityCache.getActivityOpen(activityid, picture) or nolimit and nolimit.activityid == activityid and nolimit.picture == picture then
				if v.outside == outside then
					table.insert(postable, v)
				end
			end
		end
	end
	table.sort(postable, function(a,b)
		return a.inside < b.inside
	end)
	local gmdata = {}
	for i,v in ipairs(postable) do
		table.insert(gmdata, ActivityCache.datacaches[v.gmid])
	end
	return gmdata --活动完整数据列表
end

--请求活动后，剔除变动待刷新活动
function ActivityCache.requestedBaseAct(gmid)
	for i,v in ipairs(ActivityCache.backendlist) do
		if v.gmid == gmid then
			table.remove(ActivityCache.backendlist, i)
			break --大于6000的gmid都是0，不可循环删
		end
	end
end

--活动页面打开或关闭 0关闭 1打开
function ActivityCache.actOpenOrRemove(ui, otype)
	if otype == 0 then
		for i,v in ipairs(ActivityCache.openlist) do
			if v == ui then
				table.remove(ActivityCache.openlist, i)
				break
			end
		end
	elseif otype == 1 then
		table.insert(ActivityCache.openlist, ui)
	end
end

--活动是否还在线上
function ActivityCache.actIsOnline(gmid)
	for k,v in pairs(ActivityCache.actlist) do
		-- print(k, v)
		if v.gmid == gmid then
			return k
		end
	end
	return -1
end

--获取活动基础信息
function ActivityCache.getActbaseIinfo(gmid)
	for k,v in pairs(ActivityCache.actlist) do
		if v.gmid == gmid then
			return v
		end
	end
end

--活动是否在待更新队列
function ActivityCache.actInBackendlist(gmid)
	for k,v in pairs(ActivityCache.backendlist) do
		if v.gmid == gmid then
			return k
		end
	end
	return -1
end

--活动配置信息
function ActivityCache.getActivityDesp(activityid, picture)
	for i,v in ipairs(g_tabSrc('TAB_ActivityDescribe')) do
		if v.Activityid == activityid and v.Photoid == picture then
			return v
		end
	end
end

-- 获取活动数据
function ActivityCache.getGmdataByPicidAndActid(actid, picid)
    for k, gmdata in pairs(ActivityCache.datacaches) do
		if gmdata.sinfo then
			if gmdata.sinfo.activityid == actid and gmdata.sinfo.picture == picid then
				return gmdata
			end
		else
			if gmdata.activityid == actid and gmdata.picture == picid then
				return gmdata
			end
		end
	end
end

function ActivityCache.remByAnyActid(actid)
	for k,gmdata in pairs(ActivityCache.datacaches) do
		if gmdata.sinfo then
			if gmdata.sinfo.activityid == actid then
				ActivityCache.datacaches[gmdata.sinfo.gmid] = nil
			end
		else
			if gmdata.activityid == actid then
				ActivityCache.datacaches[gmdata.gmid] = nil
			end
		end
	end
end

-- 获取任一活动数据
function ActivityCache.getGmdataByAnyActid(actid)
	for k,gmdata in pairs(ActivityCache.datacaches) do
		if gmdata.sinfo then
			if gmdata.sinfo.activityid == actid then
				return gmdata
			end
		else
			if gmdata.activityid == actid then
				return gmdata
			end
		end
	end
end

function ActivityCache.getIsShowThisAct(locadata,actdata)
	local isShow = false
	for i,v in ipairs(g_tabSrc('TAB_ActivityDescribe')) do
		if v.Difference == locadata.Difference and v.Activityid == 1048 then
			local data = ActivityCache.getGmdataByPicidAndActid(v.Activityid, v.Photoid)
			if data then
				for k,m in ipairs(data.rule) do
					if m.rewardstatus < 3 and m.ruletype ~= 1035 and m.ruletype ~= 9020 and m.ruletype ~= 9021 and m.ruletype ~= 9023 then
						isShow = true
					end
				end
			end
		end
	end
	return isShow
end

--活动是否开启
function ActivityCache.getActivityOpen(activityid, picture)
	for i,v in ipairs(g_tabSrc('TAB_ActivityDescribe')) do
		if v.Activityid == activityid and v.Photoid == picture then
			if g_player.lv >= v.LvOpen and g_player.vipLv >= v.VipOpen then
				if v.Activityid == 1017 then
					local now_day = g_FormatUnixTime2Date(os.time())
					local now_week = ActivityCache.getWeek_comm(now_day["year"],now_day["month"],now_day["day"])
					if (now_week == 6 or now_week == 7 or now_week == 1) then
						return true
					end
				elseif v.Activityid == 1012 and picture == 2 then
					local data = ActivityCache.getGmdataByPicidAndActid(1011, 1)
					local isOpen = false
					if data then
						for i,v in ipairs(data.rule) do
							if v.progress >= v.condition[1] or v.rewardstatus ~= 0 then
								isOpen = true
								break
							end
						end
					else
						isOpen = true
					end
					return isOpen
				elseif v.Activityid == 1048 then
					local data = ActivityCache.getGmdataByPicidAndActid(activityid, picture)
					if data then
						local isShow = false
						for k,m in ipairs(data.rule) do
							if m.progress >= m.condition[1] and m.ruletype ~= 1035 and m.ruletype ~= 9020 and m.ruletype ~= 9021 and m.ruletype ~= 9023 then
								if not isShow then
									isShow = true
									break
								end
							end
						end
						if ActivityCache.getIsShowThisAct(v) then
							return isShow
						end
					end
				elseif v.Activityid == 1060 then
					local data = ActivityCache.getGmdataByPicidAndActid(activityid, picture)
					if data then
						for k,m in ipairs(data.rule) do
							if m.progress >= m.condition[1] and m.ruletype ~= 1035 and m.ruletype ~= 9020 and m.ruletype ~= 9021 and m.ruletype ~= 9023 then
								return true
							end
						end
					end
				elseif v.Activityid == 1049 then
					local data = ActivityCache.getGmdataByPicidAndActid(activityid, picture)
					if data then
						for k,m in ipairs(data.rule) do
							if m.progress >= m.condition[1] and m.ruletype ~= 1035 and m.ruletype ~= 9020 and m.ruletype ~= 9021 and m.ruletype ~= 9023 then
								return true
							end
						end
						
					end
				elseif v.Activityid == ActBase.ACTID1025 and picture == 12 then
					local data = ActivityCache.getGmdataByPicidAndActid(activityid, picture)
					if data then
						for k,m in ipairs(data.rule) do
							if m.rewardstatus == 0 then
								return true
							end
						end
					end
				elseif v.Activityid == ActBase.ACTID1025 and picture == 40 then
					local data = ActivityCache.getGmdataByPicidAndActid(activityid, picture)
					if data then
						for k,m in ipairs(data.rule) do
							if m.ruletype == 4012 and g_player.vipLv >= m.condition[1] then
								return true
							end
						end
					end
				elseif v.Activityid == ActBase.ACTID1054 and picture == 1 then
					local data = ActivityCache.getGmdataByPicidAndActid(activityid, picture)
					if data then
						for k,m in ipairs(data.rule) do
							if m.ruletype == 4012 and g_player.vipLv >= m.condition[1] then
								return true
							end
						end
					end
				elseif v.Activityid == ActBase.ACTID1032 and (picture == 2 or picture == 4) then
					if GameUserDefault.getString("svip_notshow_"..g_player.id) ~= 'true' then
						return true
					end
				elseif v.Activityid == ActBase.ACTID1050 and picture == 3 then
					local data = ActivityCache.getGmdataByPicidAndActid(activityid, picture)
					if not data then
						return false
					end
					local isenoug = data.rule[1].progress >= data.rule[1].condition[1]
					-- if (FAXINGNAME == "xmt" or FAXINGNAME == "xmt2" or FAXINGNAME == 'moya' or FAXINGNAME == "xmt3" or FAXINGNAME == "xmt4" or FAXINGNAME == "xmt5") then
						for i,v in ipairs(data.rule) do
							if i >= 2 then
								for _i,_v in ipairs(v.condition) do
									if IOS_CHECK_PACK_VERSION == _v and _v ~= 0 and isenoug then
										return true
									end
								end
							end
						end
					-- else
					-- 	if isenoug then
					-- 		return true
					-- 	end
					-- end
					-- if data and data.rule[1].progress >= data.rule[1].condition[1] then
					-- 	return true
					-- end
				elseif v.Activityid == ActBase.ACTID1050 and picture == 4 then
					local data = ActivityCache.getGmdataByPicidAndActid(activityid,picture)
					if data then
						local isenoug = data.rule[1].progress >= data.rule[1].condition[1]
						-- if (FAXINGNAME == "xmt" or FAXINGNAME == "xmt2" or FAXINGNAME == 'moya' or FAXINGNAME == "xmt3" or FAXINGNAME == "xmt4" or FAXINGNAME == "xmt5") then
							for i,v in ipairs(data.rule) do
								if i >= 2 then
									for _i,_v in ipairs(v.condition) do
										if IOS_CHECK_PACK_VERSION == _v and _v ~= 0 and isenoug then
											return data.rule[1].rewardstatus == 0
										end
									end
								end
							end
						-- else
						-- 	if isenoug then
						-- 		return data.rule[1].rewardstatus == 0
						-- 	end
						-- end
					end
				elseif v.Activityid == ActBase.ACTID1050 and picture == 5 then
					if GameUserDefault.getString('bind_1050_5_'..g_player.id) == 'true' then
					else
						return true
					end
				elseif v.Activityid == ActBase.ACTID1064  and picture == 1 then
					local data = ActivityCache.getGmdataByPicidAndActid(activityid,picture)
					local isopen = false
					for i,v in ipairs(data.rule) do
						if v.rewardstatus == 0 then
							isopen = true
						end
					end
					return isopen
				else
					return true
				end
			else
				if v.Activityid == 1048 and picture == 26  then
					local data = ActivityCache.getGmdataByPicidAndActid(activityid,picture)
					for i,v in ipairs(data.rule) do
						if v.ruletype == 1035 and v.progress ~= 0 then
							return true
						end
					end					
				end
			end

		end
	end
end

--活动开启并且数据可用
function ActivityCache.getActAvailability(actid, picid)
	local gmdata = ActivityCache.getGmdataByPicidAndActid(actid, picid)
	if gmdata and gmdata.sinfo then
		if gmdata.sinfo.status == 1 then
			return true
		end
	end
    if gmdata and ActivityCache.actIsOnline(gmdata.gmid) ~= -1 then
    	return true
    end
end

function ActivityCache.getWeek_comm( y,m,d )
	 if m == 1 or m == 2 then
        m = m + 12
        y = y - 1  
    end
    local m1,_ = math.modf(3 * (m + 1) / 5)
    local m2,_ = math.modf(y / 4)
    local m3,_ = math.modf(y / 100)
    local m4,_ = math.modf(y / 400)
 
    local iWeek = (d + 2 * m + m1 + y + m2 - m3  + m4 ) % 7
    local weekTab = {
        ["0"] = 1,
        ["1"] = 2,
        ["2"] = 3,
        ["3"] = 4,
        ["4"] = 5,
        ["5"] = 6,
        ["6"] = 7,
    }
    return weekTab[tostring(iWeek)] 
end

function ActivityCache.turnOnMessage(msgid,reader)	
	if msgid == msg_pb.MSGID_TURNTABLE_GETINFO_RESP then  --活动转盘请求
		print("活动转盘请求")
		-- printLog(reader)
		if reader.returncode == 0 then
			ActivityCache.initLukyTurnTableList(reader)
		end
	elseif msgid == msg_pb.MSGID_TURNTABLE_RESET_RESP then  --转盘刷新返回
		if reader.returncode == 0 then
			-- printLog(reader)
			-- print("-----------------------------------------------")
			ActivityCache.reLukyTurnTableList(reader)
		end
	elseif msgid == msg_pb.MSGID_TURNTABLE_GETBOXREWARD_RESP then--转盘领取宝箱
		if reader.returncode == 0 then
			print('------------------转盘领取宝箱---------------------', ActivityCache.luckTurnTable.lowboxreward[1].boxmark, ActivityCache.luckTurnTable.higboxreward[1].boxmark, reader.boxmark)
			if reader.ttype == 1 then
				ActivityCache.luckTurnTable.lowboxreward[1].boxmark = reader.boxmark

			elseif reader.ttype == 2 then
				ActivityCache.luckTurnTable.higboxreward[1].boxmark = reader.boxmark
			end
			HistoryCache.checkAward(reader.award)
			print('------------------转盘领取宝箱---------------------', ActivityCache.luckTurnTable.lowboxreward[1].boxmark, ActivityCache.luckTurnTable.higboxreward[1].boxmark, reader.boxmark)
		end
	elseif msgid == msg_pb.MSGID_TURNTABLE_RURN_RESP then--转盘结果
		if reader.returncode == 0 then
			-- ActivityCache.reLukyTurnTableList(reader)
			if reader.ttype == 1 then
				ActivityCache.luckTurnTable.lowboxreward[1].boxscore = reader.table.boxscore
			else
				ActivityCache.luckTurnTable.higboxreward[1].boxscore = reader.table.boxscore	
			end
			-- for i,v in ipairs(reader.table) do
				local data = {}
				-- data.boxmark = v.boxmark
				-- data.boxscore = v.boxscore
				-- data.free = v.free
				-- data.refreshtime = v.refreshtime
				local reward = {}
				for k,m in ipairs(reader.table.rewardlist) do
					local ward ={}
					ward.itemid = m.itemid
					ward.count = m.count
					ward.ttype = m.ttype
					ward.pos = m.pos
					ward.black = m.black
					table.insert(reward,ward)
				end
				local log1 = {}
				for k,m in ipairs(reader.table.loglist) do
					local log ={}
					log.configid = m.configid
					log.num = m.num
					log.name = m.name
					table.insert(log1,log)
				end
				if reader.ttype == 1 then
					ActivityCache.luckTurnTable.lowboxreward[1].boxscore = reader.table.boxscore
					ActivityCache.luckTurnTable.lowboxreward[1].log = log1
					ActivityCache.luckTurnTable.lowboxreward[1].reward = reward
				else
					ActivityCache.luckTurnTable.higboxreward[1].boxscore = reader.table.boxscore
					ActivityCache.luckTurnTable.higboxreward[1].log = log1
					ActivityCache.luckTurnTable.higboxreward[1].reward = reward	
				end
				-- dump(reader.ttype)
				-- if reader.ttype == 1 then
				-- 	ActivityCache.luckTurnTable.lowboxreward = {}
				-- 	table.insert(ActivityCache.luckTurnTable.lowboxreward,data)    
				-- else
				-- 	ActivityCache.luckTurnTable.higboxreward = {}
				-- 	table.insert(ActivityCache.luckTurnTable.higboxreward,data)    
				-- end
			-- end
		end
	end
end

--转盘开始
function ActivityCache.reLukyTurnTableList(reader)
	-- local data = {}
	-- for i,v in ipairs(reader.table) do
	-- 	print(i,v)
	-- end
	-- ActivityCache.luckTurnTable = {}
	-- ActivityCache.luckTurnTable.lowbefree = reader.lowbefree
	-- ActivityCache.luckTurnTable.highbefree = reader.highbefree
	-- ActivityCache.luckTurnTable.lowscore = reader.lowscore
	-- ActivityCache.luckTurnTable.highcore = reader.highcore
	-- ActivityCache.luckTurnTable.lowsbox = reader.lowsbox
	-- ActivityCache.luckTurnTable.highbox = reader.highbox
	-- ActivityCache.luckTurnTable.lowrefresh = reader.lowrefresh
	-- ActivityCache.luckTurnTable.highrefresh = reader.highrefresh
	-- ActivityCache.luckTurnTable.starttime = reader.starttime
	-- ActivityCache.luckTurnTable.endtime   = reader.endtime
	-- ActivityCache.luckTurnTable.lowfreshtime   = reader.lowrefreshtime
	-- ActivityCache.luckTurnTable.highfreshtime   = reader.highrefreshtime
	-- printLog(reader)
	-- ActivityCache.luckTurnTable.rewardlist = {}
	-- for i,v in ipairs(reader.table) do
        local data = {}
        data.boxmark = reader.table.boxmark
        data.boxscore = reader.table.boxscore
        data.free = reader.table.free
		data.refreshtime = reader.table.refreshtime
		data.refreshcost = reader.table.refreshcost
        data.reward = {}
        for k,m in ipairs(reader.table.rewardlist) do
            local ward ={}
            ward.itemid = m.itemid
            ward.count = m.count
            ward.ttype = m.ttype
            ward.pos = m.pos
            ward.black = m.black
            table.insert(data.reward,ward)
		end
		data.log = {}
		for k,m in ipairs(reader.table.loglist) do
            local log ={}
            log.configid = m.configid
            log.num = m.num
            log.name = m.name
            table.insert(data.log,log)
        end
        
		if reader.ttype == 1 then
			ActivityCache.luckTurnTable.lowboxreward = {}
			table.insert(ActivityCache.luckTurnTable.lowboxreward,data)    
		else
			ActivityCache.luckTurnTable.higboxreward = {}
			table.insert(ActivityCache.luckTurnTable.higboxreward,data)    
		end
	-- end
	dump(data)
end

function ActivityCache.getLuckyTurnScore(pos,_type)
	if _type == 1 then
		for i,v in ipairs(ActivityCache.luckTurnTable.lowboxreward) do
			if v.pos == pos then
				return v.score
			end
		end
	elseif _type == 2 then
		for i,v in ipairs(ActivityCache.luckTurnTable.higboxreward) do
			if v.pos == pos then
				return v.score
			end
		end
	end
end

--根据类型获取总分数
function ActivityCache.getLuckyTurnAllScore(_type)
	local score = 0
	if _type == 1 then
		for i,v in ipairs(ActivityCache.luckTurnTable.lowboxreward) do
			score = math.max(v.boxscore,score)
		end
	elseif _type == 2 then
		for i,v in ipairs(ActivityCache.luckTurnTable.higboxreward) do
			score = math.max(v.boxscore,score)
		end
	end
	return score
end
--根据类型位置 获取总分数百分比
function ActivityCache.getLuckyTurnBoxPosPercent(pos,_type)
	local score = 0
	if _type == 1 then
		for i,v in ipairs(ActivityCache.luckTurnTable.lowboxreward) do
			if v.pos == pos then
				score = v.boxscore
			end
		end
	elseif _type == 2 then
		for i,v in ipairs(ActivityCache.luckTurnTable.higboxreward) do
			if v.pos == pos then
				score = score + v.boxscore
			end
		end
	end
	return score*100/ActivityCache.getLuckyTurnAllScore(_type)
end
function ActivityCache.initLukyTurnTableList(reader)
    -- printLog(reader)
	ActivityCache.luckTurnTable = {}
	ActivityCache.luckTurnTable.lowbefree = reader.lowbefree
	ActivityCache.luckTurnTable.highbefree = reader.highbefree
	ActivityCache.luckTurnTable.lowscore = reader.lowscore
	ActivityCache.luckTurnTable.highcore = reader.highcore
	ActivityCache.luckTurnTable.lowsbox = reader.lowsbox
	ActivityCache.luckTurnTable.highbox = reader.highbox
	ActivityCache.luckTurnTable.lowrefresh = reader.lowrefresh
	ActivityCache.luckTurnTable.highrefresh = reader.highrefresh
	ActivityCache.luckTurnTable.starttime = reader.starttime
	ActivityCache.luckTurnTable.endtime   = reader.endtime
	ActivityCache.luckTurnTable.lowfreshtime   = reader.lowrefreshtime
	ActivityCache.luckTurnTable.highfreshtime   = reader.highrefreshtime
	ActivityCache.luckTurnTable.rewardlist = {}
	ActivityCache.luckTurnTable.lowboxreward = {}
	ActivityCache.luckTurnTable.higboxreward = {}
	ActivityCache.luckTurnTable.lowboxlog = {}
	ActivityCache.luckTurnTable.higboxlog = {}
    for i,v in ipairs(reader.tablelist) do
        local data = {}
        data.boxmark = v.boxmark
        data.boxscore = v.boxscore
        data.free = v.free
		data.refreshtime = v.refreshtime
		print(v.ttype,v.refreshtime)
		print("===============================")
		data.refreshcost = v.refreshcost
        data.reward = {}
        for k,m in ipairs(v.rewardlist) do
            local ward ={}
            ward.itemid = m.itemid
            ward.count = m.count
            ward.ttype = m.ttype
            ward.pos = m.pos
            ward.black = m.black
            table.insert(data.reward,ward)
		end
		data.log = {}
		for k,m in ipairs(v.loglist) do
            local log ={}
            log.configid = m.configid
            log.num = m.num
            log.name = m.name
            table.insert(data.log,log)
        end
        if v.ttype == 1 then
            table.insert(ActivityCache.luckTurnTable.lowboxreward,data)
        else
            table.insert(ActivityCache.luckTurnTable.higboxreward,data)    
        end
		
	end


	-- for i,v in ipairs(reader.rewardlist) do
	-- 	local data = {}
	-- 	data.configid = v.configid
	-- 	data.num      = v.num
	-- 	data.index    = v.index
	-- 	table.insert(ActivityCache.luckTurnTable.rewardlist, data)
	-- end

	-- ActivityCache.luckTurnTable.loglist = {}
	-- for i,v in ipairs(reader.loglist) do
	-- 	local data = {}
	-- 	data.name = v.name
	-- 	data.configid      = v.configid
	-- 	data.num    = v.num
	-- 	table.insert(ActivityCache.luckTurnTable.loglist, data)
	-- end

	-- ActivityCache.luckTurnTable.invalidpos = {}
	-- for i,v in ipairs(reader.invalidpos) do
	-- 	ActivityCache.luckTurnTable.invalidpos[v] = true
	-- end
	

end

--幸运转盘(normal)
function ActivityCache.getNormalLuckyGoodsList()
	local goodsList = {}
	for i,v in ipairs(ActivityCache.luckTurnTable.rewardlist) do
		if v.index<=8 then
			goodsList[v.index] = v
		end
	end
	return goodsList
end

--幸运转盘(special)
function ActivityCache.getSpecialLuckyGoodsList()
	local goodsList = {}
	for i,v in ipairs(ActivityCache.luckTurnTable.rewardlist) do
		if v.index>8 then
			goodsList[v.index-8] = v
		end
	end
	return goodsList
end

--点金
function ActivityCache.goldMessage(msgid, reader)
	if msgid == msg_pb.MSGID_ACTIVITY_GOLD_RESP and reader.returncode == 0 then
		ActivityCache.goldDataList = {}
        for i,v in ipairs(reader.list) do
            local data = {}
            data.id = v.id
            data.count = v.count
            data.goldnum = v.goldnum
            table.insert(ActivityCache.goldDataList,data)
        end
    elseif msgid == msg_pb.MSGID_ACTIVITY_GETGOLD_RESP and reader.returncode == 0 then
    	 for i,v in ipairs(ActivityCache.goldDataList) do
            if v.id == reader.id then
                v.count = reader.count
            end
        end
	end
end


--寻宝街红点
function ActivityCache.reddotLuckyStage(pushtype, args)
	if args.luckytype == 1 then
		local tabledata = ActivityCache.luckTurnTable.lowboxreward
		if not tabledata then
			return false
		end
		if #tabledata == 0 or not args.index or not args.score then
			return false
		end
		if not g_isFinishByIndex(tabledata[1].boxmark, args.index) and  tabledata[1].boxscore >= args.score then
			return true
		end
	else
		local tabledata = ActivityCache.luckTurnTable.higboxreward
		if not tabledata then
			return false
		end
		if #tabledata == 0 or not args.index or not args.score then
			return false
		end
		if not g_isFinishByIndex(tabledata[1].boxmark, args.index) and  tabledata[1].boxscore >= args.score then
			return true
		end
	end
end

function ActivityCache.reddotLuckyHome()
	for i=1,2 do
		for j,k in ipairs(g_tab("TAB_Turnbox", i, "u_PointReward")) do
			if ActivityCache.reddotLuckyStage(1, {luckytype = i, index = j, score = k[1]}) then
				return true
			end
		end
	end
	if ActivityCache.reddotLuckyRaffle(nil,1) then
		return true
	end
end

function ActivityCache.reddotLuckyTabs(pushtype, args)
	for j,k in ipairs(g_tab("TAB_Turnbox", args, "u_PointReward")) do
		if ActivityCache.reddotLuckyStage(1, {luckytype = args, index = j, score = k[1]}) then
			return true
		end
	end
end

function ActivityCache.reddotLuckyRaffle(pushtype,args)
	if args ~= 1 or not ActivityCache.luckTurnTable.lowboxreward then
		return
	end
	local goodsId = g_tab("TAB_Turnbox", 1, "u_ItemNum")[1][2]
	local needSum3 = g_tab("TAB_Turnbox", 1, "u_ItemNum")[2]
	local needNum = needSum3[3]
	if ActivityCache.luckTurnTable.lowboxreward[1].refreshtime == 0 and ItemCache.getItemCount(goodsId) >= needNum and g_player.vipLv >= 2 then
		return true
	end
end

--活动入口红点
function ActivityCache.reddotEachActRewards(pushType, args, root, getName, clickarg)
	if args.gmid ~= nil then --独立活动
		local gmdata = ActivityCache.datacaches[args.gmid]
		if not gmdata then
		else
			if gmdata.sinfo ~= nil then --特殊活动
				if ActivityCache.getActivityOpen(gmdata.sinfo.activityid, gmdata.sinfo.picture) then
					if ActivityCache.reddotSgmdata(gmdata) then
						return true
					end
				end
			else
				if ActivityCache.reddotEachGmdata(gmdata,pushType, args, root, getName, clickarg) then
					return true
				end
			end
		end
	elseif args.outside ~= nil then --活动中心
		for i,gmdata in pairs(ActivityCache.datacaches) do
			if not gmdata then
			else
				if gmdata.sinfo ~= nil then --特殊活动
					if gmdata.sinfo.outside == args.outside and ActivityCache.getActivityOpen(gmdata.sinfo.activityid, gmdata.sinfo.picture) then
						if ActivityCache.reddotSgmdata(gmdata) then
							return true
						end
					end
				else
					if gmdata.outside == args.outside then
						if ActivityCache.reddotEachGmdata(gmdata,pushType, args, root, getName, clickarg) then
							-- dump(args.outside)
							return true
						end
					end
				end
			end
		end
	end
end



-- 单个活动红点
function ActivityCache.reddotEachGmdata(gmdata,pushType, args, root, getName, clickarg)
	-- if not gmdata.gmid or gmdata.gmid ~= 17 then
	-- 	return
	-- end
	if ActivityCache.getActivityOpen(gmdata.activityid, gmdata.picture) then
		if gmdata.activityid == ActBase.ACTID1007 then
			if ActivityCache.reddotFaRulegmdata(gmdata, {pushType, args, root, getName, clickarg}) then
				return true
			end
		elseif gmdata.activityid == ActBase.ACTID1029 then		--次元崛起
			if ActivityCache.reddotActivityid1029(gmdata) then
				return true
			end
		elseif gmdata.activityid == ActBase.ACTID6002 then   	--新年狂欢
			if ActivityCache.reddotActivityid6002(gmdata) then
				return true
			end
		elseif gmdata.activityid == ActBase.ACTID1025 and  gmdata.picture ~= 12 then 		-- 每周福利 -- 月度限量 -- 开服特惠
			if ActivityCache.reddotActivityid1025(gmdata) then
				return true
			end
		elseif gmdata.activityid == ActBase.ACTID1011 then 		-- 首充红点
			if ActivityCache.reddotActivityid1011(gmdata) then
				return true
			end
		elseif gmdata.activityid == ActBase.ACTID1030 then 		-- 美人翻牌夏日
			if ActivityCache.reddotActivityid1030(gmdata) then
				return true
            end
		elseif gmdata.activityid == ActBase.ACTID1012 and gmdata.picture == 2 then --每日首充红点规则特殊 	-- 每日首充 --每天登陆一次 --登陆红点
			if ActivityCache.reddotActivityid1012(gmdata) then
				return true
			end
		elseif gmdata.activityid == ActBase.ACTID1025 and gmdata.picture == 12 then --每日首充红点规则特殊 	-- 每日首充 --每天登陆一次 --登陆红点
			if ActivityCache.reddotActivityid1025(gmdata) then
				dump(1025)
				return true
			end	
		elseif gmdata.activityid == ActBase.ACTID1026 and gmdata.picture == 3 then --特惠礼包红点
			if ActivityCache.reddotActivityidExtraCall2(gmdata) then
				return true
			end
		elseif gmdata.activityid == ActBase.ACTID1052 and gmdata.picture == 1 then
			if ActivityCache.liftCard(gmdata) then
				return true
			end
		elseif gmdata.activityid == ActBase.ACTID1055 and gmdata.picture == 1 then
			if ActivityCache.reddotActivityid1055(gmdata) then
				return true
			end
		elseif gmdata.activityid == ActBase.ACTID1058  then
			if ActivityCache.reddotActivityid1058(gmdata) then
				return true
			end
		-- elseif gmdata.activityid == ActBase.ACTID1053 then
		-- 	return false	
		elseif gmdata.activityid == ActBase.ACTID1039 then
			if ActivityCache.reddotActivityidReturnHero(gmdata) then
				return true
			end		
		elseif gmdata.activityid == ActBase.ACTID1009 then
			for j,gmdata in ipairs({ActivityCache.getGmdataByPicidAndActid(ActBase.ACTID1009, 1), ActivityCache.getGmdataByPicidAndActid(ActBase.ACTID1009, 2)}) do
				for i,v in ipairs(gmdata.rule) do
					if v.progress >=v.condition[1] and v.rewardstatus < 1 and  v.ruletype ~= 1033 and v.ruletype ~= 1001 then
						return true
					end
				end
			end
		elseif gmdata.activityid == ActBase.ACTID1051 then
			for i,v in ipairs(gmdata.rule) do
				if v.condition[7] > 0 and v.ruletype == 1002 then
					if v.rewardstatus == 0 then
						return true
					end
				end
			end
			-- local viewlist = {}
			-- for i,v in ipairs(gmdata.rule) do
		 --        if v.condition[7] > 0 then
		 --            for j,ru in ipairs(gmdata.rule) do
		 --                if v.condition[7] == ru.index and ru.progress >= ru.condition[1] then
		 --                    table.insert(viewlist, v)
		 --                end
		 --            end
		 --        end
		 --    end
		 --    local open1051 = GameUserDefault.getString('actopen1051_'..g_player.id)
		 --    if open1051 == '' then
			-- 	GameUserDefault.setString('actopen1051_'..g_player.id, #viewlist)
			-- elseif tonumber(open1051) ~= #viewlist then
			-- 	return true
			-- end
		elseif gmdata.activityid == ActBase.ACTID1054 then
			for i,v in ipairs(gmdata.rule) do
				if v.ruletype ~= 4012 and v.ruletype ~= 9015 and v.condition[1] <= v.progress and v.rewardstatus == 0 then
					return true
				end
			end
		elseif gmdata.activityid == ActBase.ACTID1057 then
			for i,v in ipairs(gmdata.rule) do
				if v.rewardstatus > 0 then
					return true
				end
			end
		elseif gmdata.activityid == ActBase.ACTID1035 and gmdata.picture == 3 then
			local isBuy = false
			for i,v in ipairs(gmdata.rule) do
				if v.ruletype == 1035 and v.progress >= v.condition[1] then
					isBuy = true
				end		
				if v.ruletype == 1002 and v.progress >= v.condition[1] and v.rewardstatus < 1 and isBuy then
					return true
				end	
			end
		else													-- 通用逻辑红点
			for i,v in ipairs(gmdata.rule) do
				if i == 1 and v.ruletype == ActBase.SPOTGOLD_9999  then
					return ActivityCache.reddotRuleHaneler(gmdata, pushType, args, root, getName, clickarg)
				else

					if v and v.condition and #v.condition > 0 then
					else
						return
					end
					if gmdata.activityid == ActBase.ACTID1002 then -- 7日狂欢 天数未达成
						if v and v.subid <= gmdata.openday and v.condition[1] <= v.progress and v.rewardstatus < 1 then  --领奖后rewardstatus可能与condition挂钩，<1未
							return true
						end
						if v and v.subid <= gmdata.openday and v.ruletype == ActBase.SEVENDAY_1034 then  --特殊规则  1原价 2现价 3Vip限制 4已买 5限购数
							if #v.condition > 0 and v.condition[2] == 0 and v.rewardstatus < 1 then
								return true
							end
						end
					elseif 	gmdata.activityid == ActBase.ACTID1010 then 
						if v and v.subid <= gmdata.openday and v.condition[1] <= v.progress and v.rewardstatus < 1 and v.ruletype ~= 1035 then  
							return true
						end
					elseif 	gmdata.activityid == ActBase.ACTID1018 then
						if i >=3 and v and v.subid <= gmdata.openday and v.condition[1] <= v.progress and v.rewardstatus < 1  then
							return true
						end
					elseif 	gmdata.activityid == ActBase.ACTID1004 then
						if v.condition[5] - v.condition[4] > 0 and v.condition[1] <= v.progress and v.rewardstatus < 1  then
							return true
						end
					elseif gmdata.activityid == ActBase.ACTID1020 then
						if v.progress >=v.condition[1] and v.rewardstatus < 1 and  v.ruletype ~= 1041 then
							return true
						end
						if   v.ruletype == 1041 then
							if ItemCache.getItemCount(v.condition[2]) >0 then
								return true
							end
						end

					elseif gmdata.activityid == ActBase.ACTID1026 and gmdata.picture == 1 then	--特权不需要红点
						if RechargeCache.vipRedDot() then
							return true	
						end
						if  v.ruletype == 1002  then
							if v.rewardstatus == 0 then
								return true
							end
						end	
						if ActivityCache.vipDayReddot() then
							return true
						end
						if ActivityCache.reddotDailyRedDot() then
							return true
						end
						if RechargeCache.reddotPrivilegeGift() then
							return 
						end
						return false
					elseif gmdata.activityid == ActBase.ACTID1032 then	
						return false
					elseif gmdata.activityid == ActBase.ACTID1033 then
						if v.ruletype == 1058 and v.progress >= v.condition[1] and v.rewardstatus == 0 then
							return true
						end
						if v.ruletype == 1023 and ItemCache.getItemCount(v.cost[1].configid) >= v.cost[1].count and v.rewardstatus == 0  then
							return true
						end
					elseif gmdata.activityid == ActBase.ACTID1034 then -- 美人爬楼活动不需要红点
						if v.ruletype == 9011 then
							-- if ItemCache.getItemCount(v.condition[2]) >= v.condition[4] and v.condition[5] ~= 0 then
							-- 	return true
							-- end	
							if g_server_time >= gmdata.endtime   then
								if ItemCache.getItemCount(3099) >=1 then
									return true
								end
							else
								if ItemCache.getItemCount(v.condition[2]) >= v.condition[4] and v.condition[5] ~= 0 then
									return true
								end
							end			
							-- if v.condition[1] - v.progress >0 and ItemCache.getItemCount(v.condition[2]) >= v.condition[4] and v.condition[5] == 0 then
							-- 	return true
							-- end
						end
					elseif gmdata.activityid == ActBase.ACTID1037 then 	
						if v.ruletype == 9011 then
							if v.condition[5] == 1 then
								if ItemCache.getItemCount(v.condition[2]) >= v.condition[4]then
									return true
								end
							end
						end
					elseif gmdata.activityid == ActBase.ACTID1038 then 	
						if v.ruletype == 9017 then
							if v.progress >0 then
								return true
							end
						end
					elseif gmdata.activityid == ActBase.ACTID1044 then 		
						if v.ruletype == 1061 and v.condition[1] <= v.progress and v.rewardstatus == 0 then
							return true
						end	
					elseif gmdata.activityid == ActBase.ACTID1043 then 		
						if v.ruletype == 9007 and v.progress == 0 then
							return true
						end
					elseif gmdata.activityid == ActBase.ACTID1040 or gmdata.activityid == ActBase.ACTID1071 then 		
						if v.ruletype == 9020 and ItemCache.getItemCount(v.condition[3]) > 0 then
							return true
						end			
					elseif gmdata.activityid == ActBase.ACTID1046 then 	
					elseif gmdata.activityid == ActBase.ACTID1047 then

						return ActivityCache.redHeroCollet(gmdata.activityid,gmdata.picture)

					elseif gmdata.activityid == ActBase.ACTID1048 then 	
						return ActivityCache.allAcFundPush(gmdata.activityid, gmdata.picture)
					elseif gmdata.activityid == ActBase.ACTID1049 then 	
						return ActivityCache.allAcFundPush(gmdata.activityid, gmdata.picture)
					elseif gmdata.activityid == 1050 then
						return false
					elseif gmdata.activityid == ActBase.ACTID1060 then 	
						return ActivityCache.allAcFundPush(gmdata.activityid, gmdata.picture)
					elseif gmdata.activityid == ActBase.ACTID1062 then
						local count = 0
						for i,v in ipairs(gmdata.rule[1].cost) do
							if v.configid == 0 then
								count = count + 1
							end
						end
						if gmdata.rule[1].condition[3] < count then
							return true
						end
					elseif gmdata.activityid == ActBase.ACTID1064 then
						local drawInfo = {}
						for i,v in ipairs(gmdata.rule) do
							if drawInfo[v.condition[3]] then
								if  drawInfo[v.condition[3]].condition[2] < v.condition[2] and drawInfo[v.condition[3]].rewardstatus ~= 0 and v.rewardstatus == 0 then
									drawInfo[v.condition[3]] = v
								else
									if drawInfo[v.condition[3]].condition[2] > v.condition[2] and v.rewardstatus == 0 then
										drawInfo[v.condition[3]] = v
									end
									if v.rewardstatus ~= 0 and v.condition[2] == 9 then
										drawInfo[v.condition[3]] = v
									end
								end
							else
								drawInfo[v.condition[3]] = v
							end
						end
						for i,v in pairs(drawInfo) do
							if v.progress >= v.condition[1] and v.rewardstatus == 0 then
								return true
							end
						end
					elseif gmdata.activityid == ActBase.ACTID1065 then
						for i,v in ipairs(gmdata.rule) do
							if v.progress >= v.condition[1] and v.rewardstatus == 0  then
								return true
							end

						end
						if gmdata.rule[1].rewardstatus ~= 0 and gmdata.rule[2].rewardstatus ~= 0 and gmdata.rule[3].rewardstatus == 0 then
							return true
						end
					else
						if gmdata.activityid == ActBase.ACTID1035 then
							if gmdata.gmid == 10351951 and v.progress == 0 then
                                --超值基金
                              if ActivityCache.PreloadReddotsData[10351951] == 0 then 
                                 return true                          
                              end
							end
							if gmdata.gmid == 10351961 and v.progress == 0 then 
							  if ActivityCache.PreloadReddotsData[10351961] == 0 then 
                                 return true
                              end
						      --豪华基金
						    end
						end
						if v and v.condition and #v.condition > 0 and v.condition[1] <= v.progress and v.rewardstatus < 1 then  --领奖后rewardstatus可能与condition挂钩，<1未
							return true
						end
						
					end
				end
			end
		end
	end
end
-- 英雄收集
function ActivityCache.redHeroCollet(activityid,picture)
	local data = ActivityCache.getGmdataByPicidAndActid(activityid, picture)
	if not data then
		return
	end
	for i,v in ipairs(data.rule) do
		if v.rewardstatus == 0 and v.progress >= v.condition[1] then
			return true
		end
	end


end

function ActivityCache.liftCard(gmdata)
	local dayData = {}
    local buyData = {}
    local AllItemData = {}
	local vipData = {}
	local lvData = {}
    for i,v in ipairs(gmdata.rule) do
        if v.ruletype == 1002 then
            dayData = v
        elseif v.ruletype == 1035 then
            buyData = v
        elseif v.ruletype == 9008 then  
            AllItemData = v
		elseif	v.ruletype == 4012 then
			vipData = v
		elseif v.ruletype == 4004 then
			lvData = v
        end
    end

	if g_player.vipLv < vipData.condition[1] or g_player.lv <lvData.condition[1]  then
		return false
	else
		if dayData.rewardstatus == 0 then
			if buyData.progress ~= 0 then

            else
			      return true
			end
		end
		if buyData.progress > 0 and AllItemData.progress > 0  then
			return true
		end
	end
	
end

function ActivityCache.allAcFundPush(activityid,picture)
	local data = ActivityCache.getGmdataByPicidAndActid(activityid, picture)

	if not data then
		return
	end
	local datas = {}
	for k,gmdata in pairs(ActivityCache.datacaches) do
		if data.activityname == gmdata.activityname then
			table.insert(datas,gmdata)
		end
	end
	for i,data in ipairs(datas) do
		local listdatas = {}
		local rechargeData = nil
		for i,v in ipairs(data.rule) do
			if v.ruletype ~= 1035 and v.ruletype ~= 9020 and v.ruletype ~= 9021 and v.ruletype ~= 9023 then
				table.insert(listdatas,v)
			elseif v.ruletype == 1035 then
				rechargeData = v
			elseif v.ruletype == 9020 then
			end
		end

		for i,v in ipairs(listdatas) do
			if v.condition[1] <= v.progress and v.rewardstatus == 0 then
				return true
			end

			if v.condition[1] <= v.progress and v.rewardstatus == 1 then
				if rechargeData.progress > 0 then
					return true
				end
			end
		end
	end
end

function ActivityCache.AcFundPush(activityid, picture)
	local data = ActivityCache.getGmdataByPicidAndActid(activityid, picture)
	local listdatas = {}
	local rechargeData = nil
	if not data then
		return
	end
	for i,v in ipairs(data.rule) do
		if v.ruletype ~= 1035 and v.ruletype ~= 9020 and v.ruletype ~= 9021 then
			table.insert(listdatas,v)
		elseif v.ruletype == 1035 then
			rechargeData = v
		elseif v.ruletype == 9020 then
		end
	end

	for i,v in ipairs(listdatas) do
		if v.condition[1] <= v.progress and v.rewardstatus == 0 then
			return true
		end

		if v.condition[1] <= v.progress and v.rewardstatus == 1 then
			if rechargeData.progress > 0 then
				return true
			end
		end
	end
end

function ActivityCache.allHero()
	if CompetitionCache.endimte and g_server_time > CompetitionCache.endimte  then
		return
	end
	if ActivityCache.allHerocount( ) then
		return true
	end
	if ActivityCache.allHeroBox() then
		return true
	end
	if CompetitionCache.changeRed() then
		return true
	end
end
function ActivityCache.allHerocount( )
	if CompetitionCache.endimte and g_server_time > CompetitionCache.endimte  then
		return
	end
	if CompetitionCache.count then
		if CompetitionCache.count >0 then
			return true
		end
	end
end
function ActivityCache.allHeroBox( ... )
	if CompetitionCache.endimte and g_server_time > CompetitionCache.endimte  then
		return
	end
	if CompetitionCache.tasklist then
		for i,v in ipairs(CompetitionCache.tasklist) do
			if v.tasktype == 1 then
				if v.count <= CompetitionCache.fightcount and not g_isFinishByIndex(CompetitionCache.daytaskmark,v.pos) then
					return true
				end
			else
				if v.count <= CompetitionCache.wincount and not g_isFinishByIndex(CompetitionCache.daytaskmark,v.pos) then
					return true
				end
			end		
		end
	end
end
--美人翻牌夏日
function ActivityCache.reddotActivityid1030(gmdata)
	local rules9000 = {}
	for i,v in ipairs(gmdata.rule) do 
		if v.ruletype >= 9000 then
			if not rules9000[v.ruletype] then
				rules9000[v.ruletype] = {}
			end
			table.insert(rules9000[v.ruletype], v)
		end
	end
	if ItemCache.getItemCount(rules9000[9009][1].condition[2]) > 0 then
		return true
	end
	for i,v in ipairs(gmdata.rule) do
		if v.ruletype < 9000 then
			if v.rewardstatus == 0 and v.progress >= v.condition[1] then
				return true
			end
		end
	end
end

--超值基金
function ActivityCache.reddotActivityid6007(gmdata)
	for i,fund in ipairs(gmdata.list) do
		for j,gain in ipairs(fund.reward) do
			if gain.status == 1 or gain.day > fund.day then
			else
				return true
			end
		end
	end
end

--千抽
function ActivityCache.reddotActivityid6008(gmdata)
	for i,v in ipairs(gmdata.indexState) do
		if v == 0 or g_player.lv >= gmdata.lvindex then
			return true
		end
	end
end

--跨服抽卡
function ActivityCache.reddotActivityid7001(gmdata)
	for i,v in ipairs(gmdata.boxreward) do
		if not g_isFinishByIndex(gmdata.boxmark,i) then
			if gmdata.score >= v.score then
				return true
			end
		end
	end

end

function ActivityCache.reddotActivityidReturnHero( gmdata )
		local reddotalive = GameUserDefault.getString('UIWelfareTitle'..'_'..'Button_crossing'..gmdata.activityid..gmdata.picture..'_'..g_player.id)

		local enters = reddotalive == '' or tonumber(string.split(reddotalive, '~')[1]) ~= tonumber(os.date("%j",g_now_time()))
		if enters then
			return true
		end
end

-- 每日首充 --每天登陆一次 --登陆红点
function ActivityCache.reddotActivityid1012(gmdata)
	for i,v in ipairs(gmdata.rule) do
		if v and v.condition and #v.condition > 0 and v.condition[1] <= v.progress and v.rewardstatus < 1 then 
			return true
		end
	end
end

function ActivityCache.reddotActivityidExtra(gmdata)
	local isShow = false
	for i,v in ipairs(gmdata.rule) do
		if v and v.condition and #v.condition > 0 and v.condition[1] > v.progress  then 
			isShow = true
		end
	end
	-- 每天上线红点
	if isShow then
		
		if g_manager:find('UICityActivity') and g_manager:find('UICityActivity'):getButtonByActui('UIActivityExtra') then 
			local clickargs = g_manager:find('UICityActivity'):getButtonByActui('UIActivityExtra').clickargs
			local reddotalive = GameUserDefault.getString('UICityActivity'..'_'..clickargs..''..'_'..g_player.id) --, os.date("%j",g_now_time())..'~'..g_player.entertimes..'~'..math.floor(g_now_time()))
			local enters = reddotalive == '' or tonumber(string.split(reddotalive, '~')[2]) ~= g_player.entertimes
			dump(enters)
			if enters then
				return true
			end
		end
	end
	
end

function ActivityCache.reddotActivityidExtraCall2(gmdata)
	local isShow = false
	-- local gmdata = ActivityCache.getGmdataByPicidAndActid(ActBase.ACTID1026, 2)
	for i,v in ipairs(gmdata.rule) do
		if v and v.condition and #v.condition > 0 and v.condition[1] > v.progress and v.ruletype == 1023  then 
			if ItemCache.getItemCount(v.cost[1].configid) >= v.cost[1].count then
				isShow = true
			end
		end
	end
	-- 每天上线红点
	if isShow then
		if g_manager:find('UICityActivity') and g_manager:find('UICityActivity'):getButtonByActui('UIActivityLimiteSpecial') then 
			local clickargs = g_manager:find('UICityActivity'):getButtonByActui('UIActivityLimiteSpecial').clickargs
			local reddotalive = GameUserDefault.getString('UICityActivity'..'_'..clickargs..''..'_'..g_player.id) --, os.date("%j",g_now_time())..'~'..g_player.entertimes..'~'..math.floor(g_now_time()))
			local enters = reddotalive == '' or tonumber(string.split(reddotalive, '~')[2]) ~= g_player.entertimes
			if enters then
				return true
			end
		end
	end
end

function ActivityCache.reddotActivityidExtraCall()
	if ActivityCache.getActivityDesp(ActBase.ACTID1026, 2).LvOpen > g_player.lv then
        return false
    end
	local isShow = false
	local gmdata = ActivityCache.getGmdataByPicidAndActid(ActBase.ACTID1026, 2)
	if gmdata then
		for i,v in ipairs(gmdata.rule) do
			if v and v.condition and #v.condition > 0 and v.condition[1] > v.progress and v.ruletype == 1023  then 
				if ItemCache.getItemCount(v.cost[1].configid) >= v.cost[1].count then
					isShow = true
				end
			end
		end
		-- 每天上线红点
		local reddotalive = GameUserDefault.getString('UICall'..'_'..'Button_gift'..''..'_'..g_player.id)  -- 每次上线，点进界面一次后消失
		local enters = reddotalive == '' or tonumber(string.split(reddotalive, '~')[2]) ~= g_player.entertimes
		if not enters then
			isShow = false
		end
		return isShow
	end
	
	
end

-- 首充红点
function ActivityCache.reddotActivityid1011(gmdata)
	for i,v in ipairs(gmdata.rule) do
		if v and v.subid <= gmdata.openday and v.condition[1] <= v.progress and v.rewardstatus < 1 and v.ruletype ~= 1033 then  
			return true
		end	
	end
end

-- 每周福利 -- 月度限量 -- 开服特惠
function ActivityCache.reddotActivityid1025(gmdata)
	for i,v in ipairs(gmdata.rule) do
		if v.ruletype == 1002 then
			if v.rewardstatus == 0 then
				return true
			end
		end
	end
end

--次元崛起
function ActivityCache.reddotActivityid1029(gmdata)
	local missionDatas = {{}, {}, {}}
	for i,v in ipairs(gmdata.rule) do
		if v.condition[3] == 1 then
			table.insert(missionDatas[1], v)
		elseif v.condition[3] == 2 then
			table.insert(missionDatas[2], v)
		elseif v.condition[3] == 0 then
			if v.ruletype == ActBase.RULE_1040 then
				-- table.insert(self.rewardDatas, v) 
			elseif v.ruletype == ActBase.RULE_1035 then
				-- self.rule1035 = v
			else
				table.insert(missionDatas[3], v)
			end
		end
	end
	for i,mission in ipairs(missionDatas) do
		for j,rule in ipairs(mission) do
			if rule.rewardstatus == 0 and rule.progress >= rule.condition[1] then
				return true
			end
		end
	end
end

--新年狂欢
function ActivityCache.reddotActivityid6002(gmdata)
	if ActivityCache.wishData then
		if ActivityCache.wishData.wishstatus == 1 then
			for i,v in ipairs(ActivityCache.wishData.list) do
				if v.status == 0 and ItemCache.getItemCount(ActivityCache.wishData.itemid) >= v.needcount then
					return true
				end
			end
		end
	end
end

function ActivityCache.vipDayReddot(  )
	if not vipCache or not vipCache.info or not vipCache.info.vipgiftlist then
		return
	end
	for i,v in ipairs(vipCache.info.vipgiftlist) do
		if v.vipid <= g_player.vipLv then
			if g_player.vipcardlow ~= 0 and g_server_time <= g_player.vipcardlow then
				if v.status == 0 then
					return true
				end
			end  
		end
	end
	  
	local reddotalive = GameUserDefault.getString('UIRechargeTitle'..'_'..'Button_vip'..''..'_'..g_player.id)  -- 每次上线，点进界面一次后消失
	local enters = reddotalive == '' or tonumber(string.split(reddotalive, '~')[2]) ~= g_player.entertimes
	if not enters then
		return false
	end

	for i,v in ipairs(g_tabSrc("TAB_VipPrivilege")) do
		if g_getPlayerVipLevel() >= v.Vip and ActivityCache.getWeekgiftlist(v.Vip) and next(ActivityCache.getWeekgiftlist(v.Vip)) and ActivityCache.getWeekgiftlist(v.Vip).status == 0 then
			return true
		end
	end

	-- for i,v in ipairs(RechargeCache.giftlist) do
    --     if v.rechargetype == 4 and v.costtype == 2 then
    --         if g_player.vipLv >= v.viplv and v.buycount == 0 and ItemCache.getItemCount(8002) >= v.costnum then
    --             return true
    --         end
    --     end
    -- end
	return false
end

function ActivityCache.getWeekgiftlist(vip)
    for i,v in ipairs(vipCache.info.weekgiftlist) do
		if v.vipid == vip then
			return v
		end
	end
end
-- 特殊规则红点
function ActivityCache.reddotRuleHaneler(gmdata, pushType, args, root, getName, clickarg)
	if gmdata.sinfo ~= nil then
	else
		if gmdata.rule and #gmdata.rule > 0 then
			local ruletype = gmdata.rule[1].ruletype
			if ruletype == ActBase.SPOTGOLD_9999 then
				if g_now_time() >= gmdata.endtime then --活动时间结束，进入预览时间
					local clickTimes = GameUserDefault.getString(root..'_'..getName..clickarg..'_'..g_player.id)
					if clickTimes == '' then
						return true
					end
					local clickArgs = string.split(clickTimes, '~')
					if tonumber(os.date("%j",g_now_time())) > tonumber(clickArgs[1]) or (tonumber(os.date("%j",g_now_time())) == tonumber(clickArgs[1]) and g_player.entertimes > tonumber(clickArgs[2])) then --每次登陆
						return true
					end
				end
			end
		end
	end
end

--7天登陆二级
function ActivityCache.reddotClassify(pushType, args, root, getName, clickarg)
	for i,v in pairs(ActivityCache.datacaches) do
		-- print('[-=i == args.gmid-=]', i , args.gmid, i == args.gmid)
		if i == args.gmid then
			-- print('v.sinfo', v.sinfo)
			if v.sinfo ~= nil then --特殊活动
			else
				-- print('[act open] v.activityid, v.picture', v.activityid, v.picture)
				if ActivityCache.getActivityOpen(v.activityid, v.picture) then
					-- print('v.outside == args.outside', v.outside == args.outside, v.outside , args.outside, v.inside)
					for m,n in ipairs(v.rule) do
						-- print('[ipairs rule] i, n.subid, args.subid, args.classify, n.ruletype, n.index, n.rewardstatus, args.gmid', m, n.subid, args.subid, args.classify, n.ruletype, n.index, n.rewardstatus, args.gmid)
						-- print(n.subid == args.subid, table.indexOf(g_tab('TAB_ActivityClassify', args.classify, 'u_Type'), n.ruletype))
						if n.subid == args.subid and table.indexOf(g_tab('TAB_ActivityClassify', args.classify, 'u_Type'), n.ruletype) ~= nil then
							if m == 1 and n and n.ruletype == ActBase.SPOTGOLD_9999 then
								return ActivityCache.reddotRuleHaneler(v, pushType, args, root, getName, clickarg)
							elseif n and n.ruletype == ActBase.SEVENDAY_1034 then  --特殊规则  1原价 2现价 3Vip限制 4已买 5限购数
								if n.condition[2] == 0 and n.rewardstatus < 1 then
									return true
								end
							else
								if n and n.condition and #n.condition > 0 and n.condition[1] <= n.progress and n.rewardstatus < 1 then
									-- print('[return ture] n.subid, n.ruletype, n.index, n.rewardstatus, args.gmid', n.subid, n.ruletype, n.index, n.rewardstatus, args.gmid)
									return true
								end
							end
						else
							-- break
						end
					end
				end
			end
			break
		end
	end
end

function ActivityCache.reddotSubidParty(pushType, args)
	for i,v in pairs(ActivityCache.datacaches) do
		-- print('[-=i == args.gmid-=]', i , args.gmid, i == args.gmid)
		if i == args.gmid then
			-- print('v.sinfo', v.sinfo)
			if v.sinfo ~= nil then --特殊活动
			else
				-- print('[act open] v.activityid, v.picture', v.activityid, v.picture)
				if ActivityCache.getActivityOpen(v.activityid, v.picture) then
					-- print('v.outside == args.outside', v.outside == args.outside, v.outside , args.outside, v.inside)
					for m,n in ipairs(v.rule) do
						-- print('[ipairs rule] i, n.subid, args.subid, args.classify, n.ruletype, n.index, n.rewardstatus, args.gmid', m, n.subid, args.subid, args.classify, n.ruletype, n.index, n.rewardstatus, args.gmid)
						-- print(n.subid == args.subid, table.indexOf(g_tab('TAB_ActivityClassify', args.classify, 'u_Type'), n.ruletype))
						if n.subid == args.subid and n.ruletype ~= ActBase.RULE_1024 then --1024宝箱积分
							if m == 1 and n and n.ruletype == ActBase.SPOTGOLD_9999 then
								return ActivityCache.reddotRuleHaneler(v, pushType, args, root, getName, clickarg)
							elseif n and n.ruletype == ActBase.SEVENDAY_1034 then  --特殊规则  1原价 2现价 3Vip限制 4已买 5限购数
								if n.condition[2] == 0 and n.rewardstatus < 1 then
									return true
								end
							else
								if n and n.condition and #n.condition > 0 and n.condition[1] <= n.progress and n.rewardstatus < 1 then
									-- print('[return ture] n.subid, n.ruletype, n.index, n.rewardstatus, args.gmid', n.subid, n.ruletype, n.index, n.rewardstatus, args.gmid)
									return true
								end
							end
						else
							-- break
						end
					end
				end
			end
			break
		end
	end
end

--特殊活动红点
function ActivityCache.reddotSgmdata(gmdata)
	if gmdata.sinfo.activityid == ActBase.ACTID6001 then --觉醒试炼
		if TrainingCache.TrainingCacheData.bossindex and TrainingCache.TrainingCacheData.bossindex >= 1 and TrainingCache.TrainingCacheData.bossindex <= 3 then
			if g_manager:find('UICityActivity') and g_manager:find('UICityActivity'):getButtonByActui('UIActivityTitleTrial') then 
				local clickargs = g_manager:find('UICityActivity'):getButtonByActui('UIActivityTitleTrial').clickargs
				local reddotalive = GameUserDefault.getString('UICityActivity'..'_'..clickargs..''..'_'..g_player.id) --, os.date("%j",g_now_time())..'~'..g_player.entertimes..'~'..math.floor(g_now_time()))
				local enters = reddotalive == '' or tonumber(string.split(reddotalive, '~')[2]) ~= g_player.entertimes
				if enters then
					return true
				end
			end
		end
	elseif gmdata.sinfo.activityid == ActBase.ACTID6002 then
			if ActivityCache.reddotActivityid6002(gmdata) then
				return true
			end
	elseif gmdata.sinfo.activityid == ActBase.ACTID6005 then --限时召唤
		for i,v in ipairs(gmdata.bostlist) do
			configid = v.reward[1].configid
			count = v.reward[1].count
			if gmdata.totalsummoncount >= v.score and not g_isFinishByIndex(gmdata.boxstatus,i) then
				return true
			end
		end

		if gmdata.free == 1 then
			return true
		end
	elseif gmdata.sinfo.activityid == ActBase.ACTID6007 then  	-- 超值基金
		if ActivityCache.reddotActivityid6007(gmdata) then
			return true
		end
	elseif gmdata.sinfo.activityid == ActBase.ACTID6008 then  	-- 千抽
		if ActivityCache.reddotActivityid6008(gmdata) then
			return true
		end
	elseif gmdata.sinfo.activityid == ActBase.ACTID6009 then

		print(debug.traceback())
		print(gmdata.index)
		print("wangyixiongdasb")
		-- if gmdata.index == 0 then
		-- 	return true
		-- end
		-- for i,v in ipairs(gmdata.reward) do
		-- 	if v.rewardtype == 0 then
		-- 		return ItemCache.getItemCount(gmdata.costconfigid) >= gmdata.costcount
		-- 	end
		-- end
	elseif gmdata.sinfo.activityid == ActBase.ACTID7001 then
		if g_server_time < gmdata.sinfo.endimte then
			if gmdata.isfree == 1 or ActivityCache.reddotActivityid7001(gmdata) then
				return true
			end
		end
	elseif gmdata.sinfo.activityid == ActBase.ACTID7002 then  	-- 跨服试炼
		for i,v in ipairs(gmdata.boxlist) do
			if not g_isFinishByIndex(gmdata.boxmark, v.pos) and gmdata.remaincount >= v.score then
				return true --有奖励可领取时
			end
		end
		if gmdata.count - gmdata.remaincount > 0 and g_server_time < gmdata.sinfo.endimte - 3600 then
			return true --有挑战次数时，非结算期
		end
	elseif gmdata.sinfo.activityid == ActBase.ACTID6003 then  	-- 占卜
		-- 每次上线红点
		if ItemCache.getItemCount(gmdata.costitemid) > 0 then
			local reddotalive = GameUserDefault.getString('UIWelfareTitle'..'_'..'Button_crossing'..gmdata.sinfo.activityid..gmdata.sinfo.picture..'_'..g_player.id)
			local enters = reddotalive == '' or tonumber(string.split(reddotalive, '~')[2]) ~= g_player.entertimes
			if enters then
				return true
			end
		end
	elseif 	gmdata.sinfo.activityid == ActBase.ACTID6004 then  	-- 占卜
		-- return true
		if ItemCache.getItemCount(ActivityCache.EggData.costitemid) >= ActivityCache.EggData.costitemnum  then
			return true
		end
	elseif gmdata.sinfo.activityid == ActBase.ACTID7003 then   	--新年狂欢
		if ActivityCache.allHero() then
			return true
		end		
	end
end

--非规则活动红点
function ActivityCache.reddotFaRulegmdata(gmdata, args)
	if gmdata.activityid == ActBase.ACTID1007 then --流行铁锤
		local configid = gmdata.rule[1].cost[1].configid
		local count = 0
		if not g_player.active_money[configid - 80030] then
			count = ItemCache.getItemCount(configid)
		else
			count = g_player.active_money[configid - 80030]
		end
		if count == 0 then
			return
		end
		if g_now_time() >= gmdata.endtime then --活动时间结束，进入预览时间
			local reddotalive = GameUserDefault.getString('UIActivityTitle'..'_'..'Button_crossing'..gmdata.activityid..gmdata.picture..'_'..g_player.id)
			local enters = reddotalive == '' or tonumber(string.split(reddotalive, '~')[2]) ~= g_player.entertimes
			if enters then
				return true
			end
		end
	end
end

function ActivityCache.reddotActivityid1055(gmdata)

	local reddotalive = GameUserDefault.getString('UIActivityTitlePrivate'..'_'..'Button_crossing'..gmdata.activityid..gmdata.picture..'_'..g_player.id)
	if reddotalive == '' then
		GameUserDefault.setString('UIActivityTitlePrivate'..'_'..'Button_crossing'..gmdata.activityid..gmdata.picture..'_'..g_player.id,'true_'..gmdata.endtime)
		return true
	else
		if tonumber(string.split(reddotalive, '_')[2]) == gmdata.endtime then
			if string.split(reddotalive, '_')[1] == 'true' then
				return true
			else
				return false
			end
		else
			GameUserDefault.setString('UIActivityTitlePrivate'..'_'..'Button_crossing'..gmdata.activityid..gmdata.picture..'_'..g_player.id,'true_'..gmdata.endtime)
			return true
		end
	end

end

function ActivityCache.reddotActivityid1058(gmdata)
	-- printLog(gmdata)
	local index = 0
        local reward = {}
        local sinfo = {}
        for i,v in ipairs(gmdata.rule) do
            if v.award[1].rewardtype ~= 0 then
                index = index + 1
            end
            table.insert(reward,v.award[1])
        end
        local costconfigid = nil
        local costcount = nil
        for i,v in ipairs(reward) do
            if v.rewardtype == 0 then
                costconfigid = gmdata.rule[index + 1].condition[1]
                costcount = gmdata.rule[index + 1].condition[2]
                break
            end
        end
        return index == 0 or (costconfigid and ItemCache.getItemCount(costconfigid) >= costcount)
end

--点金
function ActivityCache.reddotFreeGold()
	for i,v in ipairs(ActivityCache.goldDataList) do
		if v.id == 1 and v.count > 0 then
			return true
		end
	end
end


function ActivityCache.reddotDailyRedDot( )
	if g_player.lv < g_tab("TAB_GlobleValue",10142,"Value") then
		return
	end
	local data = {}
    for i,v in pairs(ActivityCache.datacaches) do
        if v.sinfo then
            if v.sinfo.activityid == 1026 then
                data = v
                break
            end
        else
            if v.activityid == 1026 then
                data = v
                break
            end
        end
	end
	-- printLog(data)
	-- print("=======")
	if next(data) then
		for i,v in ipairs(data.rule) do
			if  v.ruletype == 1002 and v.rewardstatus == 0 then
				return true
			end 
		end
	end
    if RechargeCache.reddotPrivilegeGift() then
		return true
	end
end

function ActivityCache.dowloadReward( ... )
	if g_player.loadrewarded == 0 and g_dowload_small_net_data and g_dowload_small_net_data.downurls and #g_dowload_small_net_data.downurls > 0 and GameUserDefault.getString("is_compressed"..#g_dowload_small_net_data.downurls) == "ok" then
		return true
	end		
end

function ActivityCache.reddotHookhunterFund( ... )
	for i,v in ipairs(g_tabSrc("TAB_ActivityDescribe")) do
		if v.Activityid == ActBase.ACTID1048 and v.Difference == 10486 then
			if ActivityCache.allAcFundPush(ActBase.ACTID1048, v.Photoid) then
				return true
			end
		end
	end
end

function ActivityCache.reddotTowerFund(...)
	for i,v in ipairs(g_tabSrc("TAB_ActivityDescribe")) do
		if v.Activityid == ActBase.ACTID1048 and v.Difference == 10481 then
			if ActivityCache.allAcFundPush(ActBase.ACTID1048, v.Photoid) then
				return true
			end
		end
	end

end

function ActivityCache.reddotRaceTowerFund(...)
	for i,v in ipairs(g_tabSrc("TAB_ActivityDescribe")) do
		if v.Activityid == ActBase.ACTID1048 and v.Difference == 10487 then
			if ActivityCache.allAcFundPush(ActBase.ACTID1048, v.Photoid) then
				return true
			end
		end
	end

end

function ActivityCache.reddotchessFund(...)
	for i,v in ipairs(g_tabSrc("TAB_ActivityDescribe")) do
		if v.Activityid == ActBase.ACTID1048 and v.Difference == 10485 then
			if ActivityCache.allAcFundPush(ActBase.ACTID1048, v.Photoid) then
				return true
			end
		end
	end

end

function  ActivityCache.reddotWarMainFund(...)
	for i,v in ipairs(g_tabSrc("TAB_ActivityDescribe")) do
		if v.Activityid == ActBase.ACTID1048 and v.Difference == 10484 then
			if ActivityCache.allAcFundPush(ActBase.ACTID1048, v.Photoid) then
				return true
			end
		end
	end

end

function  ActivityCache.reddotKingDomFund(...)
	if g_tab("TAB_GlobleValue",10302,"Value") <= g_player.lv then
		for i,v in ipairs(g_tabSrc("TAB_ActivityDescribe")) do
			if v.Activityid == ActBase.ACTID1060 and v.Difference == 10601 then
				if ActivityCache.allAcFundPush(ActBase.ACTID1060, v.Photoid) then
					return true
				end
			end
		end
	end

end


function ActivityCache.reddotTowerPurgatoryFund(...)
	for i,v in ipairs(g_tabSrc("TAB_ActivityDescribe")) do
		if v.Activityid == ActBase.ACTID1048 and v.Difference == 10482 then
			if ActivityCache.allAcFundPush(ActBase.ACTID1048, v.Photoid) then
				return true
			end
		end
	end
end

function ActivityCache.reddotSupremeFightFund(...)
	for i,v in ipairs(g_tabSrc("TAB_ActivityDescribe")) do
		if v.Activityid == ActBase.ACTID1049 and v.Difference == 10491 then
			if ActivityCache.allAcFundPush(ActBase.ACTID1049, v.Photoid) then
				return true
			end
		end
	end

end

function ActivityCache.reddotInvitePlayer()
    local reddot = false
    if ActivityCache.taskinfo then
        for i, v in ipairs(ActivityCache.taskinfo) do
            if (v.firends/v.need_firends >= 1) and (v.is_award == 0) then
                reddot = true
                return reddot
            else
                reddot =  false
            end
        end
    end
    return reddot
end
function ActivityCache.reddotHookhunterGift()
	if ShopCache.reddothunterShop() then
		return true
	end
	if ActivityCache.getGmdataByPicidAndActid(ActBase.ACTID1051, 2) then
		local viewrule = {}
		local daily
	    for i,v in ipairs(ActivityCache.getGmdataByPicidAndActid(ActBase.ACTID1051, 2).rule) do
	    	if v.ruletype == 4014 then
	    		table.insert(viewrule, v)
	    	end
	    	if v.ruletype == 1002 then
	    		daily = v
	    	end
	    end
	    table.sort(viewrule, function (a, b)
	    	if a.condition[1] ~= b.condition[1] then
	    		return a.condition[1] < b.condition[1]
	    	end
		end)
		if viewrule[1].condition[1] > viewrule[1].progress then
			
		elseif daily then
			return daily.rewardstatus == 0
		end
	end


end

function ActivityCache.gethandbookData( ... )
	local data = {}
	-- if not ActBase.handBoosConfigs or #ActBase.handBoosConfigs == 0 then
		for i,v in pairs(ActivityCache.datacaches) do
		    if v.sinfo then
		        if v.sinfo.activityid == 1059 and v.sinfo.picture == 1 then
		            data = v
		            break
		        end
		    else
		        if v.activityid == 1059 and v.picture == 1 then
		            data = v
		            break
		        end
		    end
		end
		if not next(data) then
			return data
		end	
		local configids = {}
		local delayedConfigs = {}
		for i,v in ipairs(data.rule) do
			local conf = string.split(v.describe,"|")
			if g_player.svropenday <= v.condition[2] and g_player.svropenday >= v.condition[1] then
				for _i,_v in ipairs(conf) do
					if _v ~= "" and tonumber(_v) ~= 0 then
						local itemData = g_tab("TAB_Item",tonumber(_v))
						if itemData then
							table.insert(configids,itemData.HeroID)
						end
					end	
				end
			end	
			if g_player.svropenday <= (v.condition[2] + v.condition[3]) and g_player.svropenday >= v.condition[1] then
				for _i,_v in ipairs(conf) do
					if _v ~= ""  and tonumber(_v) ~= 0 then
						local itemData = g_tab("TAB_Item",tonumber(_v))
						if itemData then
							table.insert(delayedConfigs,itemData.HeroID)
						end
					end	
				end
			end
		end
		ActBase.handBoosConfigs = configids
		ActBase.delayedConfigs = delayedConfigs
		return configids
	-- else
	-- 	return ActBase.handBoosConfigs
	-- end		
end

return ActivityCache