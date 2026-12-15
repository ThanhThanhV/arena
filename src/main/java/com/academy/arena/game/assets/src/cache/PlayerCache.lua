local PlayerCache = {}

g_player = {
	
}
g_player.id = 0
g_player.lv = 0
g_player.name = ''
g_player.entertimes = 0

PlayerCache.htrialRecord = {}
PlayerCache.herosaveGeinfo = {}
PlayerCache.htrialRecord.floor = 1
PlayerCache.htrialRecord.challenge_count = 0
PlayerCache.htrialRecord.auto_challenge = 0
PlayerCache.htrialRecord.buy_auto_challenge = 0

function PlayerCache.initLineup(reader)
	g_player.lineups = {}
	for i=1,50 do
		g_player.lineups[i] = {
			{
				lineuptype	= i,
				index		= 0,
				formationid	= 1,
				weaponid	= 0,
				heartenid	= 0,
				relieferid	= 0,
				heroid		= {
					0,0,0,0,0,0,0,0,0
				},
				cards		= {
					0,0,0,0
				}
			}
		}
	end
	print("初始化阵容数据",#reader.lineups)
	for i,v in ipairs(reader.lineups) do
		local data = {}
		data.index = v.index
		data.lineuptype = v.lineuptype
		data.formationid = v.formationid
		data.weaponid = v.weaponid
		data.heartenid = v.heartenid
		data.relieferid = v.relieferid
		data.heroid = {}
		for k,m in ipairs(v.heroid) do
			table.insert(data.heroid,m)
		end
		data.cards = {}
		for i=1,4 do
			if v.cards[i] then
				table.insert(data.cards,v.cards[i])
			else
				table.insert(data.cards,0)
			end	
		end
		-- for k,m in ipairs(v.cards) do
		-- 	table.insert(data.cards,m)
		-- end
		g_player.lineups[v.lineuptype][v.index + 1] = data
	end
end

function PlayerCache.reddotTreasureBuilding(reader)
    if not next(PlayerCache.herosaveGeinfo) and g_player.lv >= g_tab('TAB_GlobleValue', 10468, 'Value') then 
        return true
    else
        if PlayerCache.herosaveGeinfo.herosave.reward == 0 then 
	      return true 
	    else
		   	local lvNumUp = (g_player.lv - tonumber( g_tab("TAB_GlobleValue",10468,"Value"))) / tonumber( g_tab("TAB_GlobleValue",10469,"Value"))
			local vipUp = 0
		    for i,v in ipairs(g_tabSrc("TAB_Vip")) do
		        if v.VIPType == 60007 and g_player.vipLv == v.param then
		            vipUp = v.u_Configure[1]
		            break
		        end
		    end
		    local num = lvNumUp + vipUp + tonumber(g_tab("TAB_GlobleValue",10470,"Value"))
		    local count = 0
		    if PlayerCache.herosaveGeinfo.herosave.heroinfo then
			    for i,v in ipairs(PlayerCache.herosaveGeinfo.herosave.heroinfo)do 
	            	count = count + v.count
	            end 
	        end
		    if (PlayerCache.herosaveGeinfo.herosave and count < num)  then
		    	return true
		    end
	    end 
    end 
end

function PlayerCache.getEmptyLine()
	return {
		lineuptype	= 0,
		index		= 0,
		formationid	= 1,
		weaponid	= 0,
		heartenid	= 0,
		relieferid	= 0,
		heroid		= {
			0,0,0,0,0,0,0,0,0
		},
		cards		= {
			0,0,0,0
		}
	}
end

function PlayerCache.midnightRefresh()
	print('00:00刷新')
	NetWorkManager.sendMsg(msg_pb.MSGID_MAIL_LOAD_REQ)                  --邮件
	NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_ONLINE_TIME_REQ)			--在线时长
	NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_PLAN_REQ)				--主线奖励进度
	NetWorkManager.sendMsg(msg_pb.MSGID_RECHARGE_VIPGIFT_REQ)			--vip获取奖励 和 奖励状态
	NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_REDENVELOPE_LIST_REQ)	--取红包列表
	NetWorkManager.sendMsg(msg_pb.MSGID_INFINITETRIAL_OPEN_REQ)  		--无尽试炼状态
	-- NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_LIST_REQ)  			--获取活动列表
	NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_GOLD_REQ)              --点金次数
	NetWorkManager.sendMsg(msg_pb.MSGID_SKIN_LIST_REQ)              	--皮肤列表
	NetWorkManager.sendMsg(msg_pb.MSGID_SHOP_INIT_REQ)					--商店初始化
	NetWorkManager.sendMsg(msg_pb.MSGID_INSTANCE_GETINFO_REQ)			--副本信息
	NetWorkManager.sendMsg(msg_pb.MSGID_TREASURE_INFO_REQ)              --岐山之战
	
	NetWorkManager.sendMsg(msg_pb.MSGID_TREASURE_OPEN_LUCKDRAW_REQ)     --宝物抽奖
	NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_VIPCOUNT_REQ)			--次数
	NetWorkManager.sendMsg(msg_pb.MSGID_RECHARGE_GETRECHARGELIST_REQ)	--充值信息
	NetWorkManager.sendMsg(msg_pb.MSGID_TURNTABLE_GETINFO_REQ)			--寻宝街
	NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_LIST_REQ)				--帮会列表
	NetWorkManager.sendMsg(msg_pb.MSGID_CARD_LIST_REQ)					--决斗盘
	NetWorkManager.sendMsg(msg_pb.MSGID_HEARTEN_EQUIP_LIST_REQ)
	NetWorkManager.sendMsg(msg_pb.MSGID_GUILDWORLDBOSS_GET_STATUS_REQ)	
	NetWorkManager.sendMsg(msg_pb.MSGID_GUILDWORLDBOSS_GET_STATUS_REQ)	
	if g_tab("TAB_GlobleValue",10333,"Value") and g_player.lv >= g_tab("TAB_GlobleValue",10333,"Value") then
		NetWorkManager.sendMsg(msg_pb.MSGID_HUNTERTRIAL_INFO_REQ)			--猎人试炼
	end
	
	ActivityCache.up6000ActidRefresh()										--获取6000+活动
	if #ActivityCache.openlist > 0 then
		g_closeActivityView()
		for i,v in ipairs(DlgManager[DlgManager._window]:getChildren()) do
			if v.__cname and (v.__cname ~= 'UIMainHomeTitle' and v.__cname ~= 'UIMainHome' and v.__cname ~= 'UIMainHomeChat') then
				g_closeDlgWithName(v.__cname)
			end
		end
		g_manager:cleanUp(DlgManager._tips)
		g_showTipsById(2598)
	end

	for i=1,10 do
		local reader = mission_pb.MSG_MISSION_GET_LIST_REQ()
		reader.datatype = i
		NetWorkManager.sendMsg(msg_pb.MSGID_MISSION_GET_LIST_REQ,reader)
	end
	for i=3,5 do
		local reader = ranking_pb.MSG_RANKING_BOX_REQ()
		reader.ranktype = i
		NetWorkManager.sendMsg(msg_pb.MSGID_RANKING_BOX_REQ, reader)
	end
	g_player.entertimes = 0
	g_appoint_clock_9 = g_getAppointTimestamp(0,0,9)
	g_appoint_clock_19 = g_getAppointTimestamp(0,0,19)
	GameUserDefault.setString('adv_chooseskill'..g_player.id, 'false')
	AdventureCache.openData.midnightRefresh = 1
	FightCache.removeBattleData(GameConst.FIGHT_TYPE_3001)
	if g_tab("TAB_GlobleValue",10302,"Value") and g_player.lv >= g_tab("TAB_GlobleValue",10302,"Value") then
		NetWorkManager.sendMsg(msg_pb.MSGID_DUELKING_LIST_REQ)              --决斗王国
	end

	if (g_player.lv >= g_tab("TAB_GlobleValue",10245,"Value") and g_player.worldLv >= g_tab("TAB_GlobleValue",10246,"Value")) or g_player.lv >= g_tab("TAB_GlobleValue",10389,"Value")  then
		NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_INFO_REQ)
		NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_FINAL_INIT_REQ)
		NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_LEGEND_REQ)
		NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_GETRIVAL_REQ)
		NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_FINAL_REWARD_LIST_REQ)
	end

	if g_player.lv >= g_tab("TAB_GlobleValue",10396,"Value") then
		NetWorkManager.sendMsg(msg_pb.MSGID_CROSSPVP_FINAL_STATE_REQ)
		NetWorkManager.sendMsg(msg_pb.MSGID_CROSSPVP_FINAL_INFO_REQ)
		NetWorkManager.sendMsg(msg_pb.MSGID_CROSSPVP_FINAL_RANK_LIST_REQ)
		NetWorkManager.sendMsg(msg_pb.MSGID_CROSSPVP_FINAL_GUESS_REQ)
	end

	if g_player.lv >= g_tab("TAB_GlobleValue",10367,"Value") and g_player.svropenday >= g_tab("TAB_GlobleValue",10366,"Value") then   -- 多阵容
		NetWorkManager.sendMsg(msg_pb.MSGID_CROSSPVP_INFO_REQ)
		NetWorkManager.sendMsg(msg_pb.MSGID_CROSSPVP_RECORD_REQ)
	end
		
 	for k,v in pairs(DlgManager.uiTables) do
        if v and v.midnightRefresh   then
            v:midnightRefresh()
        end
    end

    local orders = {100,200,300,400,500,600,700,1000}
    for i,v in ipairs(orders) do
        for k,ui in ipairs(DlgManager[v]:getChildren()) do
            if ui and ui.midnightRefresh and not DlgManager.uiTables[ui.__cname] then
                ui:midnightRefresh()
            end
        end
    end
    if g_tab("TAB_GlobleValue",10407,"Value") and g_player.lv >= g_tab("TAB_GlobleValue",10407,"Value")  then
    	ThreeWaysCache.setEmptyData()
		NetWorkManager.sendMsg(msg_pb.MSGID_STONE_OCEAN_INFO_REQ) -- 石子海
	end
	if g_player.lv >= g_tab("TAB_GlobleValue",10467,"Value") and not g_manager:find("UIMagicWishFight") then
		NetWorkManager.sendMsg(msg_pb.MSGID_AINGRADE_GETINFO_REQ) 		
	end
