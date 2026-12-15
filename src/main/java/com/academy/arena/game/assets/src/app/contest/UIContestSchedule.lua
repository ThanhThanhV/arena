local UIContestSchedule = class("UIContestSchedule",UIBase)

function UIContestSchedule:onInit()
	self.csbPath = "res/ccs/UIContestSchedule.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.nowStateData = self._args.nowStateData
	self.ListView_list = g_seekWidgetByName(self._root,"ListView_list")
	self.Panel_stae_1 = g_seekWidgetByName(self._root,"Panel_stae_1")
	self.Panel_stae_2 = g_seekWidgetByName(self._root,"Panel_stae_2")
	self.Panel_stae_3 = g_seekWidgetByName(self._root,"Panel_stae_3")
	self:drawList()
end

function UIContestSchedule:drawList( ... )
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_137.png",self)
	local time = g_server_time
	local week = tonumber(os.date("%w",time))
	if week == 0 then
		week = 7
	end
	local isShowNext = false
	if week >= 5 then
		isShowNext = true
	end
	local nowStateData = {}
	local second = tonumber(os.date("%S",time))
    local hour = tonumber(os.date("%H",time))
    local minute = tonumber(os.date("%M",time))
    dump(os.date("*t",time))
    local nowSecond = second + hour*60*60 + minute*60 + (week-1)*24*60*60

	local nowWeekbeginTime = time - nowSecond 
	local begindata = os.date("*t",nowWeekbeginTime)
	
    local datas = g_tabSrc("TAB_UnrealDistance")
    table.sort( datas, function(a,b)
    	return a.Sort < b.Sort
    end)
    local leaves = 0
    local Panel_staes = {}
	for i,v in ipairs(datas) do
		local StartTime = v.StartTime
		local week = math.floor(StartTime/10000) - 1
		if v.id == 1 then
			week = week + 7
		end
		local h = math.floor(StartTime/100) %100
		local m = StartTime%100
		local nowStartS = week*24*60*60 + h*60*60 + m*60
		local nextStartS = 0
		if v.id == 1 then
			local sweek = math.floor(datas[1].StartTime/10000) - 1
			local sh = math.floor(datas[1].StartTime/100) %100
			local sm = datas[1].StartTime%100
			nextStartS = sweek*24*60*60 + sh*60*60 + sm*60
		elseif v.id~=6 then
			local sweek = math.floor(datas[i+1].StartTime/10000) - 1
			local sh = math.floor(datas[i+1].StartTime/100) %100
			local sm = datas[i+1].StartTime%100
			nextStartS = sweek*24*60*60 + sh*60*60 + sm*60
		else
			nextStartS = 7*24*60*60
		end
		if v.id == 1 and nowSecond<= nowStartS - 7*24*60*60 then
			local Panel_stae = self.Panel_stae_1:clone()
			Panel_stae.data = v
			Panel_stae.nowStartS = nowStartS
			Panel_stae.nextStartS = nextStartS
			table.insert(Panel_staes,Panel_stae)
			self.ListView_list:pushBackCustomItem(Panel_stae)
			Panel_stae.state = 1

		elseif nowSecond<= nowStartS then
			local Panel_stae = self.Panel_stae_1:clone()
			Panel_stae.data = v
			Panel_stae.nowStartS = nowStartS
			Panel_stae.nextStartS = nextStartS
			table.insert(Panel_staes,Panel_stae)
			Panel_stae.state = 1
			self.ListView_list:pushBackCustomItem(Panel_stae)
		elseif nowSecond >= nowStartS and nowSecond <= nextStartS and v.id == 6 and ContestCache.info.state == 1 then
			local Panel_stae = self.Panel_stae_3:clone()
			Panel_stae.state = 3
			if ContestCache.info.opp_serverid == 0 and v.id >= 4 then
				Panel_stae = self.Panel_stae_1:clone()
				Panel_stae.state = 1
			end
			Panel_stae.data = v
			Panel_stae.nowStartS = nowStartS
			Panel_stae.nextStartS = nextStartS
			table.insert(Panel_staes,Panel_stae)
			self.ListView_list:pushBackCustomItem(Panel_stae)
		elseif nowSecond >= nowStartS and nowSecond <= nextStartS then
			local Panel_stae = self.Panel_stae_2:clone()
			Panel_stae.state = 2
			if ContestCache.info.opp_serverid == 0 and self.nowStateData.id >= 4 then
				Panel_stae = self.Panel_stae_1:clone()
				Panel_stae.state = 1
			end
			Panel_stae.data = v
			Panel_stae.nowStartS = nowStartS
			Panel_stae.nextStartS = nextStartS
			table.insert(Panel_staes,Panel_stae)
			self.ListView_list:pushBackCustomItem(Panel_stae)
			
		else
			local Panel_stae = self.Panel_stae_3:clone()
			Panel_stae.state = 3
			if ContestCache.info.opp_serverid == 0 and self.nowStateData.id >= 4 then
				Panel_stae = self.Panel_stae_1:clone()
				Panel_stae.state = 1
			end
			Panel_stae.nowStartS = nowStartS
			Panel_stae.nextStartS = nextStartS
			Panel_stae.data = v
			table.insert(Panel_staes,Panel_stae)
			self.ListView_list:pushBackCustomItem(Panel_stae)
		end

		print(nowSecond ,nowStartS , nowSecond ,nextStartS,v.id,ContestCache.info.state) 
	end
	self.Panel_staes = Panel_staes 
	for i,v in ipairs(Panel_staes) do
		print("=============",v.state)
		local data = v.data

		local StartTime = data.StartTime
		local week = math.floor(StartTime/10000) - 1
		local h = math.floor(StartTime/100) %100
		local m = StartTime%100	

		local Text_time = g_seekWidgetByName(v,"Text_time")
		local Text_date = g_seekWidgetByName(v,"Text_date")
		Text_time:setString(string.format("%02d:%02d",h,m))
		local begindata = os.date("*t",nowWeekbeginTime + v.nowStartS)
		if ContestCache.info.opp_serverid == 0 and self.nowStateData.id >= 4 then
			begindata = os.date("*t",nowWeekbeginTime +v.nowStartS + 7*24*3600)
		end
		if FAXINGNAME == "obt" then
			Text_date:setString(string.format( g_getStrById(1042) .." %s "..g_getStrById(1041).." %s ",begindata.day,begindata.month))
		else
			Text_date:setString(string.format("%s".. g_getStrById(1041) .."%s"..g_getStrById(1042),begindata.month,begindata.day))
		end
		if FAXINGNAME == "obt" then
			Text_date:setString(string.format( g_getStrById(1042) .." %s "..g_getStrById(1041).." %s ",begindata.day,begindata.month))
		elseif FAXINGNAME == "moya" or string.find(FAXINGNAME,"moya") then
			Text_date:setString(string.format(" %02d ".."/".." %02d ", begindata.month,begindata.day))
		else
			Text_date:setString(string.format("%s".. g_getStrById(1041) .."%s"..g_getStrById(1042),begindata.month,begindata.day))
		end
		local Text_stae = g_seekWidgetByName(v,"Text_stae")
		local Text_stae_1 = g_seekWidgetByName(v,"Text_stae_1")
		local Text_server = g_seekWidgetByName(v,"Text_server")
		local Text_surplus = g_seekWidgetByName(v,"Text_surplus")
		local Text_tip = g_seekWidgetByName(v,"Text_tip")
		if Text_stae_1 then
			Text_stae_1:hide()
		end
		if Text_server then
			Text_server:hide()
		end
		--  -- 未到
		-- s_ProgressText1 -- 正在
		-- u_EndText1 -- 已经结束

		if v.state == 1 then
			Text_stae:setString(data.s_StartTText)
		elseif v.state == 2 then
			Text_stae:setString(data.s_ProgressText1)
			Text_tip:hide()
			if data.id == 1 then
				Text_surplus:setString(g_getStrById(2490))
			elseif data.id == 2 then
				Text_surplus:setString(string.format(g_getStrById(2493),self:getLeaveTimeH(v.nextStartS - nowSecond)))
				Text_tip:show()
				Text_tip:setString(g_getStrById(2657))
			elseif data.id == 3 then
				Text_surplus:setString(string.format(g_getStrById(2495),self:getLeaveTimeH(v.nextStartS - nowSecond)))
			elseif data.id == 4 then
				Text_surplus:setString(string.format(g_getStrById(2498),self:getLeaveTimeH(v.nextStartS - nowSecond)))
				Text_tip:show()
			elseif data.id == 5 then
				Text_surplus:setString(string.format(g_getStrById(2500),self:getLeaveTimeH(v.nextStartS - nowSecond)))
			elseif data.id == 6 then
				Text_surplus:setString(string.format(g_getStrById(2503),self:getLeaveTimeH(nowSecond - v.nowStartS)))
			end
		elseif v.state == 3 then
			if ContestCache.info.enrolled == 1 then
				Text_stae:setString(data.u_EndText1[2])
			else
				Text_stae:setString(data.u_EndText1[1])
			end
			if data.id == 3 and ContestCache.info.opp_serverid and ContestCache.info.opp_serverid ~= 0 then
				Text_stae:hide()
				Text_stae_1:show()
				Text_server:show()
				if ContestCache.info.enrolled == 1 then
					Text_stae_1:setString(data.u_EndText1[2])
				else
					Text_stae_1:setString(data.u_EndText1[1])
				end
				if ContestCache.info.opp_servernick and ContestCache.info.opp_servernick ~= '' then
					Text_server:setString("["..ContestCache.info.opp_servernick .."]")
				else
					Text_server:setString("["..ContestCache.info.opp_serverid .. g_getStrById(58).."]")
				end
			elseif data.id == 4 then
				Text_stae:hide()
				Text_stae_1:show()
				local num = ContestCache.info.mynum
				-- for i,v in ipairs(ContestCache.info.self_way_num) do
				-- 	num = num + v
				-- end
				Text_stae_1:setString(data.u_EndText1[1])
				Text_server:show()
				Text_server:setString(string.format(data.s_EndText2,num))
			elseif data.id == 1 then
				Text_stae:setString(g_tab("TAB_UnrealDistance",1,"s_StartTText"))
			elseif data.id == 6 then
				if ContestCache.info.opp_serverid and ContestCache.info.opp_serverid ~= 0 then
					Text_stae:hide()
					Text_stae_1:show()
					Text_stae_1:setString(data.u_EndText1[1])
					local myLoseCamp = 0
					for i=1,3 do
						if  not ContestCache.info.self_way_num[i] or ContestCache.info.self_way_num[i] == 0 then
							myLoseCamp = myLoseCamp + 1
						end
					end
					
					local defLoseCamp = 0
					for i=1,3 do
						if not ContestCache.info.opp_way_num[i] or ContestCache.info.opp_way_num[i] == 0 then
							defLoseCamp = defLoseCamp + 1
						end
					end
					Text_server:show()
					
					if myLoseCamp > defLoseCamp then -- 对面赢
 						Text_server:setString("[".. ContestCache.info.opp_serverid..g_getStrById(58).."]"..g_getStrById(2627))
					elseif myLoseCamp == defLoseCamp then -- 平
						Text_server:setString(g_getStrById(2629))
					else
						Text_server:setString("[".. g_serverid..g_getStrById(58).."]"..g_getStrById(2628))
					end

				end
			end
			

		end

	end
