local UIHeroRaceVideo = class("UIHeroRaceVideo",UIBase)

function UIHeroRaceVideo:onInit()
	self.csbPath = "res/ccs/UIHeroRaceVideo.csb"
	self:createNode()
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_120.png",self)
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))

	self.Image_no_list = g_seekWidgetByName(self._root,"Image_no_list")
	self.ListView_list = g_seekWidgetByName(self._root,"ListView_list")
	self.Panel_video_win = g_seekWidgetByName(self._root,"Panel_video_win")
	NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_WARRECORD_REQ)

	NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_FIGHTLOG_REQ)

	if TeamCache.myTeamInfo.signup and TeamCache.myTeamInfo.signup == 1 and TeamCache.myTeamInfo.member then
		for i,v in ipairs(TeamCache.myTeamInfo.member) do
			if v.actor.playerid == g_player.id then
				v.beating = 0
			end
		end
	end
end

function UIHeroRaceVideo:updateDraw(reader)
	if #reader.fightlog == 0 then
		self.Image_no_list:show()
	else
		self.Image_no_list:hide()
	end
	local datas = {}
	for i,v in ipairs(reader.fightlog) do
		datas[v.group] = datas[v.group] or {}
		datas[v.group][v.teamid] = datas[v.group][v.teamid] or {}
		table.insert(datas[v.group][v.teamid],v)
	end

	local newDatas = {}
	for k,group in pairs(datas) do
		for teamid,v in pairs(group) do
			local data = {}
			data.group = group
			data.fightdata = v
			data.teamid = teamid
			table.insert(newDatas,data)
		end
	end

	table.sort( newDatas, function (a,b)
		return a.fightdata[1].create_time > b.fightdata[1].create_time
	end)
	local args = {
	    parentUI = self, -- 父节点
	    listView = self.ListView_list, -- 列表
	    num = 1, --每行多少列
	    datas = newDatas, --所有数据
	    item = self.Panel_video_win, -- 需要多次创建的控件
	    updateFunc = handler(self,self.updateTeam), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    maxNum = #newDatas, --最大数据  应该跟datas 长度 一样
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = 3 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args)


	self.fightlog = reader.fightlog
end

function UIHeroRaceVideo:openData(sender)
	-- body
	g_openDlgWithName("UIHeroRaceVideoList",nil,{_type = sender.data})
end

function UIHeroRaceVideo:isHaveID(datas,id)
	for i,v in ipairs(datas) do
		if v.id == id then
			return true
		end
	end
end

