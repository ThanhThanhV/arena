local UIWarVideoList = class('UIWarVideoList', UIBase)

function UIWarVideoList:onInit()
	self.csbPath = 'res/ccs/UIWarVideoList.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self.nodes.Text_server_my:setString(g_player.name)
	if self._args.otherdata.fight_type == GameConst.FIGHT_TYPE_5006 then
		self.nodes.Text_server_enemy:setString(self._args.rightName)
	else
		self.nodes.Text_server_enemy:setString(self._args.level.s_Name)
	end	
	for i,data in ipairs(self._args.otherdata.datalist) do
		local Panel_video = self.nodes.Panel_video:clone()
		local Text_round_num = g_seekWidgetByName(Panel_video, 'Text_round_num')
		Text_round_num:setString(#data.round..'/'..g_tab('TAB_FightGround', data.goundid, 'Round'))
		local Text_fight_time = g_seekWidgetByName(Panel_video, 'Text_fight_time')
		Text_fight_time:setString(os.date("%m-%d %H:%M", self._args.otherdata.createtime))
		local Button_round = g_seekWidgetByName(Panel_video, 'Button_round')
		Button_round.data = data.notes
		self:addTouchEventListenerWithType(Button_round, function()
			if self._args.otherdata.fight_type == GameConst.FIGHT_TYPE_5006 then
				g_closeMoreDlgWithName("UILine",GameConst.FIGHT_TYPE_5006)
				local battleData = table.clone(data)
				battleData.isvideo = true
				battleData.changeTime =nil
				battleData.islookVideo = true
				battleData.fighttype = self._args.otherdata.fight_type
				for i, v in ipairs(self._args.otherdata.datalist) do
					v.fighttype = self._args.otherdata.fight_type
				end
				g_openDlgWithName("UIFight",DlgManager._ui,{battleData = data, uifrom = {_cname = 'UIWarVideoList', _args = self._args}, otherdata = self._args.otherdata})
				self:close()
				-- g_openDlgWithNameMore("UILine",DlgManager._ui,{dataIndex = 1,datalist = self._args.otherdata.datalist,_type = self._args.otherdata.fight_type,line_type = 1,battleData = battleData,islookVideo = true })
			else	
				-- g_openDlgWithName("UILine",DlgManager._ui,{_type = self._args.otherdata.fight_type,line_type = 1,battleData = data})
				g_openDlgWithName("UIFight",DlgManager._ui,{battleData = data, uifrom = {_cname = 'UIWarVideoList', _args = self._args}, otherdata = self._args.otherdata})
				g_closeDlgWithName('UIWarEnd')
				self:close()
			end	
		end)
		g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_119.png",self)
		local Button_data = g_seekWidgetByName(Panel_video, 'Button_data')
		Button_data.data = data
		self:addTouchEventListenerWithType(Button_data, function()
			if self._args.otherdata.fight_type == GameConst.FIGHT_TYPE_5006 then
				g_openDlgWithName("UIFightData",nil,{notes = data.notes,leftName = g_player.name,rightName = self._args.rightName})
			else	
				g_openDlgWithName("UIFightData",nil,{notes = data.notes,leftName = g_player.name,rightName = self._args.level.s_Name})
			end
		end)
		local Panel_my_help = g_seekWidgetByName(Panel_video, 'Panel_my_help')
		for j,k in ipairs(data.atk.warrior) do
			if k.wtype == 5 then
				Panel_my_help:addChild(G_ItemAll:icon({configid = k.configid, netData = k, reliefer = true}))
				break
			end
		end
		local Panel_line_show = g_seekWidgetByName(Panel_video, 'Panel_line_show')
		Panel_line_show.atk = true
		local Panel_other_show = g_seekWidgetByName(Panel_video, 'Panel_other_show')
		if self._args.otherdata.fight_type == GameConst.FIGHT_TYPE_5006 then
			for k,lines in ipairs({Panel_line_show, Panel_other_show}) do
				local Text_player_name = g_seekWidgetByName(lines, 'Text_player_name')
				local Image_result = g_seekWidgetByName(lines, 'Image_result'):hide()
				local Text_power_num = g_seekWidgetByName(lines, 'Text_power_num')
				local atkpower = 0
				local defpower = 0
				for m=1,9 do
					local Panel_hero_line = g_seekWidgetByName(lines, 'Panel_hero_line_'..m)
					local attker = data.atk.warrior
					if not lines.atk then
						attker = data.def.warrior
					end
					for o,p in ipairs(attker) do
						if p.position > 0 and lines.atk and p.position <= 9 then
							if p.position == m then
								atkpower = atkpower + p.battlepower
								Panel_hero_line:addChild(G_ItemAll:icon({configid = p.configid, netData = p}))
							end
						elseif p.position > 0 and not lines.atk and p.position > 9 then
							if p.position - 9 == m then
								defpower = defpower + p.battlepower
								local localData = table.clone(g_tab("TAB_Monster",p.configid))
								if not localData then
									localData = table.clone(g_tab("TAB_MonsterEX",p.configid))
								end	
								p.star = localData.InitialStar
								Panel_hero_line:addChild(G_ItemAll:icon({configid = p.configid, netData = p}))
							end
						end
					end
				end
				if lines.atk then
					Text_player_name:setString(g_player.name)
					if data.returncode == 1 then
						Image_result:show()
					end
					Text_power_num:setString(atkpower)
				else
					Text_player_name:setString(string.format(g_getStrById(2115), i))
					if data.returncode ~= 1 then
						Image_result:show()
					end
					Text_power_num:setString(defpower)
				end
			end
		else
			for k,lines in ipairs({Panel_line_show, Panel_other_show}) do
				local Text_player_name = g_seekWidgetByName(lines, 'Text_player_name')
				local Image_result = g_seekWidgetByName(lines, 'Image_result'):hide()
				local Text_power_num = g_seekWidgetByName(lines, 'Text_power_num')
				local atkpower = 0
				local defpower = 0
				for m=1,9 do
					local Panel_hero_line = g_seekWidgetByName(lines, 'Panel_hero_line_'..m)
					local attker = data.atk.warrior
					if not lines.atk then
						attker = data.def.warrior
					end
					for o,p in ipairs(attker) do
						if p.position > 0 and lines.atk and p.position <= 9 then
							if p.position == m then
								atkpower = atkpower + p.battlepower
								Panel_hero_line:addChild(G_ItemAll:icon({configid = p.configid, netData = p}))
							end
						elseif p.position > 0 and not lines.atk and p.position > 9 then
							if p.position - 9 == m then
								defpower = defpower + p.battlepower
								Panel_hero_line:addChild(G_ItemAll:icon({configid = p.configid, netData = p}))
							end
						end
					end
				end
				if lines.atk then
					Text_player_name:setString(g_player.name)
					if data.returncode == 1 then
						Image_result:show()
					end
					Text_power_num:setString(atkpower)
				else
					Text_player_name:setString(string.format(g_getStrById(2115), i))
					if data.returncode ~= 1 then
						Image_result:show()
					end
					Text_power_num:setString(defpower)
				end
			end
		end
		self.nodes.ListView_list:pushBackCustomItem(Panel_video)
 	end
end

return UIWarVideoList