end

function PlayerCache.onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_PLAYER_ENTER_SECEN_RESP then -- 所有背包信息
		if not g_player.lineups or not next(g_player.lineups) then
			g_player.lineups = {}
			for i=1,50 do
				g_player.lineups[i] = {
					{
						lineuptype	= i,
						index		= 0,
						formationid	= 1,
						weaponid	= 0,
						heartenid	= 0,
						relieferid	= 0,
						heroid		= {
							0,0,0,0,0,0,0,0,0
						},
						cards		= {
							0,0,0,0
						}
					}
				}
			end
		end	
		g_dowload_small_pack()
		g_zone_subtime = reader.subTime or g_zone_subtime
		g_team_can_ready = true --组队赛一次性记录
		g_bindImeiID()
		PlayerCache.initPlayerBaseData(reader)
		g_player.servername = reader.servername
		g_server_name = reader.servername
		if device.platform == "android" or device.platform == "ios" then
			if FAXINGNAME == "jxbh" and device.platform == "ios" then
				sdk_updateUserInfo("EnterServer")
			else
				sdk_updateUserInfo("EnterGame")
			end
			
		end
		if g_is_ios_check then
		else
			g_actors_jump_learn = g_actors_jump_learn or 0
			if g_actors_jump_learn == 0 then
				g_actors_maxlv = 0
				for i,v in ipairs(LoginCache.actors) do
					if v.id ~= g_player.id and v.lv > g_actors_maxlv then
						g_actors_maxlv = v.lv
					end
				end
				if g_actors_maxlv >= g_tab("TAB_GlobleValue", 10263, 'Value') then
					g_actors_jump_learn = 1
				end
			end
		end

		g_player.last_lv = g_player.lv
		g_player.lastfightpower = g_player.fightpower
		g_player.vipLv = g_getPlayerVipLevel()
		if not g_player.lastVipLv then
			g_player.lastVipLv = g_player.vipLv
		end
		g_player.changenamenum = reader.changenamenum
		g_player.createtime = reader.player.createtime

		g_role_create_time = reader.player.createtime
		GameUserDefault.setInteger(g_player.id.."role_create_time",g_role_create_time)

		g_appoint_clock_9 = g_getAppointTimestamp(0,0,9)
		g_appoint_clock_19 = g_getAppointTimestamp(0,0,19)
		
		local data = os.date("*t",g_role_create_time)
		local firstLogin = g_role_create_time - data.hour*60*60 - data.min*60 - data.sec
		local loginDay = math.floor((g_server_time - firstLogin)/24*60*60) + 1
		g_sdk_updateLoginDay(loginDay)
		if loginDay == 2 then
			g_sdk_uploadDatasByServer("secondary_retention")
		elseif loginDay == 4 then
			g_sdk_uploadDatasByServer("3days_retention")
		end


		GuildCache.myGuildData.id = reader.player.factionid--	//帮会ID
		if GuildCache.myGuildData.id > 0 then
			NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_INFO_REQ)
			NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_LINEUP_REQ)
			NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_TRICKINFO_REQ)
			-- NetWorkManager.sendMsg(msg_pb.MSGID_PIKACHU_INFO_REQ)
		end
		GuildCache.myGuildData.lastid = GuildCache.myGuildData.id
		GuildCache.myGuildData.authority = reader.player.authority--   //帮会职位 
		
		NetWorkManager.sendMsg(msg_pb.MSGID_MAIL_LOAD_REQ)                  --邮件
		NetWorkManager.sendMsg(msg_pb.MSGID_LINEUP_LIST_REQ)				--所有阵容
		NetWorkManager.sendMsg(msg_pb.MSGID_HEROSAVE_GETINFO_REQ)  		    --英雄上传
		NetWorkManager.sendMsg(msg_pb.MSGID_HERO_BAG_REQ)					--精灵包裹数据
		NetWorkManager.sendMsg(msg_pb.MSGID_SHOP_INIT_REQ)					--商店初始化
		NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_ONLINE_TIME_REQ)			--在线时长
		NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_PLAN_REQ)				--主线奖励进度
		NetWorkManager.sendMsg(msg_pb.MSGID_INSTANCE_GETINFO_REQ)			--副本信息
		NetWorkManager.sendMsg(msg_pb.MSGID_HERO_HANDBOOK_REQ)				--图鉴
		NetWorkManager.sendMsg(msg_pb.MSGID_HERO_RECOMMEND_REQ)				--推荐阵容
		NetWorkManager.sendMsg(msg_pb.MSGID_RECHARGE_GETRECHARGELIST_REQ)	--充值信息
		NetWorkManager.sendMsg(msg_pb.MSGID_RECHARGE_VIPGIFT_REQ)			--vip获取奖励 和 奖励状态
		NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_REDENVELOPE_LIST_REQ)	--取红包列表
		NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_LIST_REQ)				--帮会列表
		NetWorkManager.sendMsg(msg_pb.MSGID_ARTIFACT_LIST_REQ) 				--神器列表
		NetWorkManager.sendMsg(msg_pb.MSGID_ARTIFACT_SKIN_LIST_REQ)         --神器幻化
		NetWorkManager.sendMsg(msg_pb.MSGID_INFINITETRIAL_OPEN_REQ)  		--无尽试炼状态
		NetWorkManager.sendMsg(msg_pb.MSGID_TURNTABLE_GETINFO_REQ)          --寻宝街
		NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_GETTASK_REQ)            --公会活跃
		NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_GET_APPEARANCE_REQ)      --头像，称号
		NetWorkManager.sendMsg(msg_pb.MSGID_ADVENTURE_LIST_REQ)  			--请求冒险
		NetWorkManager.sendMsg(msg_pb.MSGID_NFRIEND_LIST_REQ) 				--取好友列表
		-- NetWorkManager.sendMsg(msg_pb.MSGID_PLANEWAR_OPEN_REQ)              --打开位面征战 --红点
		NetWorkManager.sendMsg(msg_pb.MSGID_PLANEWAR_INFO_REQ)
		if g_player.lv >= g_tab("TAB_GlobleValue",10467,"Value") and not g_is_ios_check then
			NetWorkManager.sendMsg(msg_pb.MSGID_ARTIFACT_BLESSING_INFO_REQ) -- 神器解封
			if not g_manager:find("UIMagicWishFight") then
				NetWorkManager.sendMsg(msg_pb.MSGID_AINGRADE_GETINFO_REQ) 
			end	
		end
		if g_player.lv >= g_tab("TAB_Adventure",5,"OpenLv") or g_player.lv >= 65 then
			NetWorkManager.sendMsg(msg_pb.MSGID_MAZE_OPEN_REQ)                 	--幻境迷宫
		end
		if g_player.lv >= g_tab("TAB_Adventure",3,"OpenLv") then
			NetWorkManager.sendMsg(msg_pb.MSGID_CONQUER_INFO_REQ)
		end
		NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_EXTREMETRAINING_REQ)  	--觉醒试炼
		NetWorkManager.sendMsg(msg_pb.MSGID_RESONATE_INIT_REQ)             	--共鸣塔格子
		NetWorkManager.sendMsg(msg_pb.MSGID_HEARTEN_LIST_REQ)              	--美人
		NetWorkManager.sendMsg(msg_pb.MSGID_HEARTEN_EQUIP_LIST_REQ)
		NetWorkManager.sendMsg(msg_pb.MSGID_HEARTEN_NEW_LIST_REQ)           --美人
		NetWorkManager.sendMsg(msg_pb.MSGID_GUILDWORLDBOSS_GET_STATUS_REQ)	
		if g_player.lv >= g_tab("TAB_GlobleValue",10441,"Value") then
			NetWorkManager.sendMsg(msg_pb.MSGID_ORBMENT_GETINFO_REQ)	
		end
		for i=2,6 do
			local reader = racetower_pb.MSG_RACETOWER_INFO_REQ()
			reader.race_type = i
			NetWorkManager.sendMsg(msg_pb.MSGID_RACETOWER_INFO_REQ,reader)
		end
		if not g_auto_enter_not_request_actlist then -- 断线重连不获取
			-- if g_player.lv < 5 then
			-- else
			ChatCahe.reloadLocalChatInfo()
			NetWorkManager.sendMsg(msg_pb.MSGID_CHAT_INIT_REQ)
				NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_LIST_REQ)  			--获取活动列表 触发loading数据加载完成
				-- if g_player.lv>7 then
					
				-- 	-- NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_CHAMP_INIT_REQ)           --冠军赛初始化
				-- 	-- NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_CHAMP_RANK_REQ)     		--冠军赛排行数据
				-- 	-- NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_CHAMP_BULLET_LIST_REQ)
				-- end
				if g_player.lv>7 then
					NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_INIT_REQ)  				--竞技场初始化
					NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_RANK_TARGET_REQ)         	--竞技场排位赛刷新挑战目标
					NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_RANK_LIST_REQ)          	--竞技场排位赛排行榜
					NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_CHAMP_INIT_REQ)           --冠军赛初始化
					NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_CHAMP_RANK_REQ)     		--冠军赛排行数据
					NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_CHAMP_BULLET_LIST_REQ)
				end
			NetWorkManager.sendMsg(msg_pb.MSGID_WINS_INFO_REQ)					--连胜挑战自己信息
			NetWorkManager.sendMsg(msg_pb.MSGID_WINS_LIST_MATE_PLAYER_REQ)		--连胜挑战已匹配的列表
			NetWorkManager.sendMsg(msg_pb.MSGID_WINS_RANK_REQ)					--连胜挑战排行榜
			NetWorkManager.sendMsg(msg_pb.MSGID_WINS_CHALLENGE_RECORD_REQ)		--连胜挑战记录
			NetWorkManager.sendMsg(msg_pb.MSGID_WINS_TASK_INFO_REQ)				--连胜挑战任务奖励
		else
			for i,v in ipairs(ActivityCache.backendlist) do
				if v.activityid == 1033 or v.activityid == 1001 then
					local reader = activity_pb.MSG_ACTIVITY_GETDATA_REQ()
					reader.gmid:append(v.gmid)
					NetWorkManager.sendMsg(ActivityCache.MsgidFromActid[1001], reader)
				end
			end
		end
		-- 跨点离线，重连刷活动
		g_closeChargeActivity()
		if g_offline_time then
			if os.date('%j', g_offline_time) ~= os.date('%j', g_server_time) then
				NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_LIST_REQ)
				if #ActivityCache.openlist > 0 then
					g_closeActivityView()
					for i,v in ipairs(DlgManager[DlgManager._window]:getChildren()) do
						if v.__cname and (v.__cname ~= 'UIMainHomeTitle' and v.__cname ~= 'UIMainHome' and v.__cname ~= 'UIMainHomeChat') then
							g_closeDlgWithName(v.__cname)
						end
					end
					g_manager:cleanUp(DlgManager._tips)
					g_showTipsById(2598)
				end
				print('--跨点离线，重连刷活动--')
				print('--跨点离线，重连刷活动--')
			end
			g_offline_time = nil
		end

		
		g_auto_enter_not_request_actlist = nil
		NetWorkManager.sendMsg(msg_pb.MSGID_RECHARGE_BARGAINGIFT_REQ)

		-- NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_LOG_REQ)             	--帮会日志
		
		NetWorkManager.sendMsg(msg_pb.MSGID_RECHARGE_LIMITGIFTPACK_REQ)     --限时礼包
		if g_tab("TAB_GlobleValue",10353,"Value") and g_player.lv >= g_tab("TAB_GlobleValue",10353,"Value") and MissionCache.isRelieferOpen() then
			NetWorkManager.sendMsg(msg_pb.MSGID_SUPPORTVEHICLE_INFO_REQ) -- 机甲
		end
		if g_tab("TAB_GlobleValue",10407,"Value") and g_player.lv >= g_tab("TAB_GlobleValue",10407,"Value")  then
			ThreeWaysCache.setEmptyData()
			NetWorkManager.sendMsg(msg_pb.MSGID_STONE_OCEAN_INFO_REQ) -- 石子海
		end
		if g_player.lv >= g_tab("TAB_GlobleValue",10421,"Value") then
			NetWorkManager.sendMsg(msg_pb.MSGID_STAND_GETINFO_REQ)
		end

		
		if g_player.lv >= g_tab("TAB_GlobleValue",10075,"Value") then
			NetWorkManager.sendMsg(msg_pb.MSGID_ZONE_ARENA_INIT_REQ)          	--天梯排位赛
			NetWorkManager.sendMsg(msg_pb.MSGID_ZONE_CHAMP_INIT_REQ)        	--天梯冠军赛
			-- NetWorkManager.sendMsg(msg_pb.MSGID_ZONE_ARENA_TARGET_REQ)
		end

		NetWorkManager.sendMsg(msg_pb.MSGID_ZONE_ITEM_LIST_REQ)         	--世界等级
		NetWorkManager.sendMsg(msg_pb.MSGID_HALLOW_LIST_REQ)         		--圣物列表
		NetWorkManager.sendMsg(msg_pb.MSGID_HALLOW_MISSION_INFO_REQ)        --圣纹成就列表
		NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_GOLD_REQ)              --点金次数
		NetWorkManager.sendMsg(msg_pb.MSGID_SKIN_LIST_REQ)              	--皮肤列表
		NetWorkManager.sendMsg(msg_pb.MSGID_TEMPLE_OPEN_REQ)				--勇者圣殿
		NetWorkManager.sendMsg(msg_pb.MSGID_TREASURE_INFO_REQ)				--祁山之战
		NetWorkManager.sendMsg(msg_pb.MSGID_TREASURE_OPEN_LUCKDRAW_REQ)     --宝物抽奖
		NetWorkManager.sendMsg(msg_pb.MSGID_TREASURE_SCHEME_LIST_REQ)		--宝物套装
		if g_tab("TAB_GlobleValue",10333,"Value") and g_player.lv >= g_tab("TAB_GlobleValue",10333,"Value") then
			NetWorkManager.sendMsg(msg_pb.MSGID_HUNTERTRIAL_INFO_REQ)			--猎人试炼
		end

		NetWorkManager.sendMsg(msg_pb.MSGID_EXPEDITION_INIT_REQ)
		NetWorkManager.sendMsg(msg_pb.MSGID_TOTEM_LIST_REQ) 				--塔罗牌
		NetWorkManager.sendMsg(msg_pb.MSGID_WARREPORT_COLLECTION_LIST_REQ)
		NetWorkManager.sendMsg(msg_pb.MSGID_CARD_LIST_REQ)					--决斗盘
		NetWorkManager.sendMsg(msg_pb.MSGID_DUELDISK_LIST_REQ)   			--决斗盘


		if g_tab("TAB_GlobleValue",10355,"Value") and g_player.lv >= g_tab("TAB_GlobleValue",10355,"Value") then
			NetWorkManager.sendMsg(msg_pb.MSGID_RESONATE_GETEXTENDS_REQ) -- 装备共鸣
		end
		if g_tab("TAB_Adventure",7,"OpenLv") and g_player.lv >= g_tab("TAB_Adventure",7,"OpenLv") or g_player.lv >= 65 then
			NetWorkManager.sendMsg(msg_pb.MSGID_CHESSBOARD_INFO_REQ) -- 专属
		end
		if g_player.lv >= g_tab("TAB_GlobleValue",10383,"Value") then
            NetWorkManager.sendMsg(msg_pb.MSGID_WORLDRANK_ATTENDANT_LIST_REQ)
        end
		if g_is_ios_check then
			NetWorkManager.sendMsg(msg_pb.MSGID_CHESSBOARD_INFO_REQ)
		end

		local req = exclusive_pb.MSG_EXCLUSIVE_INFO_REQ()
		NetWorkManager.sendMsg(msg_pb.MSGID_EXCLUSIVE_INFO_REQ, req)
		
		for i=1,10 do
			local reader = mission_pb.MSG_MISSION_GET_LIST_REQ()
			reader.datatype = i
			NetWorkManager.sendMsg(msg_pb.MSGID_MISSION_GET_LIST_REQ,reader)
		end
		for i=3,5 do
			local reader = ranking_pb.MSG_RANKING_BOX_REQ()
			reader.ranktype = i
			NetWorkManager.sendMsg(msg_pb.MSGID_RANKING_BOX_REQ, reader)
		end

		local ostime = string.split(os.date("%w %H",g_server_time), ' ')
		if reader.player.factionid > 0 and (tonumber(ostime[1]) % 2) == 1 then --周一 三 五 公会战
			NetWorkManager.sendMsg(msg_pb.MSGID_FACTIONWAR_OPEN_REQ)
			NetWorkManager.sendMsg(msg_pb.MSGID_FACTIONWAR_BOX_REQ)
			NetWorkManager.sendMsg(msg_pb.MSGID_FACTIONWAR_ACHIEVEMENT_REQ)
		end

		if g_tab('TAB_Adventure', 6, 'OpenLv') and g_player.lv >= g_tab('TAB_Adventure', 6, 'OpenLv') and g_player.svropenday >= g_tab('TAB_Adventure', 6, 'SeverTime') and tonumber(ostime[1]) > 0 and (tonumber(ostime[1]) % 2) == 0 then
			if tonumber(ostime[2]) < g_tab("TAB_GlobleValue", 10080, 'Value') then --22:00 结算
				if tonumber(ostime[2]) >= g_tab("TAB_GlobleValue", 10079, 'Value') then -- 8:00 开启
					NetWorkManager.sendMsg(msg_pb.MSGID_DIMENSIONAL_OPEN_REQ)
				end
			end
		end


		if g_player.lv >= g_tab("TAB_GlobleValue",10166,"Value") and g_player.svropenday > g_tab("TAB_GlobleValue",10167,"Value") then	
			local reader = team_pb.MSG_TEAM_REQUEST_LIST_REQ()
			reader.teamid = 1
			NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_REQUEST_LIST_REQ,reader)
			NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_INVITE_LIST_REQ)
			NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_OPEN_REQ)
		end


		local openLv =  g_tab("TAB_GlobleValue",10322,"Value")
		if openLv and g_player.lv >= openLv then
			NetWorkManager.sendMsg(msg_pb.MSGID_FAVOUR_LIST_REQ)
		end

		--汉中
		if g_player.lv >= g_tab("TAB_GlobleValue",10215,"Value") and g_player.svropenday > g_tab("TAB_GlobleValue",10216,"Value") then	
			NetWorkManager.sendMsg(msg_pb.MSGID_COMPET_INIT_REQ)
			NetWorkManager.sendMsg(msg_pb.MSGID_COMPET_ADVENTURE_LIST_REQ)
		end
		--多阵容PVP
		if g_player.lv >= g_tab("TAB_GlobleValue",10367,"Value") and g_player.svropenday >= g_tab("TAB_GlobleValue",10366,"Value") then   -- 多阵容
			NetWorkManager.sendMsg(msg_pb.MSGID_CROSSPVP_INFO_REQ)
			NetWorkManager.sendMsg(msg_pb.MSGID_CROSSPVP_RECORD_REQ)
		end
		--王者赛
		if g_player.lv >= g_tab("TAB_GlobleValue",10396,"Value") then
			NetWorkManager.sendMsg(msg_pb.MSGID_CROSSPVP_FINAL_STATE_REQ)
			NetWorkManager.sendMsg(msg_pb.MSGID_CROSSPVP_FINAL_INFO_REQ)
			NetWorkManager.sendMsg(msg_pb.MSGID_CROSSPVP_FINAL_RANK_LIST_REQ)
			NetWorkManager.sendMsg(msg_pb.MSGID_CROSSPVP_FINAL_GUESS_REQ)
		end


		NetWorkManager.sendMsg(msg_pb.MSGID_ITEM_BAG_REQ)					--道具背包数据  --拉取完毕标识，初始化UI
		
		AdventureCache.oninit()
		
		if g_manager:find("UIMainHomeTitle") then
			g_manager:find("UIMainHomeTitle"):updateHeroInf()
		end
		--段位赛
		if (g_player.lv >= g_tab("TAB_GlobleValue",10245,"Value") and g_player.worldLv >= g_tab("TAB_GlobleValue",10246,"Value")) or g_player.lv >= g_tab("TAB_GlobleValue",10389,"Value") then
			GameUserDefault.setString('is_fight_'..g_player.id, 'false')
			GameUserDefault.setString('is_reboot_'..g_player.id,'true') 
			NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_INFO_REQ)
			NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_FINAL_INIT_REQ)
			NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_LEGEND_REQ)
			NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_GETRIVAL_REQ)
			NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_FINAL_REWARD_LIST_REQ)
		end
		if g_tab("TAB_GlobleValue",10302,"Value") and g_player.lv >= g_tab("TAB_GlobleValue",10302,"Value") then
			NetWorkManager.sendMsg(msg_pb.MSGID_DUELKING_LIST_REQ)              --决斗王国
		end
		NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_VIPCOUNT_REQ)

		NetWorkManager.sendMsg(msg_pb.MSGID_REBORNBOSS_INFO_REQ)
		if sdk_reportInfo then
			sdk_reportInfo("enter")
		end
		
	elseif msgId == msg_pb.MSGID_LINEUP_LIST_RESP then
		PlayerCache.initLineup(reader)
		CrosspvpCache.initLineup(reader)
		SkeletonCache:startCache(msg_pb.MSGID_LINEUP_LIST_RESP) --精灵缓存
    elseif msgId == msg_pb.MSGID_HEROSAVE_GETINFO_RESP and reader.returncode == 0  then
    	    if #reader.herosave.heroinfo > 0 then 
	    	    PlayerCache.herosaveGeinfo = reader
    	    end
	elseif msgId == msg_pb.MSGID_PLAYER_UPDATE_RESP then
		PlayerCache.initPlayerBaseData(reader)
		
		-- printLog(reader)
		PlayerCache.checkFightPowerUp()	
		if g_manager:find("UIMainHomeTitle") then
			g_manager:find("UIMainHomeTitle"):updateHeroInf()
		end
		GuildCache.myGuildData.id = reader.player.factionid--	//帮会ID
		if GuildCache.lastid ~= reader.player.factionid and GuildCache.lastid ~= nil then
			if reader.player.factionid > 0 then
				print("------进工公会了")
				g_sdk_uploadDatasByServer("marriage")
				-- g_showTipsById(907)
				g_openTips(string.format(g_getStrById(919),g_player.name))
				if g_manager:find("UIGuildHome") or g_manager:find("UIGuildCreate") then
					g_closeDlgWithName("UIGuildHome")
					g_closeDlgWithName("UIGuildCreate")
					GuildCache.myGuildData.authority = reader.player.authority
					-- g_openDlgWithName("UIGuildHall",DlgManager._view)
					g_is_enter_guild = true
				end
				NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_LIST_REQ)
				NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_INFO_REQ)
				NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_LINEUP_REQ)
				-- NetWorkManager.sendMsg(msg_pb.MSGID_PIKACHU_INFO_REQ)
				NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_TRICKINFO_REQ)
				NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_REDENVELOPE_LIST_REQ)
			else
				print("------被踢出公会了",g_outGuild)
				if g_outGuild then
					g_showTipsById(921)
					g_outGuild = false
				else
					g_showTipsById(922)
				end
				GuildCache.myGuildData = {}
				GuildCache.redPackData = {}
				g_closeDlgWithName("UIGuildApplyList")
				g_closeDlgWithName("UIGuildHall")
				-- g_closeDlgWithName("UIGuildInheritRank")
				-- g_closeDlgWithName("UIGuildJob")
				-- g_closeDlgWithName("UIGuildlSelectHeader")
				g_closeDlgWithName("UIGuildMain")
				-- g_closeDlgWithName("UIGuildMemberInfo")
				g_closeDlgWithName("UIGuildNotice")
				g_closeDlgWithName("UIGuildRename")
				-- g_closeDlgWithName("UIGuildSelectIcon")
				g_closeDlgWithName("UIGuildSetJoinNeed")
				-- g_closeDlgWithName("UIGuildwarReady")
				-- g_closeDlgWithName("UIGuildwarMember")
				g_closeDlgWithName("UIGuildBuild")
				g_closeDlgWithName("UIGuildRed")
				if g_main_home then
					-- g_openDlgWithName("UIGuildHome",DlgManager._view)
				end
				g_openDlgWithName("UIGuildCreate",DlgManager._view)
			end
		end
		
		-- print("============",GuildCache.lastid,GuildCache.myGuildData.id)
		GuildCache.lastid = GuildCache.myGuildData.id or 0
		GuildCache.myGuildData.authority = reader.player.authority--   //帮会职位 	
		NetWorkManager.sendMsg(msg_pb.MSGID_TOWER_PURGATORY_OPEN_REQ)
		NetWorkManager.sendMsg(msg_pb.MSGID_TOWER_PURGATORY_TASKOPEN_REQ)
		NetWorkManager.sendMsg(msg_pb.MSGID_TOWER_PURGATORY_STAR_REQ)

		-- if g_player.lv >= g_tab("TAB_GlobleValue",10245,"Value") and g_player.worldLv >= g_tab("TAB_GlobleValue",10246,"Value") then
			-- NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_INFO_REQ)
		-- end
		dump("玩加VIP等级提升")
		g_checkVIPLevelUp()
	elseif msgId == msg_pb.MSGID_PLAYER_ONLINE_TIME_RESP then
		PlayerCache.initOnLineTime(reader)
	elseif msgId == msg_pb.MSGID_PLAYER_ONLINE_AWARD_RESP then
		PlayerCache.initOnLineTime(reader)
		if reader.award and #reader.award >0 then
			HistoryCache.checkAward(reader.award)
		end
	elseif msgId == msg_pb.MSGID_PLAYER_PLAN_RESP then 
		if reader.returncode == 0 then
			PlayerCache.initPlanlist(reader)
		end
	elseif msgId == msg_pb.MSGID_PLAYER_PLANUPDATE_RESP then
		if reader.returncode == 0 then
			for i,v in ipairs(g_player.planlist) do
				if v.tid == reader.plan.tid then
					v.tid = reader.plan.tid
					v.val = reader.plan.val
					v.rewardindex = reader.plan.rewardindex
				end
			end
		end
	elseif msgId == msg_pb.MSGID_INSTANCE_GETINFO_RESP then
		InstanceCache.initData(reader)
	elseif msgId == msg_pb.MSGID_ARTIFACT_LIST_RESP then
		if reader.returncode == 0 then
			ArtifactCache.initData(reader)
		end
	elseif msgId == msg_pb.MSGID_FACTION_GETTASK_RESP then
		if reader.returncode == 0 then
			GuildCache.initActive(reader)
		end
	elseif msgId == msg_pb.MSGID_PLANEWAR_OPEN_RESP then
		if reader.returncode == 0 then
			PlanewarCache.initGridData(reader)
		end
	elseif msgId == msg_pb.MSGID_MAZE_OPEN_RESP then
		-- print("000000000000000000000")
		if reader.returncode == 0 then
			MazeCache.initMazeData(reader)
		end
	elseif msgId == msg_pb.MSGID_ZONE_ITEM_LIST_RESP then
		--printLog(reader)
		if reader.returncode == 0 then
			for i,v in ipairs(reader.item) do
				local serverid = v.serverid
				if tonumber(serverid) == tonumber(g_player.serverid) then
					g_player.worldLv = v.worldlv
					break
				end
			end
		end	
	elseif msgId == msg_pb.MSGID_DUELKING_LIST_RESP and reader.returncode == 0 then
		DuelkingCache.initduelking(reader)
	elseif msgId == msg_pb.MSGID_PLAYER_BROADCAST_RESP then
		PlayerCache.consolePushInfo = {}
		PlayerCache.consolePushInfoNoRemove = {}
		PlayerCache.readyPlayerId = PlayerCache.readyPlayerId or {}
		for i,v in ipairs(reader.list) do
			local data = {
				id = v.id ,
				starttime = v.starttime,
				expiretime = v.expiretime,
				interval = v.interval,
				content = v.content
			}
			table.insert(PlayerCache.consolePushInfo,data)
			table.insert(PlayerCache.consolePushInfoNoRemove,data)
		end
		g_raceLampActionConsole()		
	elseif (msgId == msg_pb.MSGID_HUNTERTRIAL_INFO_RESP or msgId == msg_pb.MSGID_HUNTERTRIAL_CHALLENGE_RESP or msgId == msg_pb.MSGID_HUNTERTRIAL_AUTO_CHALLENGE_RESP) and reader.returncode == 0 then
		PlayerCache.htrialRecord = {}
		PlayerCache.htrialRecord.floor = reader.record.floor + 1
		PlayerCache.htrialRecord.challenge_count = reader.record.challenge_count
		PlayerCache.htrialRecord.auto_challenge = reader.record.auto_challenge
		PlayerCache.htrialRecord.buy_auto_challenge = reader.record.buy_auto_challenge
	elseif msgId == msg_pb.MSGID_CHAT_NO_SPEAKING_RESP and reader.returncode == 0 then
		g_showTipsById(4142)
	elseif msgId == msg_pb.MSGID_MULTIPLE_GETINFO_RESP and reader.returncode == 0 then
		g_player.antKingLevel = reader.lever + 1
	end
