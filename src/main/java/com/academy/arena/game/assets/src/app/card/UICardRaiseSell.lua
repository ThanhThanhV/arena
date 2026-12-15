local UICardRaiseSell = class("UICardRaiseSell",UIBase)

function UICardRaiseSell:onInit( ... )
    self.csbPath = "res/ccs/UICardRaiseSell.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.data = self._args.data 
    -- self.resData = g_tab("TAB_Totem",1,"u_Resolve")
    self.Text_5 = g_seekWidgetByName(self._root,"Text_5")
    self.Button_sure_get = g_seekWidgetByName(self._root,"Button_sure_get",handler(self,self.sure))

    self.Button_back = g_seekWidgetByName(self._root,"Button_back",handler(self,self.close))
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_97.png",self)
    self.resData = self:getResData()
    for i,v in ipairs(self.resData) do
        local itemData = g_tab("TAB_Item",v.configid)
        v.Quality = itemData.Quality
        v.Sequence = itemData.Sequence
    end
    dump(self.resData)
    table.sort( self.resData,function(a,b)
        return g_sort_table_max(a,b,{"Quality","Sequence"})
        -- if a.Sequence ~= b.Sequence then
            -- return a.Sequence > b.Sequence
        -- end
    end )
    -- if #self.resData <4 then
    --     local rewardDataNum = #self.resData
	-- 	local boder = 0
	-- 	local margin = self.nodes.ListView_reward:getItemsMargin()
	-- 	local allMargin = (rewardDataNum - 1)*margin
	-- 	local layout = nil
	-- 	boder = (self.nodes.ListView_reward:getContentSize().width - allMargin - self.nodes.Panel_item:getContentSize().width*rewardDataNum)/2	
	-- 	for i,v in ipairs(self.resData) do
	-- 		local cell = self.nodes.Panel_item:clone()
	-- 		-- cell:addChild(G_ItemAll:icon({configid = v.configid, netData = {count = v.count}}))
	-- 		-- g_showItemTips(cell, {configid = v.configid, netData = {count = v.count}})
    --         cell.data = v
    --         self:updateItem(cell)
	-- 		if not layout then
	-- 			layout = ccui.Layout:create()
	-- 			layout:setContentSize(self.nodes.ListView_reward:getContentSize().width,self.nodes.Panel_item:getContentSize().height)
  	-- 			self.nodes.ListView_reward:addChild(layout)
	-- 		end
	-- 		local x = (i-1)*(cell:getContentSize().width + margin +10) + boder
  	-- 		cell:setPosition(cc.p(x,0))
	-- 		layout:addChild(cell)
	-- 	end
    -- else
        local args = {
            parentUI = self, -- 父节点
            listView = self.nodes.ListView_reward, -- 列表
            num = 5, --每行多少列
            datas = self.resData, --所有数据
            item = self.nodes.Panel_item, -- 需要多次创建的控件
            updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
            maxNum = #self.resData, --最大数据  应该跟datas 长度 一样
            itemAction = nil, -- 控件效果 有默认的
            parentLayer = nil, -- 默认参数 可以不传
            boder = nil, -- 默认参数 可以不传 会自动计算
            index = nil, -- 默认参数 可以不传 默认从1 开始
            haveAction = nil, -- 是否要动画
            showNum = 10 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
        }
        g_createListViewItemNew(args)
    -- end
    -- g_listItemOnCenter(self,self.nodes.ListView_reward,self.nodes.Panel_item,5,self.resData,10,handler(self,self.updateItem))
   
end

function UICardRaiseSell:getResData(  )
    local allCost = {}
    for i,v in ipairs(g_tabSrc("TAB_TotemLevel")) do
        if v.Type == self.data.configid and v.Level < self.data.lv and next(v.u_Cost[1]) then
            for k,p in ipairs(v.u_Cost) do
                local data = {}
                data.configid = p[1]
                data.count = p[2]
                table.insert( allCost,data )
            end
        end
    end
    for i,v in ipairs(g_tabSrc("TAB_TotemGrade")) do
        if v.Type == self.data.configid and v.Grade < self.data.grade and next(v.u_Cost[1]) then
            for k,p in ipairs(v.u_Cost) do
                local data = {}
                data.configid = p[1]
                data.count = p[2]
                table.insert( allCost,data )
            end
        end
    end

    return self:merge(allCost)
end

function UICardRaiseSell:merge( data )
    local function generateIndex( ty )
        assert(type(ty) == "number")
    	return ty * 1000000  
    end
    -- 合并
    local temp = {}
    local tempx = {}
    local pos = 0
    for i, v in ipairs(data) do
        local index = generateIndex( v.configid )
        local p = temp[index]
        if p then
            local re = tempx[p]
            re.count = re.count + v.count
        else
            table.insert(tempx,{configid  = v.configid,count = v.count})
            pos = pos + 1
            temp[index] = pos
        end
    end
    return tempx
end

function UICardRaiseSell:updateItem(item)
    local data = item.data

    local d = data
    -- d.configid = data[1]
    -- d.count = data[2]
    local nitem = G_ItemAll:icon({configid = d.configid,netData = d})
    item:addChild(nitem)
    g_showItemTips(item,{configid = d.configid})
end

function UICardRaiseSell:sure()
    local reader = totem_pb.MSG_TOTEM_RESOLVE_REQ()
    reader.configid = self.data.configid
    NetWorkManager.sendMsg(msg_pb.MSGID_TOTEM_RESOLVE_REQ,reader)
end

function UICardRaiseSell:onMessage( msgId,reader )
    if msgId == msg_pb.MSGID_TOTEM_RESOLVE_RESP then
        if reader.returncode == 0 then
            g_award(reader)
            self:close()
        end
    end
end

return UICardRaiseSell