function UIHeroRaceVideo:updateTeam(item)
	-- printLog(item.data)
	if not item or not item.data then
		return
	end
	local Button_data = g_seekWidgetByName(item,"Button_data",handler(self,self.openData))
	Button_data.data = item.data.fightdata

	local isAtk = true
	-- local atkPlayer = {}
	-- local defPlayer = {}
	local ackline_members = {}
	local defline_members = {}
	local ackline = nil
	local defline = nil
	table.sort( item.data.fightdata, function (a,b)
		return a.battleid < b.battleid
	end)
	for i,v in ipairs(item.data.fightdata) do
		if v.ackline.fightpower > 0 then
			for k,m in ipairs(v.ackline.members) do
				if m.id == g_player.id then
					isAtk = true
				end
			end
			for k,m in ipairs(v.defline.members) do
				if m.id == g_player.id then
					isAtk = false
				end
			end		
			ackline_members = v.ackline.members
			defline_members = v.defline.members
			ackline = v.ackline
			defline = v.defline
		end
		-- if not self:isHaveID(atkPlayer,v.ack.id) then
		-- 	table.insert(atkPlayer,v.ack)
		-- end
		-- if not self:isHaveID(defPlayer,v.def.id) then
		-- 	table.insert(defPlayer,v.def)
		-- end
		-- if v.ack.id == g_player.id then
		-- 	isAtk = true
		-- 	print(" 自己是攻击方")
		-- end
		-- if v.def.id == g_player.id then
		-- 	isAtk = false
		-- 	print(" 自己是防守方")
		-- end

	end
	print("ackline",ackline)
	local Image_mark_win = g_seekWidgetByName(item,"Image_mark_win")
	local Image_mark_lose = g_seekWidgetByName(item,"Image_mark_lose")
	local Text_fight_time = g_seekWidgetByName(item,"Text_fight_time")
	Text_fight_time:setString(os.date("%m-%d %H:%M", item.data.fightdata[1].create_time))
	local Text_success = g_seekWidgetByName(item,"Text_success")
	local atk_result = item.data.fightdata[#item.data.fightdata].result

	if isAtk then
		if atk_result == 1 then
			Image_mark_win:show()
			Image_mark_lose:hide()
			Text_success:setString(g_getStrById(832))
		else
			Image_mark_win:hide()
			Image_mark_lose:show()
			Text_success:setString(g_getStrById(833))
		end
	else
		if atk_result == 1 then
			Image_mark_win:hide()
			Image_mark_lose:show()
			Text_success:setString(g_getStrById(925))
		else
			Image_mark_win:show()
			Image_mark_lose:hide()
			Text_success:setString(g_getStrById(924))
		end
	end

	if Image_mark_win:isVisible() then
		Text_success:enableOutline(cc.c3b(105,144,36),2)
	else
		Text_success:enableOutline(cc.c3b(255,0,0),2)
	end
	local Panel_line_show = g_seekWidgetByName(item,"Panel_line_show")
	local Panel_other_show = g_seekWidgetByName(item,"Panel_other_show")
	local Image_result_a = g_seekWidgetByName(Panel_line_show,"Image_result")
	local Image_result_d = g_seekWidgetByName(Panel_other_show,"Image_result")
	
	if atk_result == 1 then
		Image_result_a:loadTexture("common_244.png",1)
		Image_result_d:loadTexture("common_245.png",1)
	else
		Image_result_d:loadTexture("common_244.png",1)
		Image_result_a:loadTexture("common_245.png",1)
	end

	local leftPow = 0
	local rightPow = 0
	local Text_power_number_l = g_seekWidgetByName(Panel_line_show,"Text_power_number")
	local Text_power_number_r = g_seekWidgetByName(Panel_other_show,"Text_power_number")
	for i,v in ipairs(ackline_members) do
		leftPow = leftPow + v.power
		local Image_head = g_seekWidgetByName(Panel_line_show,"Image_head_"..i,handler(self,self.lookPlayer))
		Image_head.playerid = v.id
		Image_head.instance = v.instance
		local Text_lv = g_seekWidgetByName(Image_head:getParent(),"Text_lv")
		if Text_lv then
			Text_lv:setString(v.lv)
			Text_lv:setLocalZOrder(2)
		end
		g_setPlayerIcon(self,Image_head,v.headid,v.headframe)
	end

	Text_power_number_l:setString(leftPow)
	for i,v in ipairs(defline_members) do
		rightPow = rightPow + v.power
		local Image_head = g_seekWidgetByName(Panel_other_show,"Image_head_"..i,handler(self,self.lookPlayer))
		Image_head.playerid = v.id
		Image_head.instance = v.instance
		print('========instance=',v.instance)
		local Text_lv = g_seekWidgetByName(Image_head:getParent(),"Text_lv")
		if Text_lv then
			Text_lv:setString(v.lv)
			Text_lv:setLocalZOrder(2)
		end
		g_setPlayerIcon(self,Image_head,v.headid,v.headframe)
	end
	Text_power_number_r:setString(rightPow)



	local Image_rank_up = g_seekWidgetByName(Panel_line_show,"Image_rank_up")
	local Image_rank_down = g_seekWidgetByName(Panel_line_show,"Image_rank_down")
	local Text_no_change_rank = g_seekWidgetByName(Panel_line_show,"Text_no_change_rank")
	local Text_up_rank = g_seekWidgetByName(Image_rank_up,"Text_up")
	local Text_down_rank = g_seekWidgetByName(Image_rank_down,"Text_down")

	local Text_no_change_integral = g_seekWidgetByName(Panel_line_show,"Text_no_change_integral")
	local Image_integral_up = g_seekWidgetByName(Panel_line_show,"Image_integral_up")
	local Image_integral_down = g_seekWidgetByName(Panel_line_show,"Image_integral_down")
	local Text_up_score = g_seekWidgetByName(Image_integral_up,"Text_up")
	local Text_down_score = g_seekWidgetByName(Image_integral_up,"Text_down")


	-- local ackline = nil
	-- local defline = nil
	if ackline and defline then
		if ackline.rank < ackline.oldrank then
			Image_rank_up:show()
			Image_rank_down:hide()
			Text_no_change_rank:hide()
			Text_up_rank:setString(ackline.oldrank - ackline.rank)

		elseif ackline.rank == ackline.oldrank then
			Image_rank_up:hide()
			Image_rank_down:hide()
			Text_no_change_rank:show()
		else
			Image_rank_up:hide()
			Image_rank_down:show()
			Text_no_change_rank:hide()
			Text_down_rank:setString(ackline.oldrank - ackline.rank)
		end

		if ackline.score > ackline.oldscore then
			Image_integral_up:show()
			Image_integral_down:hide()
			Text_up_score:setString(ackline.score - ackline.oldscore)
			Text_no_change_integral:hide()

		elseif ackline.score == ackline.oldscore then
			Image_integral_up:hide()
			Image_integral_down:hide()
			Text_no_change_integral:show()
		else
			Image_integral_up:hide()
			Image_integral_down:show()
			Text_down_score:setString(ackline.score - ackline.oldscore)
			Text_no_change_integral:hide()
		end



		local Image_rank_up = g_seekWidgetByName(Panel_other_show,"Image_rank_up")
		local Image_rank_down = g_seekWidgetByName(Panel_other_show,"Image_rank_down")
		local Text_no_change_rank = g_seekWidgetByName(Panel_other_show,"Text_no_change_rank")
		local Text_up_rank = g_seekWidgetByName(Image_rank_up,"Text_up")
		local Text_down_rank = g_seekWidgetByName(Image_rank_down,"Text_down")
	 
		local Text_no_change_integral = g_seekWidgetByName(Panel_other_show,"Text_no_change_integral")
		local Image_integral_up = g_seekWidgetByName(Panel_other_show,"Image_integral_up")
		local Image_integral_down = g_seekWidgetByName(Panel_other_show,"Image_integral_down")
		local Text_up_score = g_seekWidgetByName(Image_integral_up,"Text_up")
		local Text_down_score = g_seekWidgetByName(Image_integral_down,"Text_down")

		if defline.rank < defline.oldrank then
			Image_rank_up:show()
			Image_rank_down:hide()
			Text_no_change_rank:hide()
			Text_up_rank:setString(defline.oldrank - defline.rank)

		elseif defline.rank == defline.oldrank then
			Image_rank_up:hide()
			Image_rank_down:hide()
			Text_no_change_rank:show()
		else
			Image_rank_up:hide()
			Image_rank_down:show()
			Text_no_change_rank:hide()
			Text_down_rank:setString(defline.oldrank - defline.rank)
		end

		if defline.score > defline.oldscore then
			Image_integral_up:show()
			Image_integral_down:hide()
			Text_up_score:setString(defline.score - defline.oldscore)
			Text_no_change_integral:hide()

		elseif defline.score == defline.oldscore then
			Image_integral_up:hide()
			Image_integral_down:hide()
			Text_no_change_integral:show()
		else
			Image_integral_up:hide()
			Image_integral_down:show()
			Text_down_score:setString(defline.score - defline.oldscore)
			Text_no_change_integral:hide()
		end


		local Text_rank = g_seekWidgetByName(Panel_line_show,"Text_rank")
		local Text_integral = g_seekWidgetByName(Panel_line_show,"Text_integral")
		Text_integral:setString(g_getStrById(819).. ackline.score)
		Text_rank:setString(string.format(g_getStrById(2288),ackline.rank))

		local Text_rank = g_seekWidgetByName(Panel_other_show,"Text_rank")
		local Text_integral = g_seekWidgetByName(Panel_other_show,"Text_integral")
		Text_integral:setString(g_getStrById(819).. defline.score)
		Text_rank:setString(string.format(g_getStrById(2288),defline.rank))

		local Text_player_name1 = g_seekWidgetByName(Panel_line_show,"Text_player_name")
		local Text_player_name2 = g_seekWidgetByName(Panel_other_show,"Text_player_name")
		Text_player_name1:setString("("..ackline.serverid .. g_getStrById(58).. ")"..ackline.name)
		Text_player_name2:setString("("..defline.serverid .. g_getStrById(58).. ")".. defline.name)
	end
end
	
function UIHeroRaceVideo:lookPlayer(sender)
print("=====sender.instance=",sender.instance)
	g_look_other_player({id = sender.playerid,serverinstance = sender.instance,linetype = 15})
end

function UIHeroRaceVideo:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_TEAM_WARRECORD_RESP then
		self:updateDraw(reader)
	end
end

return UIHeroRaceVideo