end

function PlayerCache.initPlanlist(reader)
	g_player.planlist = {}
	for i,v in ipairs(reader.planlist) do
		local data = {}
		data.tid = v.tid
		data.val = v.val
		data.activation = v.activation
		data.rewardindex = v.rewardindex
		table.insert(g_player.planlist,data)
	end
	--dump(g_player.planlist)
end

function PlayerCache.initPlayerBaseData(reader)
	if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
		g_player.name = g_name_decode(reader.player.name)
	else
		g_player.name = reader.player.name
	end


	g_player.serverid = reader.player.serverid
	g_serverid = g_player.serverid
	g_player.risk = reader.player.risk -- 冒险值
	g_player.gold = reader.player.gold  -- 金币
	if g_is_ios_check then
	else
		g_player.brave_badge = reader.player.brave_badge + 1
	end
	g_player.id = reader.player.id
	g_player.instance = reader.player.instance
	g_player.diamond = reader.player.diamond
	g_player.fightpower = reader.player.fightpower
	g_player.maxpower = reader.player.maxpower
	g_player.exp = reader.player.exp
	g_player.lv = reader.player.lv
	g_player.worldLv = reader.player.worldlv
	g_player.vip = 0
	g_player.fast_free_count = reader.player.fast_free_count
	g_player.fast_count = reader.player.fast_count
	g_player.fast_cost = reader.player.fast_cost
	g_player.levelid = reader.player.levelid  				--//挂机章节
	print(reader.player.guidid,"reader.player.guidid==========================")
	-- g_learn_id = math.max(reader.player.guidid,1001)
	g_player.tower_process		= reader.player.tower_process --当前爬塔进度
	g_player.tower_curr_count	= reader.player.tower_curr_count --爬塔当前扫荡次数
	g_player.tower_buy_count	= reader.player.tower_buy_count--爬塔当前扫荡购买次数
	g_player.tower_recover_time	= reader.player.tower_recover_time --爬塔开始恢复时间
	
	g_player.arena_rank = reader.player.arena_rank
	g_player.arena_count = reader.player.arena_count
	g_player.arena_buy = reader.player.arena_buy
	g_player.arena_buy_cost = reader.player.arena_buy_cost
	g_player.arena_money = reader.player.arena_money
	g_player.catch_score = reader.player.catch_score
	
	g_player.accrued_catch_count = reader.player.accrued_catch_count
	g_player.buildcount = reader.player.buildcount
	g_player.faction_money = reader.player.faction_money
	g_player.normal_hunt_type	= reader.player.normal_hunt_type	--普通狩猎结果类型
	g_player.normal_hunt_id		= reader.player.normal_hunt_id		--普通狩猎结果id
	g_player.normal_hunt_count	= reader.player.normal_hunt_count	--普通狩猎次数
	g_player.normal_seize_count	= reader.player.normal_seize_count	--普通捕捉次数
	g_player.senior_hunt_type	= reader.player.senior_hunt_type	--高级狩猎结果类型
	g_player.senior_hunt_id		= reader.player.senior_hunt_id		--高级狩猎结果id
	g_player.senior_hunt_count	= reader.player.senior_hunt_count	--高级狩猎次数
	g_player.senior_seize_count	= reader.player.senior_seize_count	--高级捕捉次数
	g_player.item_bag_cost = reader.player.item_bag_cost
	g_player.hero_bag_cost = reader.player.hero_bag_cost
	g_player.friend_apply_count = reader.player.friend_apply_count
	g_player.faction_level_award = reader.player.faction_level_award  --帮会副本奖励
	g_init_servertime = reader.player.servertime
	g_init_time_go = 0
	-- if FAXINGNAME == 'moya' then
		g_init_zone_time = ((g_zone_subtime or 0) - os.difftime(g_init_servertime, os.time(os.date("!*t", g_init_servertime)))/3600) * 3600 + (os.date("*t", g_init_servertime).isdst and -1 or 0) * 3600
	-- else
	-- end
	g_player.normal_free_time = reader.player.normal_free_time + g_init_zone_time
	g_player.senior_free_time = reader.player.senior_free_time + g_init_zone_time
	g_player.boxaward_time      = reader.player.boxaward_time + g_init_zone_time
	
	g_server_time =  g_init_servertime + g_init_zone_time + g_init_time_go
	g_sub_time = g_server_time - os.time()
	g_player.open_time = reader.player.open_time
	g_player.svropenday = PlayerCache.countSvrOpenday()
	g_player.factionlevel_count = reader.player.factionlevel_count		--//帮会副本挑战剩余次数
	g_player.handbook_lv = reader.player.handbook_lv   -- 图鉴等级
	g_player.handbook_exp = reader.player.handbook_exp   --图鉴经验
	g_player.buy_gold_count = reader.player.buy_gold_count   --金币购买次数
	g_player.worship_flag = reader.player.worship_flag --膜拜标志
	g_player.open_time = reader.player.open_time--开服时间
	g_player.faction_atk = reader.player.faction_atk --帮会战已攻击次数
	g_player.boss_process = reader.player.boss_process --boss进度
	g_player.funid = reader.player.funid --funid
	g_player.chase_count = reader.player.chase_count	--//追捕火箭队次数
	g_player.chase_assisted = reader.player.chase_assisted  -- //好友协助次数
	g_player.enliven_award = reader.player.enliven_award  -- //活跃奖励领取标志
	g_player.adventure_star = reader.player.adventure_star	--//冒险星
	g_player.adventure_award = reader.player.adventure_award	--//冒险领取
	g_player.exit_faction_time = reader.player.exit_faction_time	--//冒险领取
	g_player.signinreward  = reader.player.signinreward      -- //签到
	g_player.sumsigninreward  = reader.player.sumsigninreward   -- //累计签到
	g_player.pray = reader.player.pray   --幸运星
	g_player.goldfreecount = reader.player.goldfreecount   --金币购买免费次数
	g_player.medallv = reader.player.medallv   --奖章等级
	g_player.instance_score = reader.player.instance_score   --神兽积分
	g_player.enliven = reader.player.enliven
	g_player.badge = reader.player.badge
	g_player.honor = reader.player.honor
	g_player.accrued_catch_index = reader.player.accrued_catch_index
	g_player.raffletickets = reader.player.raffletickets   --普通抽奖卷
	g_player.seniorraffletickets = reader.player.seniorraffletickets--高级抽奖券
	g_player.adventure_score = reader.player.adventure_score
	g_player.task_score = reader.player.task_score
	g_player.degenerator_count = reader.player.degenerator_count   --异次元危机次数
	g_player.degenerator_chapterid = reader.player.degenerator_chapterid--异次元危机最大id
	g_player.vipexp = reader.player.vipexp -- vip Exp
	g_player.vipLv = g_getPlayerVipLevel()
	if not g_player.lastVipLv then
		g_player.lastVipLv = g_player.vipLv
	end
	g_player.degenerator_buy = reader.player.degenerator_buy 
	g_player.free_wash = reader.player.free_wash 
	g_player.endurance = reader.player.endurance 
	g_player.champion_score = reader.player.champion_score 
	g_player.hero_exp = reader.player.hero_exp 
	g_player.recommendcount = reader.player.recommendcount
	g_player.recommendflag = reader.player.recommendflag

  	g_player.maxHeros = reader.player.hero_bag_max
  	g_player.maxItemNums = reader.player.item_bag_max

	g_player.wishscore = reader.player.wishscore
	g_player.lease_flag_data = reader.player.lease_flag_data

	g_player.hanguprestime = reader.player.hanguprestime
	g_player.task_score = reader.player.task_score
	g_player.smelt = reader.player.smelt
	g_player.recast_count = reader.player.recast_count

	g_player.fast_start_time = reader.player.fast_start_time --快速战斗buffer开始时间
	g_player.fast_duration_sec = reader.player.fast_duration_sec --快速战斗buffer持续时间
	g_player.rune_elite = reader.player.rune_elite

	g_player.title = reader.player.title  -- 称号
	g_player.modelid = reader.player.modelid   --模型id
	g_player.head_frame = reader.player.head_frame   --头像框
	g_player.configid = reader.player.configid  --角色配置id
	g_player.friend_gift = reader.player.friend_gift --友情值

	g_player.rank_award_flag = reader.player.rank_award_flag -- 竞技场宝箱
	g_player.rank_atk_count = reader.player.rank_atk_count --竞技场挑战次数
	g_player.rank_free_atk_num = reader.player.rank_free_atk_num
	g_player.war_rank_score = reader.player.war_rank_score
	g_player.guess_money = reader.player.guess_money  --冠军赛竞猜币
	g_player.reslove_score = reader.player.reslove_score  --英雄情报
	g_player.vipcardlow = reader.player.vipcardlow --小月卡 到期时间
	g_player.vipcardhigh = reader.player.vipcardhigh--大月卡 到期时间
	g_player.showvip = reader.player.showvip  --是否显示vip  0bu显示  1显示
	-- dump(reader.player.prophet_crystal)
	print("=-=-=-=-=-=-=-=-=-=-=")
	g_player.prophet_crystal = reader.player.prophet_crystal
	g_player.treasure_score  = reader.player.treasure_score 
	g_player.active_money_1 = reader.player.active_money_1 --活动货币
	g_player.active_money_2 = reader.player.active_money_2
	g_player.active_money_3 = reader.player.active_money_3
	g_player.active_money_4 = reader.player.active_money_4
	g_player.active_money_5 = reader.player.active_money_5
	g_player.active_money_6 = reader.player.active_money_6
	g_player.active_money = {
		reader.player.active_money_1,
		reader.player.active_money_2,
		reader.player.active_money_3,
		reader.player.active_money_4,
		reader.player.active_money_5,
		reader.player.active_money_6
	}
	-- dump(g_player)

	g_player.chaos_free_count = reader.player.chaos_free_count
	g_player.chaos_buy_count = reader.player.chaos_buy_count
	g_player.dimensional_score = reader.player.dimensional_score
	g_player.gender = reader.player.gender
	g_player.warreportpraise = reader.player.warreportpraise
	g_player.exta_award_levelid = reader.player.exta_award_levelid
	g_player.province = reader.player.province
	g_player.city = reader.player.city
	g_player.reset = reader.player.reset
	g_player.ready_prophet_heroid = reader.player.ready_prophet_heroid
	g_player.maxfightpower = reader.player.maxfightpower
	g_player.heroscore = reader.player.heroscore
	g_player.unrealscore = reader.player.unrealscore
	g_player.loadrewarded = reader.player.loadrewarded
	g_player.runeacquired = reader.player.runeacquired
	print('0点重置', 'reader.player.reset', reader.player.reset)
	if g_player.reset == 1 then
		PlayerCache.midnightRefresh()
	end
	if g_gm_playerlv then
		if g_gm_playerlv ~= g_player.lv then
			g_gm_playerlv = g_player.lv
			if g_manager:find('UICity') then
	            g_manager:find('UICity'):updateBtns()
	            g_manager:find('UICity'):updateAllFuncOpenState()
	        end
	        if g_manager:find('UICityActivity') then
	            g_manager:find('UICityActivity'):initTimeAct()
	            g_manager:find('UICityActivity'):drawEventsAct()
	        end

	        if g_manager:find("UIHook") then
	            g_manager:find("UIHook"):checkCanIFight()
	        end
		end
	end

	
