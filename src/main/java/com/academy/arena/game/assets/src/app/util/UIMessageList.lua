local UIMessageList = {}

function UIMessageList.loginAutoEnter()
	print("-掉线重连 AutoEnter---------------------",g_sdkUserId, g_sdkTokenId)
	local reader = login_pb.MSG_LOGIN_AUTOENTER_GAME_REQ()
	if device.platform == "windows" then
		reader.account =  GameUserDefault.getString("userID_"..FAXINGNAME)
		reader.passwd =  GameUserDefault.getString("userPwd_"..FAXINGNAME)
	else
		reader.account = tostring(g_sdkUserId) or ''
		reader.passwd = tostring(g_sdkUserId) or ''
	end
	reader.token = g_sdkTokenId or ''
	reader.version = g_getVersionId() or ''
	reader.channel = tostring(g_sdkChannelId) or ''
	reader.mac		= ""
	reader.platform = ""
	reader.net = ""
	reader.relogin = 1
	reader.device = ""
	reader.device_type = ""
	reader.imei = ""
	if g_is_ios_check then
		reader.uuid = "1"
	else
		reader.uuid = ""
	end
	g_auto_enter_not_request_actlist = true
	NetWorkManager.sendMsg(msg_pb.MSGID_LOGIN_AUTOENTER_GAME_REQ, reader)
end