end

function UIContestSchedule:update( ... )
	local time = g_server_time
	local week = tonumber(os.date("%w",time))
	if week == 0 then
		week = 7
	end

	local nowStateData = {}
	local second = tonumber(os.date("%S",time))
    local hour = tonumber(os.date("%H",time))
    local minute = tonumber(os.date("%M",time))

    local nowSecond = second + hour*60*60 + minute*60 + (week-1)*24*60*60

	for i,v in ipairs(self.Panel_staes) do
		local data = v.data
		local Text_surplus = g_seekWidgetByName(v,"Text_surplus")
		if v.state == 2 then
			if data.id == 1 then
				Text_surplus:setString(g_getStrById(2490))
			elseif data.id == 2 then
				Text_surplus:setString(string.format(g_getStrById(2493),self:getLeaveTimeH(v.nextStartS - nowSecond)))
			elseif data.id == 3 then
				Text_surplus:setString(string.format(g_getStrById(2495),self:getLeaveTimeH(v.nextStartS - nowSecond)))
			elseif data.id == 4 then
				Text_surplus:setString(string.format(g_getStrById(2498),self:getLeaveTimeH(v.nextStartS - nowSecond)))
			elseif data.id == 5 then
				Text_surplus:setString(string.format(g_getStrById(2500),self:getLeaveTimeH(v.nextStartS - nowSecond)))
			elseif data.id == 6 then
				Text_surplus:setString(string.format(g_getStrById(2503),self:getLeaveTimeH(nowSecond - v.nowStartS)))
			end
		end
	end
end


function UIContestSchedule:getLeaveTimeH(leaveSecond)

	local newHour = math.floor(leaveSecond/3600)
	local day = math.floor(newHour/24)
	newHour = newHour - day*24
	local newMin = math.floor(leaveSecond%3600/60)
	local newSecond = leaveSecond%60
	local newMin = math.floor(leaveSecond%3600/60)
	local newSecond = leaveSecond%60

	if leaveSecond < 0 then
		newHour = 0
		newMin = 0
		newSecond = 0
	end

	return string.format("%02d:%02d:%02d",newHour,newMin,newSecond)
end


return UIContestSchedule