end
function PlayerCache.countSvrOpenday()
	local svropenday = 0
	local formatTime = string.split(os.date("%d %m %Y",g_player.open_time), ' ')
	local openNighttime = g_getAppointTimestamp(0, 0, 24, tonumber(formatTime[1]), tonumber(formatTime[2]), tonumber(formatTime[3]))
	if g_now_time() < openNighttime then
		svropenday = 1
	else
		svropenday = svropenday + 1
		local fullday = math.floor((g_server_time - openNighttime) / (24 * 60 * 60))
		svropenday = svropenday + fullday
		if g_server_time - openNighttime - fullday * 24 * 60 * 60 > 0 then
			svropenday = svropenday + 1
		end
	end
	return svropenday
end
function PlayerCache.initHeadInfo( reader )
	-- local appearance = reader.appearance
	HeadCache.initData(reader)
end
function PlayerCache.checkFightPowerUp()
	print(g_player.lastfightpower,g_player.fightpower,"++++++++++++++++")
	if g_player.lastfightpower and g_player.lastfightpower < g_player.fightpower then
		-- if not g_manager:find("UIMyHero") then
			g_openDlgWithName("UIFightUp",DlgManager._tips,{g_player.lastfightpower,g_player.fightpower})
		-- end
		g_player.lastfightpower = g_player.fightpower

	else		
		g_player.lastfightpower = g_player.fightpower
	end