function UIMessageList.onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_LOGIN_CKLICOFFLINE_NOTICE then
		if reader.returncode == 1007 then  --账号被登录
			g_openDlgWithName('UISureAgain'):setData(g_getStrById(3492), function()
					g_can_not_to_re_connect = true
                    g_network_reconnet = nil
                    if NetWorkManager.socket then
	                    NetWorkManager.socket:disconnect()
	                    NetWorkManager.socket = nil
	                end
     --                if sdk_UserLoginOut then
					-- 	sdk_UserLoginOut()
					-- end
					g_removeLoadingImg()
                    g_manager:cleanAll()
                    g_loadingImg = nil
                    g_offline = nil
                    g_openDlgWithName("Logo"):playAcitonHealthyEnd()
			end, nil, nil, nil, nil, nil, true, true)
		elseif reader.returncode == 1148 then  --踢人下线,封号
			g_restart()
		end
	elseif msgId == msg_pb.MSGID_NFRIEND_CONSULT_RESP and reader.returncode == 0 then
		if g_auto_fight_count then
			if reader.data.returncode == 1 then
				g_left_win = g_left_win + 1
			else
				g_right_win = g_right_win + 1
			end
			if g_auto_fight_count == 200 then
				print('我方胜场：'..g_left_win)
				print('对方胜场：'..g_right_win)
			end
			g_auto_fight_count = g_auto_fight_count + 1
		else
			local battleData = UILine:getBattleData(reader)
	        FightCache.calFightTimes(battleData, GameConst.FIGHT_TYPE_5000, battleData.def.name, g_player.name, battleData.def.name, reader.award, {})
	        FightCache.setBattleData(battleData,1,1,nil,1)
	        g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = GameConst.FIGHT_TYPE_5000,line_type = 1,reader = reader, battleData = battleData})
	    end

	elseif msgId == msg_pb.MSGID_LOGIN_AUTOENTER_GAME_RESP and reader.returncode == 0 then
		if g_network_reconnet == true then
			if not LoginCache.getLastServer() then
				return
			end
			local reader = login_pb.MSG_LOGIN_ENTER_GAME_REQ()
			reader.serverid = LoginCache.getLastServer().id
			print('-=-=-=-=-=-=LoginCache.getLastServer().id-=-=-=-=-=-="', LoginCache.getLastServer().id)
			NetWorkManager.sendMsg(msg_pb.MSGID_LOGIN_ENTER_GAME_REQ,reader)
			local reader1 = player_pb.MSG_PLAYER_ENTER_SECEN_REQ()
			if not g_sdkChannelId then
				reader1.channel = ''
			else
				reader1.channel = g_sdkChannelId..''
			end
			reader1.language = ''
			reader1.languageType = g_lang_classtype()..''
			NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_ENTER_SECEN_REQ,reader1)
		end

	elseif msgId == msg_pb.MSGID_LOGIN_ENTER_GAME_RESP and reader.returncode == 0 then
		if g_network_reconnet == true then
			g_network_reconnet = nil
			if g_can_not_to_re_connect then
				return
			end
			g_closeMoreDlgWithName("UISureAgain",10086)
			-- if g_manager:find('UILoginMain') or g_manager:find('UITheFirst') then
			-- else
			g_offlineGetUpdateResHttpInfo(function(update)
				if not g_is_ios_check and update then
					local regamefunc = function()
						g_can_not_to_re_connect = true
	                    g_network_reconnet = nil
	                    if NetWorkManager.socket then
		                    NetWorkManager.socket:disconnect()
		                    NetWorkManager.socket = nil
		                end
						g_removeLoadingImg()
	                    g_manager:cleanAll()
	                    g_loadingImg = nil
	                    g_offline = nil
	                    AudioUtils.stopMusic()
	                    g_openDlgWithName("Logo"):playAcitonHealthyEnd()
					end
					g_openDlgWithName("UISureAgain",DlgManager._tips):setData(g_getStrById(2369), regamefunc, nil, nil, nil, regamefunc, nil, true)
				else
						-- local reader = player_pb.MSG_PLAYER_ENTER_SECEN_REQ()
						-- if not g_sdkChannelId then
						-- 	reader.channel = ''
						-- else
						-- 	reader.channel = g_sdkChannelId..''
						-- end
						-- reader.language = ''
						-- reader.languageType = g_lang_classtype()..""
						-- NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_ENTER_SECEN_REQ,reader)
				end
			end)
				
			-- end
			g_removeLoadingImg()
		end

	elseif msgId == msg_pb.MSGID_CHAPTER_DEBUG_BATTLE_RESP then
		if reader.returncode == 0 then
			print("reader.data",reader.data)
			g_openDlgWithNameMore("UIFight",DlgManager._ui,{battleData = reader.data})
		end
	elseif msgId == msg_pb.MSGID_LINEUP_SAVE_RESP then  --神器更换 无尽阵型 挂机阵型
		if reader.returncode == 0 then
			-- g_showTipsById(1102)
		end	
		NetWorkManager.sendMsg(msg_pb.MSGID_LINEUP_LIST_REQ)

	elseif msgId == msg_pb.MSGID_PLAYER_PLAY_BACK_RESP then
		if g_video_collect == 1 then 
			 local fightDatas = UILine:getBattleData(reader)
	         fightDatas.battleid = g_battid_video
	    	  for i,v in ipairs(VideoCache.CollectVideoFight) do
	               if  v.battleid == fightDatas.battleid then 
	                   return
	               end
	           end
			  table.insert(VideoCache.CollectVideoFight,fightDatas)
	          g_video_collect = 0	
        else
             if  reader.returncode == 1120 then 
				    g_openDlgWithName("UIVideo",DlgManager._ui)        
				    return    
			 end
			if  reader.returncode == 0 then
					if g_isNotOpenFight  then
						return 
					end
					if g_fighttype_10002_report then
						return
					end
					g_isNotOpenFight = false
		            g_openDlgWithName("UIFight",DlgManager._ui,{battleData = reader.data}, 9999)
		            g_manager:cleanUp(DlgManager._window)
		    		g_main_home_title = g_openDlgWithName("UIMainHomeTitle")
					g_main_home = g_openDlgWithName("UIMainHome")
					g_main_chat = g_openDlgWithName("UIMainHomeChat")
			end
		end
	elseif msgId == msg_pb.MSGID_PLAYER_GETGUIDE_RESP then
		printLog(reader)
		if g_manager:find("UIFight") then
			return 
		end
		-- if reader.returncode == 0 then
			print(g_learn_id ~= reader.guide2,reader.guide2 == 0)
			g_guide_task_id = reader.guide2
			-- if 	 reader.guide2 == 0 then
				if reader.guide1 == 0 then
					g_learn_id = 1001
				else
					g_learn_id = reader.guide1	
				end
				if g_learn_id == 99999 then
					local hour = math.floor((g_server_time - g_player.boxaward_time)/3600)

					for i,v in ipairs(g_tabSrc("TAB_Vip")) do
						if v.VIPType == 30000 and v.param == g_player.vipLv and v.u_Configure[1] * 0.8 <= hour then
							g_openDlgWithName("UISureAgain"):setData(g_getStrById(152),function ( ... )
								g_openDlgWithName("UIHook",DlgManager._view)
							end)
						end
					end
				end
				if g_tab("TAB_Guide", g_learn_id, 'activity') == 1 then --等活动数据

				elseif not g_manager:find("UIGuildTask") and not g_manager:find("UIObtain") and not g_manager:findMore("UILine",1001) then
					g_checkNeedGuildTask()					
				end
			-- end
			
		-- end
	elseif msgId == msg_pb.MSGID_ZONE_BATTLE_PLAY_BACK_RESP then
	
		if  reader.returncode == 0 then
			if g_manager:find("UIChat") then
				g_manager:find("UIChat"):hide()
			end
			if g_manager:find("UIVideoShareTips") then
				g_manager:find("UIVideoShareTips"):hide()
			end
			if g_manager:find("UIMartialArtsReport") then
				-- 
				g_closeDlgWithName("UIMartialArtsReport")
			end
            g_openDlgWithName("UIFight",DlgManager._ui,{battleData = reader.data},99999)
		end
	elseif msgId == msg_pb.MSGID_CHAT_RACE_LAMP_RESP then
		if reader.returncode == 0 then
			-- g_openDlgWithName("UIBulletin",DlgManager._tips):playActions(reader.content)
			local uiRaceLamp = g_manager:find("UIBulletin")
			local str = g_tab("TAB_WorldBulletin",reader.configid,"s_PublicNotice")
			if str then
				local text = string.split(reader.content,"=")
				local strs = string.split(str,"%s")
				local s = ""
				for i,v in ipairs(text) do
					if (reader.configid == 1 or reader.configid == 2 or reader.configid == 8 or reader.configid == 9 or reader.configid == 11) and i == #text and tonumber(v) then
						if reader.configid == 1 or reader.configid == 2 then
							local heroData = g_tab("TAB_Item",tonumber(v))
							s = s..strs[i]..g_tab("TAB_Color",heroData.Quality+1,"s_Color")..strs[i+1]..heroData.s_Name
						elseif reader.configid == 8 or reader.configid == 9 then
							s = s..strs[i]..g_tab('TAB_RoleTitle', tonumber(v), 's_Name')..strs[i+1]
						elseif reader.configid == 11 then
							s = s..strs[i]..g_tab('TAB_NationalArena', tonumber(v), 's_Name')..strs[i+1]
						end
					else
						s = s..strs[i]..v
						if i == #text then
							s = s..strs[i+1]
						end
					end
					
				end
				if uiRaceLamp then
					uiRaceLamp:playActions(s)
				else
					g_openDlgWithName("UIBulletin",DlgManager._border):playActions(s)
				end
			else
				if uiRaceLamp then
					uiRaceLamp:playActions(reader.content)
				else
					g_openDlgWithName("UIBulletin",DlgManager._border):playActions(reader.content)
				end
			end
		end
	elseif msgId == msg_pb.MSGID_FACTION_ACTIVE_UPDATE_RESP then --公会活跃任务
		if reader.returncode == 0 then
			g_openTips(g_getStrById(752)..'+'..reader.num)
		end
	elseif msgId == msg_pb.MSGID_PLAYER_LOOK_HERO_RESP and reader.returncode == 0 then
        local datas = {}
        datas.LinueupLook = {}
        local linedata = {}
        if reader.lineups then
            for i,v in ipairs (reader.lineups) do
                linedata.hero = {}
                local power = 0
                for _i,_v in ipairs(v.hero) do
                    power = power + _v.fight
                    table.insert( linedata.hero, HeroCache.copyReaderData(_v) )
                end
                linedata.reliefer   = {}
                if v.reliefer and v.reliefer.configid > 0 then
                    power = power + v.reliefer.fight
                    linedata.reliefer = HeroCache.copyReaderData(v.reliefer)
                end
                linedata.exclusives =  {}
                if v.exclusives then
                    for _i,_v in ipairs(v.exclusives) do
                        local trick = {}
                        trick.id = _v.id
                        trick.configid = _v.configid
                        trick.heroid = _v.heroid
                        trick.level = _v.level
                        trick.grade = _v.grade
                        table.insert(linedata.exclusives, trick)
                    end
                end
                linedata.stand = {}
                if v.stand then
                    for _i,_v in ipairs(v.stand) do
                        local data = {}
                        data.heroid    = _v.heroid     
                        data.config    = _v.config  
                        data.grade     = _v.grade   
                        data.rushcount = _v.rushcount
                        data.attribute = {}  
                        for k, m in ipairs(_v.attrs) do
                            local tempData = {}
                            tempData[1]    = m.key
                            tempData[2]    = m.value
                            table.insert(data.attribute, tempData)
                        end
                        table.insert(linedata.stand, data)
                    end
                end
                linedata.totem = {}
				if v.totem then
					for _i,_v in ipairs(v.totem) do
						local data = {}
						data.configid = _v.configid
						data.lv = _v.lv
						data.grade = _v.grade
						data.heroid = _v.heroid
						table.insert( linedata.totem, data )
					end
				end
				linedata.tricklist = {}
	        	if v.tricklist then
		        	for _i,_v in ipairs(v.tricklist) do
		        		local trick = {}
		        		trick.profession = _v.profession
		        		trick.pos = _v.pos
		        		trick.lv = _v.lv
		        		trick.skilltype = _v.skilltype
		        		trick.resetcount = _v.resetcount
		        		linedata.tricklist[trick.profession] = linedata.tricklist[trick.profession] or {}
						table.insert( linedata.tricklist[trick.profession], trick )
		        	end
		        end
		        linedata.hallows	=  {}
				if v.hallows then
		        	for _i,_v in ipairs(v.hallows) do
		        		local trick = {}
		        		trick.configid = _v.configid
		        		trick.exp = _v.exp
		        		trick.lv = _v.lv
		        		trick.advlv = _v.advlv
		        		trick.starlv = _v.starlv
		        		trick.strenglv = _v.strenglv
						table.insert( linedata.hallows, trick )
		        	end
		        end	
		        linedata.orbment = {}
		        if v.orbment then
					for _i,_v in ipairs(v.orbment) do
						local data = {}
						data.configid = _v.configid
						data.star = _v.star
						data.grid = _v.grid
						data.heroids = _v.heroids
						data.gem_lv = _v.gem_lv
						data.skill_lv = _v.skill_lv
						table.insert(linedata.orbment, data)
					end
		        end
                linedata.item       =  {}   
                if v.item then
                    for _i,_v in ipairs(v.item) do
                        table.insert( linedata.item, ItemCache.newReaderData(_v))
                    end
                end
                datas.LinueupLook[v.linetype] = linedata
            end
        end
        local selectHeroData = linedata.hero[1]
        if not selectHeroData then
            selectHeroData = linedata.reliefer
        end
        if not selectHeroData then
            printLog("暂无英雄信息")
            return
        end
        g_openDlgWithName("UISpaceHeroMessage",DlgManager._border,{heroData = selectHeroData,linedata = linedata,item = linedata.item,totem = linedata.totem,tricklist = linedata.tricklist, exclusive = linedata.exclusives, hallows = linedata.hallows,stand = linedata.stand})
	elseif (msgId == msg_pb.MSGID_PLAYER_LOOK_EX_RESP or msgId == msg_pb.MSGID_PLAYER_LOOK_ROUGH_RESP) and reader.returncode == 0 then
		local datas = {}
		datas.serverid = reader.serverid
		local instance = reader.instance
		if instance == "" then
			instance = reader.ser_instance
		end
		datas.instance = instance
		datas.ser_name = reader.ser_name
		datas.ser_instance =  reader.ser_instance
		datas.ser_name	=  reader.ser_name	
		datas.server_title	=  reader.ser_title	
		datas.playerid 	=  reader.playerid 	
		datas.name		=  reader.name		
		datas.lv			=  reader.lv			
		datas.viplv		=  reader.viplv		
		datas.headid	=  reader.configid	
		datas.frameid	=  reader.headframe	
		datas.factionid	=  reader.factionid	
		datas.factionname =  reader.factionname	
		datas.modelid	=  reader.modelid		
		datas.titleid	=  reader.titleid		
		datas.arenascore	=  reader.arenascore	
		datas.pos		=  reader.pos			
		datas.toprank	=  reader.toprank	
		datas.power    =  reader.power	
		datas.tricklist = {}
    	if reader.tricklist then
        	for i,v in ipairs(reader.tricklist) do
        		local trick = {}
        		trick.profession = v.profession
        		trick.pos = v.pos
        		trick.lv = v.lv
        		trick.skilltype = v.skilltype
        		trick.resetcount = v.resetcount
        		datas.tricklist[trick.profession] = datas.tricklist[trick.profession] or {}
				table.insert( datas.tricklist[trick.profession], trick )
        	end
        end
        datas.LinueupLook = {}
        if reader.lineups then
        	for i,v in ipairs (reader.lineups) do
        		-- datas.LinueupLook[v.linetype] = {}
        		local linedata = {}
        		linedata.power =  v.fightpower
				linedata.linetype	=  v.linetype	
				linedata.artifactblessreopen = {}
				linedata.artifactblessreopen.bless_lv = v.artifactblessreopen.bless_lv
				linedata.artifactblessreopen.reopen_lv = v.artifactblessreopen.reopen_lv
				linedata.artifactblessreopen.create_time = v.artifactblessreopen.create_time
				linedata.artifact	=  {}
				if v.artifact then
					linedata.artifact.configid	= v.artifact.configid	
					linedata.artifact.exp		= v.artifact.exp				
					linedata.artifact.lv	    = v.artifact.lv			
					linedata.artifact.skilllv	= v.artifact.skilllv			
					linedata.artifact.refinelv	= v.artifact.refinelv	
					linedata.artifact.sealcount	= v.artifact.sealcount	
					linedata.artifact.skinid		= v.artifact.skinid		
				end
				linedata.hearten	=  {}
				if v.hearten then
					linedata.hearten.configid	   = v.hearten.configid	
					linedata.hearten.exp		   = v.hearten.exp				
					linedata.hearten.lv			   = v.hearten.lv			
					linedata.hearten.skilllv	   = v.hearten.skilllv			
					linedata.hearten.refinelv	   = v.hearten.refinelv	
					linedata.hearten.sealcount	   = v.hearten.sealcount	
					linedata.hearten.achivesprite  = v.hearten.achivesprite		
				end
				linedata.vehicle	=  {}
				if v.vehicle then
					linedata.vehicle.id            = v.vehicle.id          
					linedata.vehicle.playerid      = v.vehicle.playerid    	
					linedata.vehicle.streng_level  = v.vehicle.streng_level
					linedata.vehicle.reform_level  = v.vehicle.reform_level	
					linedata.vehicle.reform_luck   = v.vehicle.reform_luck 
					linedata.vehicle.create_time   = v.vehicle.create_time 
					linedata.vehicle.update_time   = v.vehicle.update_time 	
				end	
				linedata.hero = {}
				local power = 0
				for _i,_v in ipairs(v.hero) do
					power = power + _v.fight
					table.insert( linedata.hero, HeroCache.copyReaderData(_v) )
				end
				linedata.reliefer	= {}
				if v.reliefer and v.reliefer.configid > 0 then
					power = power + v.reliefer.fight
					linedata.reliefer = HeroCache.copyReaderData(v.reliefer)
				end
				-- linedata.power = power
				linedata.totem = {}
				if v.totem then
					for _i,_v in ipairs(v.totem) do
						local data = {}
						data.configid = _v.configid
						data.lv = _v.lv
						data.grade = _v.grade
						data.heroid = _v.heroid
						table.insert( linedata.totem, data )
					end
				end
				linedata.dueldisk = {}
	            if v.dueldisk then
	                linedata.dueldisk.lv = v.dueldisk.lv
	                linedata.dueldisk.breaklv = v.dueldisk.breaklv
	                linedata.dueldisk.hole = {}
	                for i = 1, 4 do
	                    local info = v.dueldisk.hole[i] or 0
	                    table.insert(linedata.dueldisk.hole, info)
	                end
	            end
				linedata.hallows	=  {}
				if v.hallows then
		        	for _i,_v in ipairs(v.hallows) do
		        		local trick = {}
		        		trick.configid = _v.configid
		        		trick.exp = _v.exp
		        		trick.lv = _v.lv
		        		trick.advlv = _v.advlv
		        		trick.starlv = _v.starlv
		        		trick.strenglv = _v.strenglv
						table.insert( linedata.hallows, trick )
		        	end
		        end	
				linedata.exclusives =  {}
				if v.exclusives then
					for _i,_v in ipairs(v.exclusives) do
						local trick = {}
						trick.id = _v.id
						trick.configid = _v.configid
						trick.heroid = _v.heroid
						trick.level = _v.level
						trick.grade = _v.grade
						table.insert(linedata.exclusives, trick)
					end
				end
				linedata.stand = {}
				if v.stand then
					for _i,_v in ipairs(v.stand) do
						local data = {}
		        		data.heroid    = _v.heroid     
					    data.config    = _v.config  
					    data.grade     = _v.grade   
					    data.rushcount = _v.rushcount
					    data.attribute = {}  
					    for k, m in ipairs(_v.attrs) do
					        local tempData = {}
					        tempData[1]    = m.key
					        tempData[2]    = m.value
					        table.insert(data.attribute, tempData)
					    end
					    table.insert(linedata.stand, data)
		        	end
				end
				linedata.item		=  {}	
				if v.item then
					for _i,_v in ipairs(v.item) do
						table.insert( linedata.item, ItemCache.newReaderData(_v))
					end
				end
				datas.LinueupLook[v.linetype] = linedata
        	end
        end
	    g_openDlgWithName("UIChatAdd",DlgManager._border,{data = datas,isMangLine = true})
	elseif msgId == msg_pb.MSGID_PLAYER_LOOK_RESP then
		if  reader.returncode == 0 then
			printLog(reader.dueldisk)
			local datas = {}
			datas.playerid = reader.playerid
			datas.name = reader.name
			datas.lv = reader.lv
			datas.viplv = reader.viplv
			datas.headid = reader.configid
			datas.frameid = reader.headframe
			datas.modelid = reader.modelid
			datas.titleid = reader.titleid
			datas.power = reader.fightpower
			datas.linetype = reader.linetype
			datas.instance = reader.instance
			datas.factionid = reader.factionid
			datas.toprank = reader.toprank
			datas.serverid = reader.serverid
			datas.server_title = reader.server_title
			if datas.factionid ~= 0 then
				datas.factionname = reader.factionname
			end
			datas.hero = {}
			for i,v in ipairs(reader.hero) do
				table.insert( datas.hero, HeroCache.copyReaderData(v) )
			end
			if reader.reliefer and reader.reliefer.configid > 0 then
				datas.reliefer = HeroCache.copyReaderData(reader.reliefer)
			end
        	datas.tricklist = {}
        	if reader.tricklist then
	        	for i,v in ipairs(reader.tricklist) do
	        		local trick = {}
	        		trick.profession = v.profession
	        		trick.pos = v.pos
	        		trick.lv = v.lv
	        		trick.skilltype = v.skilltype
	        		trick.resetcount = v.resetcount
	        		datas.tricklist[trick.profession] = datas.tricklist[trick.profession] or {}
					table.insert( datas.tricklist[trick.profession], trick )
	        	end
	        end
	        datas.hallows = {}
        	if reader.hallows then
	        	for i,v in ipairs(reader.hallows) do
	        		local trick = {}
	        		trick.configid = v.configid
	        		trick.exp = v.exp
	        		trick.lv = v.lv
	        		trick.advlv = v.advlv
	        		trick.starlv = v.starlv
	        		trick.strenglv = v.strenglv
					table.insert( datas.hallows, trick )
	        	end
	        end
	        datas.exclusives = {}
	        if reader.exclusives then
	        	for i,v in ipairs(reader.exclusives) do
	        		local trick = {}
	        		trick.id = v.id
	        		trick.configid = v.configid
	        		trick.heroid = v.heroid
	        		trick.level = v.level
	        		trick.grade = v.grade
	        		table.insert(datas.exclusives, trick)
	        	end
	        end
			datas.item = {}
			if reader.item then
				for i,v in ipairs(reader.item) do
					-- local data = {}
					-- local data = {}
					-- data.id				= v.id			
					-- data.configid		= v.configid	
					-- data.count			= v.count		
					-- data.heroid			= v.heroid		
					-- data.prop			= {}
					-- if v.score then
					-- 	data.score = v.score
					-- end
					-- for k,m in ipairs(v.prop) do
					-- 	local tempData = {}
					-- 	tempData.id = m.id
					-- 	tempData.value = m.value
					-- 	table.insert(data.prop,tempData)
					-- end
					-- data.skill			= {}
					-- for k,m in ipairs(v.skill) do
					-- 	table.insert(data.skill,m)
					-- end
					-- data.ready_prop		= {}
					-- for k,m in ipairs(v.ready_prop) do
					-- 	local tempData = {}
					-- 	tempData.id = m.id
					-- 	tempData.value = m.value
					-- 	table.insert(data.ready_prop,tempData)
					-- end
					-- data.ready_skill	= {}
					-- for k,m in ipairs(v.ready_skill) do
					-- 	table.insert(data.ready_skill,m)
					-- end
					table.insert( datas.item, ItemCache.newReaderData(v) )
				end
			end
			datas.totem = {}
			if reader.totem then
				for i,v in ipairs(reader.totem) do
					local data = {}
					data.configid = v.configid
					data.lv = v.lv
					data.grade = v.grade
					data.heroid = v.heroid
					table.insert( datas.totem, data )
				end
			end
			-- vehicle {
			--     reform_level: 10
			--     playerid: 1048894
			--     reform_luck: 0
			--     streng_level: 100
			-- }
			datas.vehicle = {}
			if reader.vehicle then
				datas.vehicle.reform_level = reader.vehicle.reform_level
				datas.vehicle.playerid = reader.vehicle.playerid
				datas.vehicle.reform_luck = reader.vehicle.reform_luck
				datas.vehicle.streng_level = reader.vehicle.streng_level
			end
			-- datas.line = {}
			-- datas.line.index = reader.lineup.index
			-- datas.line.lineuptype = reader.lineuptype
			-- datas.line.formationid = reader.lineup.formationid
			-- datas.line.weaponid = reader.lineup.weaponid
			-- datas.line.heroid = {}
			-- for k,m in ipairs(reader.lineup.heroid) do
			-- 	table.insert(datas.line.heroid,m)
			-- end
			datas.artifact = {}
			if reader.artifact and reader.artifact.configid and reader.artifact.configid ~= 0 then
				datas.artifact.configid  = reader.artifact.configid --配置id
				datas.artifact.exp       = reader.artifact.exp      --经验
				datas.artifact.lv        = reader.artifact.lv 		--等级
				datas.artifact.skilllv   = reader.artifact.skilllv 	--技能等级
				datas.artifact.refinelv  = reader.artifact.refinelv --静炼等级
				datas.artifact.sealcount = reader.artifact.sealcount --封印数量
				datas.artifact.skinid    = reader.artifact.skinid
			end
			datas.hearten = {}
			if reader.hearten and reader.hearten.configid and reader.hearten.configid ~= 0 then
				datas.hearten.configid  	 = reader.hearten.configid  	
				datas.hearten.exp			 = reader.hearten.exp			
				datas.hearten.lv			 = reader.hearten.lv			
				datas.hearten.skilllv		 = reader.hearten.skilllv		
				datas.hearten.refinelv	     = reader.hearten.refinelv	
				datas.hearten.sealcount	     = reader.hearten.sealcount	
				datas.hearten.achivesprite   = reader.hearten.achivesprite 
			end
			datas.dueldisk = {}
            if reader.dueldisk then
                datas.dueldisk.lv = reader.dueldisk.lv
                datas.dueldisk.breaklv = reader.dueldisk.breaklv
                datas.dueldisk.hole = {}
                for i = 1, 4 do
                    local v = reader.dueldisk.hole[i] or 0
                    table.insert(datas.dueldisk.hole, v)
                end
            end
            if reader.attendant then
                data.attendant.configid = reader.attendant.configid
                data.attendant.grade = reader.attendant.grade
                data.attendant.rank = reader.attendant.rank
                if reader.attendant.gezhi then
                    data.attendant.gezhi = {}
                    for k, m in pairs(reader.attendant.gezhi) do
                        if m then
                            local gezhi = {}
                            gezhi.gzindex = m.gzindex
                            gezhi.property = m.property
                            gezhi.value = m.value
                            gezhi.pinzhi = m.pinzhi
                            table.insert(data.attendant.gezhi, gezhi)
                        end
                    end
                end
        
                if reader.attendant.later then
                    data.attendant.later = {}
                    for k, m in pairs(reader.attendant.later) do
                        if m then
                            local later = {}
                            later.gzindex = m.gzindex
                            later.property = m.property
                            later.value = m.value
                            later.pinzhi = m.pinzhi
                            table.insert(data.attendant.later, later)
                        end
                    end
                end
            end
            g_openDlgWithName("UIChatAdd",DlgManager._border,{data = datas})
		end
	elseif msgId == msg_pb.MSGID_RECHARGE_BUY_RESP then
		printLog(reader)
		if reader.returncode == 0 then
			g_award(reader)	
		end
	elseif msgId == msg_pb.MSGID_PLAYER_GETGUIDIDREWARD_RESP then
		printLog(reader)
		if reader.returncode == 0 then
			dump(g_learn_id)
			g_checkNeedGuildTask()
		end
	elseif msgId == msg_pb.MSGID_NFRIEND_APPLY_RESP then
		if reader.returncode == 0 then
			g_showTipsById(808)
			g_player.friend_apply_count = g_player.friend_apply_count+ 1

		end	
	elseif msgId == msg_pb.MSGID_ACTIVITY_GETCDK_RESP then--cdk
		if reader.returncode == 0 then
			g_award(reader)
		end	
	elseif msgId == msg_pb.MSGID_PLAYER_NOTICE_RESP then
		if reader.returncode == 0 then
			if FAXINGNAME ~= 'moya' and not string.find(FAXINGNAME,"moya") and FAXINGNAME ~= "obt" then
				g_showListTips(reader.notice)
			end
		end
	elseif msgId == msg_pb.MSGID_ACTIVITY_SUMMONBOX_RESP then
		if reader.returncode == 0 then
			g_award(reader)
		end	
	elseif msgId == msg_pb.MSGID_TEAM_FIGHTLOG_RESP then
		if TeamCache.myTeamInfo.signup and TeamCache.myTeamInfo.signup == 1 and TeamCache.myTeamInfo.member then
			for i,v in ipairs(TeamCache.myTeamInfo.member) do
				if v.actor.playerid == g_player.id then
					v.beating = 1
				end
			end
		end
	elseif msgId == msg_pb.MSGID_COMPET_ADVENTURE_AWARD_RESP then
		if reader.returncode == 0 then
			g_award(reader)
		end
	elseif msgId == msg_pb.MSGID_PLAYER_LOAD_AWARD_RESP then
		if reader.returncode == 0 then
			g_award(reader)
		end
	elseif msgId == msg_pb.MSGID_CHAPTER_CHALLENGE_RESP and reader.returncode == 0 then
		g_hook_req_level = reader.req_level
	elseif msgId == msg_pb.MSGID_ACTIVITY_PAYMENT_CHANNELWARD_RESP and reader.returncode == 0 then
		g_award(reader)
	elseif msgId == msg_pb.MSGID_ITEM_AUTO_COMPOSE_FRAGMENT_RESP then
		if reader.returncode == 0 then
			g_award(reader)
		end	
	end
end

return UIMessageList