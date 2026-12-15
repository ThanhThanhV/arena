local UIActivityHook = class("UIActivityHook",UIBase)

function UIActivityHook:onInit()
	self.csbPath = "res/ccs/UIActivityHook.csb"
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_go, function()
		self:close()
		g_openUIBySouceType(1)
	end)
	self.vipHookTimeData = {}
	for i,v in ipairs(g_tabSrc("TAB_Vip")) do
		if v.VIPType == 30000 then
			table.insert( self.vipHookTimeData,v )
		end
	end
	self.vipHookTime = self.vipHookTimeData[g_player.vipLv+1].u_Configure[1]*60*60
	NetWorkManager.sendMsg(msg_pb.MSGID_CHAPTER_HANGUP_AWARD_REQ)
	g_hook_time_opend = true
end

function UIActivityHook:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_CHAPTER_HANGUP_AWARD_RESP and reader.returncode == 0 then
		self.box = {}
		for i,v in ipairs(reader.box) do
            if v.itemid then
                self.box[i] = {}
                self.box[i].configid = v.itemid
                if v.itemid == 8003 then
                    self.advValue = v.itemcount
                end
                self.box[i].count = v.itemcount
            end
        end
        self:drawUI()
	end
end

function UIActivityHook:drawUI()
	self.level = g_player.levelid
	self.data = g_tab("TAB_Level",self.level)
 	local data = self.data.u_ShowDrop
    if #data == 0 then
        local lv = self.level
        for i=1,self.level do
            lv = lv - 1
            if lv == 0 then
                break 
            end
            if #g_tab("TAB_Level",lv,"u_ShowDrop") ~= 0  then
                data = g_tab("TAB_Level",lv,"u_ShowDrop")
                break
            end
        end
    end
    
    local args = {
	    parentUI = self, -- 父节点
	    listView = self.nodes.ListView_reward, -- 列表
	    num = 3, --每行多少列
	    datas = self.box, --所有数据
	    item = self.nodes.Panel_reward, -- 需要多次创建的控件
	    updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    maxNum = #self.box, --最大数据  应该跟datas 长度 一样
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = #self.box -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args)

	local effect = GameEffect.createEffect(self,4, 182, nil, nil, false, true)
	effect:setScale(0.5)
	effect:setPosition(cc.p(self.nodes.Panel_effect:getContentSize().width / 2, 0))
	effect:setAnimation(0,"animation",true)
	effect:addTo(self.nodes.Panel_effect)
end

function UIActivityHook:updateItem(item)
    local data =item.data
    local nitem = G_ItemAll:icon({configid = data.configid,netData = data})
    item:addChild(nitem)
    g_showItemTips(item,{configid = data.configid,netData = data})
end

function UIActivityHook:update()
	local time = g_server_time - g_player.boxaward_time
	if time >=self.vipHookTime then
		time = self.vipHookTime
	end
	self.nodes.Text_time_num:setString(g_getLeaveTimeH(time))
end

return UIActivityHook