end

function PlayerCache.initOnLineTime(reader)
	PlayerCache.onlinetimenowTime = g_server_time
	PlayerCache.onlinetime = reader.flag.times
	PlayerCache.onlinetimeflag = reader.flag.flag
end

function PlayerCache.getOnlineTime()
	return PlayerCache.onlinetime + g_server_time - PlayerCache.onlinetimenowTime 
end

--挂机快速战斗红点
function PlayerCache.reddotFastfree()
	-- print('g_player.fast_count > 0', g_player.fast_count > 0)
	return g_player.fast_free_count == 0
end

-- 主城无限之塔
function PlayerCache.reddotTowerMain(pushtype, args)
	if PlayerCache.reddotMainTower(pushtype, args) then
		return true
	end
	if TowerPurgatoryCache.reddotPurTower() then
		return true
	end

	if ActivityCache.reddotTowerFund() then
		return true
	end
	if RaceTowerCache.setRaceRot() then
		return true
	end
end

-- 开冥王宫的塔
function PlayerCache.reddotMainTower(pushtype, args)
	if PlayerCache.reddotTowerSweep() then
		return true
	end
	if PlayerCache.reddotPlanPass(pushtype, args) then
		return true
	end
end

--挂机通关奖励红点
function PlayerCache.reddotPlanPass(pushtype, args)
	local isenter = false
	for i,v in ipairs(g_tabSrc('TAB_StageClear')) do
		if v.Type == args.tid then
			isenter = true
			if PlayerCache.reddotPalnPassindex(1, {tid = args.tid, val = v.Param, index = v.RewardIndex}) then
				return true
			end
		end
		if isenter and v.Type ~= args.tid then --遍历到其他类型，终止
			break
		end
	end
