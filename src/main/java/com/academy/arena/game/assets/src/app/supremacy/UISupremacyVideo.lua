local UISupremacyVideo = class("UISupremacyVideo",UIBase)

function UISupremacyVideo:onInit()
	self.csbPath = "res/ccs/UISupremacyVideo.csb"
	self:createNode()
	g_seekWidgetByName(self._root, "Panel_touch", handler(self, self.close))
	self.Panel_rank_show = g_seekWidgetByName(self._root,"Panel_rank_show")
	self.Image_no_list = g_seekWidgetByName(self._root,"Image_no_list")
	self:drawUI()
	
end

function UISupremacyVideo:drawUI()
	if CrosspvpCache.BattleList and #CrosspvpCache.BattleList > 0 then
		self.Image_no_list:hide()
	else
		self.Image_no_list:show()
	end
	self.data = table.clone(CrosspvpCache.BattleList)
	table.sort(self.data, function(a, b)
                return a.battle_time > b.battle_time
            end)
	local args = {
		    parentUI = self, -- 父节点
		    listView = self.nodes.ListView_list_mine, -- 列表
		    num = 1, --每行多少列
		    datas = self.data, --所有数据
		    item = self.Panel_rank_show, -- 需要多次创建的控件
		    updateFunc = handler(self,self.upDateList), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
		    maxNum = #self.data, --最大数据  应该跟datas 长度 一样
		    itemAction = nil, -- 控件效果 有默认的
		    parentLayer = nil, -- 默认参数 可以不传
		    boder = nil, -- 默认参数 可以不传 会自动计算
		    index = nil, -- 默认参数 可以不传 默认从1 开始
		    haveAction = nil, -- 是否要动画
		    showNum = 6 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
		}
	g_createListViewItemNew(args)
end

function UISupremacyVideo:upDateList(item)
	local data = item.data
	local Image_rank_all = g_seekWidgetByName(item,"Image_rank_all")
	local Text_55 = g_seekWidgetByName(item,"Text_55")
	local  Image_79 = g_seekWidgetByName(item,"Image_79")
	local Image_rankhead = g_seekWidgetByName(item,"Image_rankhead")
	local Text_rank_name = g_seekWidgetByName(item,"Text_rank_name")
	local Text_rankpower_num = g_seekWidgetByName(item,"Text_rankpower_num")
	local Button_clickit = g_seekWidgetByName(item,"Button_clickit",handler(self,self.openvideo))
	local Image_3 = g_seekWidgetByName(item,"Image_3")
	local Text_lv = g_seekWidgetByName(item,"Text_lv"):hide()
	Text_lv:setString(string.format( g_getStrById(3759),data.level))
	Button_clickit.battleid = data.battle_ids
	g_setPlayerIcon(self,Image_rankhead,data.headid, data.frameid,nil,data.level)
	Text_rankpower_num:setString(os.date("%m-%d %H:%M", data.battle_time))
	if data.server_title and data.server_title ~= "" then
		Text_rank_name:setString('['..data.server_title..']'..data.name)
	else
		Text_rank_name:setString(data.name)
	end

	if  g_isFinishByIndex(data.battle_result,1) then
		Image_rank_all:loadTexture("common_244.png",1)
		Image_79:loadTexture("common_209.png",1)
		if g_isFinishByIndex(data.battle_result,2) then
			print("<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<","攻方胜利")
			Image_3:loadTexture("common_207.png",1)
		else
			print("<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<","防方胜利")
			Image_3:loadTexture("common_401.png",1)
		end
		Text_55:setColor(g_convertColor("008000"))
	else
		if g_isFinishByIndex(data.battle_result,2) then
			print("<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<","攻方失败")
			Image_3:loadTexture("common_207.png",1)
		else
			print("<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<","防方失败")
			Image_3:loadTexture("common_401.png",1)
		end
		Image_rank_all:loadTexture("common_245.png",1)
		Image_79:loadTexture("common_210.png",1)
		Text_55:setColor(g_convertColor("FF3519"))
	end
	Text_55:setString(data.score)
end

function UISupremacyVideo:openvideo(sender)
	-- g_fightVideo(sender.battleid[1])
	self.battleids = sender.battleid
	self.otherData = {}
	self.otherData.datalist = {}
	self.otherData.dataIndex = 1
	g_isNotOpenFight = true
	for i,v in ipairs(sender.battleid) do
		local reader = player_pb.MSG_PLAYER_PLAY_BACK_REQ()
	    reader.battleid = sender.battleid[i]
	    reader.instance = g_player.instance
	    NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_PLAY_BACK_REQ,reader)  
	end
end

function UISupremacyVideo:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_CROSSPVP_RECORD_RESP and reader.returncode == 0 then
		self:drawUI()
	elseif msgId == msg_pb.MSGID_PLAYER_PLAY_BACK_RESP and reader.returncode == 0 then
		table.insert(self.otherData.datalist,UILine:getBattleData({data = reader.data}))
		if #self.battleids == #self.otherData.datalist then
			self:delayFunc(function ( ... )
				g_isNotOpenFight = false
				FightCache.calFightTimes(
					self.otherData.datalist[self.otherData.dataIndex], 
					GameConst.FIGHT_TYPE_5004, 
					self.otherData.datalist[self.otherData.dataIndex].def.name, 
					self.otherData.datalist[self.otherData.dataIndex].atk.name, 
					self.otherData.datalist[self.otherData.dataIndex].def.name, 
					reader.award,
					{
		                datalist = self.otherData.datalist[self.otherData.dataIndex],
		                dataIndex = 1,
		                award = reader.award,
		                islookVideo = true,

		            },
		            self.otherData.datalist[self.otherData.dataIndex],
		            1
	            )
				FightCache.setBattleData(self.otherData.datalist[self.otherData.dataIndex],1,1,self.otherData.datalist,1)
				local args = {
					line_type = 32,
					_type = GameConst.FIGHT_TYPE_5004,
					rightname = reader.data.def.name,
					award = reader.award,
					battleData = self.otherData.datalist[self.otherData.dataIndex],
					datalist = self.otherData.datalist,
					dataIndex = self.otherData.dataIndex,
					islookVideo = true
				}
				g_openDlgWithNameMore("UILine",DlgManager._ui,args)
				if g_main_home then
					g_main_home:show()
				end
				self:close()
			end,0.8)
		end
	end

end

return UISupremacyVideo