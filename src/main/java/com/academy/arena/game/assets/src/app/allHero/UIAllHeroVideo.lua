local UIAllHeroVideo = class('UIAllHeroVideo', UIBase)

function UIAllHeroVideo:onInit( ... )
    self.csbPath = "res/ccs/UIAllHeroVideo.csb"
    self:createNode()
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	NetWorkManager.sendMsg(msg_pb.MSGID_COMPETITION_WARRECORD_REQ)
	-- self:drawListview()
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_120.png",self)

end

function UIAllHeroVideo:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_COMPETITION_WARRECORD_RESP and reader.returncode == 0 then
		self:drawListview()
	end
end

function UIAllHeroVideo:drawListview()
	if #CompetitionCache.fightlog == 0 then
		self.nodes.Image_no_list:show()
	else
		self.nodes.Image_no_list:hide()
		self:stopAllActions()
		self.nodes.ListView_list:removeAllChildren()
		local args = {
		    parentUI = self, -- 父节点
		    listView = self.nodes.ListView_list, -- 列表
		    num = 1, --每行多少列
		    datas = CompetitionCache.fightlog, --所有数据
		    item = self.nodes.Panel_video_win, -- 需要多次创建的控件
		    updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
		    maxNum = #CompetitionCache.fightlog, --最大数据  应该跟datas 长度 一样
		    itemAction = nil, -- 控件效果 有默认的
		    parentLayer = nil, -- 默认参数 可以不传
		    boder = nil, -- 默认参数 可以不传 会自动计算
		    index = nil, -- 默认参数 可以不传 默认从1 开始
		    haveAction = nil, -- 是否要动画
		    showNum = 2 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
		}
		g_createListViewItemNew(args)
	end
end

function UIAllHeroVideo:updateItem(item)
	local data = item.data
	local Text_success = g_seekWidgetByName(item, 'Text_success')
	local Text_fight_time = g_seekWidgetByName(item, 'Text_fight_time')
	local Button_data = g_seekWidgetByName(item, 'Button_data',handler(self,self.looknot))
	dump(data.act_power)
	dump(data.def_power)
	local Panel_line_show = g_seekWidgetByName(item, 'Panel_line_show')
	
	local Panel_other_show = g_seekWidgetByName(item, 'Panel_other_show')
	if item.data.ack.id == g_player.id   then
		dump(item.data.ack.name)
		print(g_player.id,item.data.ack.id)
		self:setPlayerdata(Panel_line_show, item.data.ack,"atk",data.result,data.act_power)
		self:setPlayerdata(Panel_other_show, item.data.def,"def",data.result,data.def_power)
		if data.result == 1 then
			Text_success:setString(g_getStrById(832))
		else
			Text_success:setString(g_getStrById(833))
		end
	elseif item.data.def.id == g_player.id then
		self:setPlayerdata(Panel_line_show, item.data.def,"def",data.result,data.def_power)
		self:setPlayerdata(Panel_other_show, item.data.ack,"atk",data.result,data.act_power)
		if data.result == 1 then
			Text_success:setString(g_getStrById(925))
		else
			Text_success:setString(g_getStrById(924))
		end
	end
	Text_fight_time:setString(os.date("%m-%d %H:%M", data.create_time))
	Button_data.data = data	
	
end

function UIAllHeroVideo:setPlayerdata(panel, player,type,result,power)
	local Image_result_win = g_seekWidgetByName(panel, "Image_result_win")
	local Image_result_lose = g_seekWidgetByName(panel, "Image_result_lose")
	local Text_player_fu = g_seekWidgetByName(panel, "Text_player_fu")
	local Text_player_name = g_seekWidgetByName(panel, "Text_player_name")
	local Text_power_number = g_seekWidgetByName(panel, "Text_power_number")
	local Text_power_fen = g_seekWidgetByName(panel, "Text_power_fen")
	local Text_class = g_seekWidgetByName(panel, "Text_class")
	local Text_no_change_integral = g_seekWidgetByName(panel, "Text_no_change_integral")
	local Image_integral_up = g_seekWidgetByName(panel, "Image_integral_up")
	local Text_up = g_seekWidgetByName(Image_integral_up,"Text_up")
	local Image_integral_down = g_seekWidgetByName(panel, "Image_integral_down"):hide()

	local Panel_player = g_seekWidgetByName(panel, "Panel_player")
	
	g_setPlayerIcon(self,Panel_player,player.headid,player.headframe,nil,player.lv)
	if type == "atk"  then
		if  result == 1 then
			Image_result_win:show()
			Image_result_lose:hide()
		else
			Image_result_lose:show()
			Image_result_win:hide()	
		end
	elseif type == "def" then
		if  result == 1 then
			Image_result_win:hide()
			Image_result_lose:show()
		else
			Image_result_lose:hide()
			Image_result_win:show()	
		end	
	end
	
	if player.servernick and player.servernick ~= '' then
		Text_player_fu:setString(player.servernick)
	else
		Text_player_fu:setString(string.format( g_getStrById(1164)	,player.serverid))
	end
	Text_player_name:setString(player.name)
	Text_power_fen:setString(player.score)
	Text_power_number:setString(power)
	Text_class:setString(player.lv)
	local changeScore = player.score - player.oldscore
	print(changeScore)
	if changeScore < 0 then
		Text_up:setString(changeScore)
		Image_integral_up:show()
		Image_integral_up:loadTexture("common_210.png",1)
		Text_no_change_integral:hide()
		Text_up:setColor(g_convertColor("#FF2C5E"))
	elseif changeScore == 0 then
		Text_no_change_integral:setString(g_getStrById(2287))
		Text_no_change_integral:setColor(g_convertColor("#81D318"))
		Image_integral_up:hide()
	else
		Text_up:setString(changeScore)
		Image_integral_up:show()
		Text_no_change_integral:hide()
		Image_integral_up:loadTexture("common_209.png",1)
		Text_up:setColor(g_convertColor("#81D318"))
	end
end

function UIAllHeroVideo:looknot(sender)
	g_openDlgWithName("UIAllHeroVideoList",nil,{data = sender.data})
end

return UIAllHeroVideo