end

function PlayerCache.reddotPalnPassindex(pushtype, args)
	-- [LUA-print] -         "rewardindex" = 1
	-- [LUA-print] -         "tid"         = 1
	-- [LUA-print] -         "val"         = 12
	-- local tid, val, index = 1    5       2
	local tid, val, index = args.tid, args.val, args.index
	if g_player.planlist then
		for i,v in ipairs(g_player.planlist) do
			if v.tid == args.tid then
				if index > v.rewardindex and val <= v.val then
					return true
				end
			end
		end
	end
end 

--无限之塔扫荡
function PlayerCache.reddotTowerSweep()
	if g_player.tower_process > 0 and g_player.tower_curr_count > 0 then
		return true
	end
end

--格斗场红点
function PlayerCache.reddotArenaMain()
	if g_getVipCount(10041) - g_player.rank_free_atk_num  > 0 then --免费次数
		return true
	end
	if ArenaCache.isAtk == 1 or ArenaCache.beattacked == 1 then
        return true
    end
	for i,v in ipairs(g_tab("TAB_QualifyingReward",1,"u_TimeReward")) do --宝箱
		if g_player.rank_atk_count >= v[1] then
			if not g_isFinishByIndex(g_player.rank_award_flag, i) then
				return true
			end
		end
	end
	if ArenaHighCache.guessRed() then
		return true
	end
