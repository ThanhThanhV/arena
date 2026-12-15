local UIHeroUploadAchivement = class("UIHeroUploadAchivement",UIBase)

function UIHeroUploadAchivement:onInit()
	self.csbPath = "res/ccs/UIHeroUploadAchivement.csb"
	self:createNode()
    self.num = self._args.num
    self.dataList = self._args.dataList
	self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.data = table.clone(g_tabSrc("TAB_HeroSoulReward"))
    for i,v in ipairs(self.data)do
           v.sortNum = i
           for a,b in ipairs(self.dataList) do 
    	        if b == v.id then 
                    v.sortNum = v.sortNum + 1000
    	        end 
           end 
    end 
    table.sort(self.data,function (a,b)
    	return a.sortNum < b.sortNum
	end)

	local args = {
	    parentUI = self, -- 父节点
	    listView = self.nodes.ListView_journal, -- 列表
	    num = 1, --每行多少列
	    datas = self.data, --所有数据
	    item = self.nodes.Panel_list, -- 需要多次创建的控件
	    updateFunc = handler(self,self.listItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = 6 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	           }
	g_createListViewItemNew(args)
end

function UIHeroUploadAchivement:getReward(sender)
	local reader = herosave_pb.MSG_HEROSAVE_ACHIEVEREWARD_REQ()
	reader.rewardid:append(sender.id)
	dump(sender.id)
	NetWorkManager.sendMsg(msg_pb.MSGID_HEROSAVE_ACHIEVEREWARD_REQ,reader)
	print("领取")
end

function UIHeroUploadAchivement:listItem(panel)
	local nums = panel.data.u_Range[1]
    panel:getChildren()[3]:setString(string.format(g_getStrById(4649),nums))
    panel:getChildren()[4]:setString("(".. self.num .."/".. nums ..")")
    local getImage = panel:getChildren()[7]:hide()
    local button = panel:getChildren()[6]
    local buttonStr = button:getChildren()[1]:setString(g_getStrById(1877))
    local listView = panel:getChildren()[5]
    local data = panel.data.u_FirstDrop
    local layout = nil
    g_gray(button)
    if self.num >= nums then 
       g_disGray(button)
       buttonStr:setString(g_getStrById(138))
       button.id = panel.data.id
       self:addTouchEventListenerWithType(button,handler(self,self.getReward))
    end
    if self.dataList then
        for i,v in ipairs(self.dataList) do 
         if v == panel.data.id then 
            g_gray(button)
            buttonStr:setString(g_getStrById(846))
            getImage:show()
         end 
        end 
    end  
    for k,v in ipairs(data) do
    	local item = self.nodes.Panel_item:clone()
        local icon = G_ItemAll:icon({ configid = v[1],netData = {count = v[2]}})
		item:addChild(icon)
		g_showItemTips(item,{configid = v[1]})
		if not layout then
			layout = ccui.Layout:create()
			layout:setContentSize(listView:getContentSize().width,listView:getContentSize().height)
			listView:addChild(layout)
		end
		layout:addChild(item)
		local x = (k-1)*(item:getContentSize().width + 15) - k*8 +10
		item:setPosition(cc.p(x,0))
    end
    
end

function UIHeroUploadAchivement:closeUI()

end

function UIHeroUploadAchivement:onMessage(msgId,reader)
  if msgId == msg_pb.MSGID_HEROSAVE_ACHIEVEREWARD_RESP and reader.returncode == 0 then
  	  print("lingjiang")
       g_award(reader)
       NetWorkManager.sendMsg(msg_pb.MSGID_HEROSAVE_GETINFO_REQ)  
  elseif msgId == msg_pb.MSGID_HEROSAVE_GETINFO_RESP and reader.returncode == 0 then 
  	    self.dataList = reader.herosave.fir_reward
  	   	local args = {
	    parentUI = self, -- 父节点
	    listView = self.nodes.ListView_journal, -- 列表
	    num = 1, --每行多少列
	    datas = self.data, --所有数据
	    item = self.nodes.Panel_list, -- 需要多次创建的控件
	    updateFunc = handler(self,self.listItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = 6 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	           }
	g_createListViewItemNew(args)
  end
end

return UIHeroUploadAchivement