end

function PlayerCache.reddotCallNormal()
	if g_player.normal_free_time + g_tab('TAB_WildCatch', 1, 'FreeGive') < g_now_time() then
		return true
	end
end

function PlayerCache.reddotCallSenior()
	if g_player.senior_free_time + g_tab('TAB_WildCatch', 5, 'FreeGive') < g_now_time() then
		return true
	end
	if ItemCache.getItemCount(1003) >=10 then
		return true
	end
end

function PlayerCache.reddotCallHome()
	if PlayerCache.reddotCallNormal() then
		return true
	end
	if PlayerCache.reddotCallSenior() then
		return true
	end
	if PlayerCache.reddotCallBoxrate() then
		return true
	end
	if ActivityCache.reddotActivityidExtraCall() then
		return true
	end
end

function PlayerCache.reddotEquipMelting()
	if g_player.smelt and g_tab("TAB_GlobleValue",10022,"Value") then
		return g_player.smelt >= g_tab("TAB_GlobleValue",10022,"Value")
	end
end

function PlayerCache.reddotVideoPraise()
	if not g_player.warreportpraise then
		return false
	end
	if not g_tab("TAB_ReVideo",1,'time') then
		return false
	end
	if g_player.warreportpraise < g_tab("TAB_ReVideo",1,'time') then
		return true
	end
end

function PlayerCache.reddotCallBoxrate()
	
	if g_player.vipLv >= g_tab("TAB_GlobleValue",10112,"Value") then
		if g_player.catch_score >= g_tab("TAB_GlobleValue",359,"Value")  then
			return true
		end
	else
		local reddotalive = GameUserDefault.getString('UICall'..'_'..'Button_box'..''..'_'..g_player.id)  -- 每次上线，点进界面一次后消失
		local enters = reddotalive == '' or tonumber(string.split(reddotalive, '~')[2]) ~= g_player.entertimes
		if not enters then
			return
		end
		if g_player.catch_score >= g_tab("TAB_GlobleValue",359,"Value")  then
			return true
		end
	end
	
end

function PlayerCache.reddotMainCity()
	if g_player.lv >= g_tab('TAB_OpenShow', 20, 'u_OpenParms')[1] and PlayerCache.reddotTowerMain(1, {tid = 2}) then
		return true
	end
	if g_player.lv >= g_tab('TAB_OpenShow', 15, 'u_OpenParms')[1] and PlayerCache.reddotArenaMain() then
		return true
	end
	if g_player.lv >= g_tab('TAB_OpenShow', 24, 'u_OpenParms')[1] and ActivityCache.reddotLuckyHome() then
		return true
	end
	if g_player.lv >= g_tab('TAB_OpenShow', 14, 'u_OpenParms')[1] and ShopCache.reddotShopFree() then
		return true
	end
	if g_player.lv >= g_tab('TAB_OpenShow', 13, 'u_OpenParms')[1] and ShopCache.reddotFirstLogin() then
		return true
	end
	if g_player.lv >= g_tab('TAB_OpenShow', 16, 'u_OpenParms')[1] and PlayerCache.reddotCallHome() then
		return true
	end
	if g_player.lv >= g_tab('TAB_OpenShow', 22, 'u_OpenParms')[1] and PlayerCache.reddotEquipMelting() then
		return true
	end
	-- if g_player.lv >= g_tab('TAB_OpenShow', 18, 'u_OpenParms')[1] and HeroCache.reddotMainReseach(1, {}, 'UICity', 'Button_research', '') then
	-- 	return true
	-- end
	if g_player.lv >= g_tab('TAB_OpenShow', 23, 'u_OpenParms')[1] and HeartenCache.reddotSupportMain() then
		return true
	end
	if g_player.lv >= g_tab('TAB_OpenShow', 25, 'u_OpenParms')[1] and (ResonanceCache.reddotGirdMatrial() or ResonanceCache.reddotAct()) then
		return true
	end
	if RaceTowerCache.setRaceRot() then
		return true
	end
end

function PlayerCache.reddotMainHook()
	if PlayerCache.reddotFastfree() then
		return true
	end
	if AdventureCache.reddotRisks() then
		return true
	end
	if MissionCache.reddotHookMain() then
		return true
	end
	if PlayerCache.reddotPlanPass(1, {tid = 1}) then
		return true
	end
end

function PlayerCache.reddotHookhunter()
	if PlayerCache.htrialRecord.auto_challenge < g_tab("TAB_GlobleValue", 10337, 'Value') then
		return true
	end
	if ActivityCache.reddotHookhunterFund() then
		return true
	end
	if ActivityCache.reddotHookhunterGift() then
		return true
	end

	if ShopCache.reddothunterShop() then
		return true
	end
end

function PlayerCache.hCallShopReddot()
    -- 每周五上线红点
    local isShow = true
    local reddotalive = GameUserDefault.getString('UIHighCall'..'_'..'Button_gift'..''..'_'..g_player.id)  -- 每次上线，点进界面一次后消失
 --    local enters = reddotalive == '' or  g_player.entertimes == 1
 --    local week = os.date("%w",g_server_time)
 --    if  enters and tonumber(week) == 1  then
	--     return true
	-- end
	local enters = reddotalive == ''  
	if not enters and g_checkOneDay then
		enters = g_checkOneDay(tonumber(string.split(reddotalive, '~')[3])) 
		if enters then
			return false
		end	
	end	
	local week = os.date("%w",g_server_time)
	if enters then
		isShow = true
	end
	if  tonumber(week) ~= 1  then
	    isShow = false
	end
	
	return isShow
end


function PlayerCache.reverseReddot()
    -- 每周五上线红点
    local isShow = true
    local reddotalive = GameUserDefault.getString('UIReverse'..'_'..'Button_shop'..''..'_'..g_player.id)  -- 每次上线，点进界面一次后消失
 --   	local enters = reddotalive == '' or  g_player.entertimes == 1
 --    local week = os.date("%w",g_server_time)
 --    if  enters and tonumber(week) == 1  then
	--     return true
	-- end
	local enters = reddotalive == ''  
	if not enters and g_checkOneDay then
		enters = g_checkOneDay(tonumber(string.split(reddotalive, '~')[3])) 
		if enters then
			return false
		end	
	end	
	local week = os.date("%w",g_server_time)
	if enters then
		isShow = true
	end
	if  tonumber(week) ~= 1  then
	    isShow = false
	end

	return isShow
end

return PlayerCache