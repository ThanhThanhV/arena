local UIDuelCardSell = class("UIDuelCardSell",UIBase)

function UIDuelCardSell:onInit()
    self.csbPath = "res/ccs/UIDuelCardSell.csb"
    self:createNode()
    self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
    self:addTouchEventListenerWithType(self.nodes.Button_back, handler(self, self.close))
    self:addTouchEventListenerWithType(self.nodes.Button_sure, handler(self, self.suresell))
    self.sellcard = {}
    self.cardsell = {}
    self.sellid = {}
    self.sellnum = 0
    self.selltime = g_now_time() + 3
    for i,v in ipairs(ItemCache.getItemAllInfo()) do
    	local data = g_tab("TAB_Item",v.configid)
    	if data.ButtonType == 5 then
            if table.indexOf(self._args.selects, data.Quality) then
            	-- if ItemCache.isHavecardInline(data.CardId) then
            		table.insert(self.sellcard, v)
            	-- end
	    		for j,k in ipairs(g_tab('TAB_DuelCard', g_tab('TAB_Item', v.configid, 'CardId'), 'u_Resolve')) do
	    			if v.heroid > 0 then
	    				if v.count > 1 then
	    					if not self.cardsell[k[1]] then
			    				self.cardsell[k[1]] = 0
			    			end
			    			self.sellnum = self.sellnum + v.count - 1
	    					self.cardsell[k[1]] = self.cardsell[k[1]] + k[2]*(v.count - 1)
	    					table.insert(self.sellid, g_tab('TAB_Item', v.configid, 'CardId'))
	    				end
	    			else
	    				if not self.cardsell[k[1]] then
		    				self.cardsell[k[1]] = 0
		    			end
                        if ItemCache.isHavecardInline(data.CardId) then
                            self.isLine = true
                            self.sellnum = self.sellnum + v.count
		    				self.cardsell[k[1]] = self.cardsell[k[1]] + k[2]*v.count
		    				table.insert(self.sellid, g_tab('TAB_Item', v.configid, 'CardId'))
	    				else
	    					self.sellnum = self.sellnum + v.count
		    				self.cardsell[k[1]] = self.cardsell[k[1]] + k[2]*v.count
		    				table.insert(self.sellid, g_tab('TAB_Item', v.configid, 'CardId'))
		    			end
		    			
	    			end
	    		end
	    	end
    	end
    end
    self.sellitem = {}
    for k,v in pairs(self.cardsell) do
    	table.insert(self.sellitem, {configid = k, count = v})
    end
    if self.isLine then
        local texts = g_createRichLabelByCopy(self.nodes.Text_title, g_getStrById(4151))
        texts:setContentSize(self.nodes.ListView_reward:getContentSize().width + 20,0)
        texts:ignoreContentAdaptWithSize(false)
        texts:formatText()
        texts:setColor(g_convertColor('964B12'))
        local args = {
            parentUI = self, -- 父节点
            listView = self.nodes.ListView_reward, -- 列表
            num = 4, --每行多少列
            datas = self.sellcard, --所有数据
            item = self.nodes.Panel_item, -- 需要多次创建的控件
            updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
            maxNum = #self.sellcard, --最大数据  应该跟datas 长度 一样
            itemAction = nil, -- 控件效果 有默认的
            parentLayer = nil, -- 默认参数 可以不传
            boder = nil, -- 默认参数 可以不传 会自动计算
            index = nil, -- 默认参数 可以不传 默认从1 开始
            haveAction = nil, -- 是否要动画
            showNum = #self.sellcard -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
        }
        g_createListViewItemNew(args)
    else
         g_createRichLabelByCopy(self.nodes.Text_title, string.format(g_getStrById(3434), self.sellnum))

        local args = {
            parentUI = self, -- 父节点
            listView = self.nodes.ListView_reward, -- 列表
            num = 4, --每行多少列
            datas = self.sellitem, --所有数据
            item = self.nodes.Panel_item, -- 需要多次创建的控件
            updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
            maxNum = #self.sellitem, --最大数据  应该跟datas 长度 一样
            itemAction = nil, -- 控件效果 有默认的
            parentLayer = nil, -- 默认参数 可以不传
            boder = nil, -- 默认参数 可以不传 会自动计算
            index = nil, -- 默认参数 可以不传 默认从1 开始
            haveAction = nil, -- 是否要动画
            showNum = #self.sellitem -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
        }
        g_createListViewItemNew(args)
    end
end

function UIDuelCardSell:updateItem(item)
	local Panel_icon = g_seekWidgetByName(item, 'Panel_icon')
	Panel_icon:addChild(G_ItemAll:icon({configid = item.data.configid, netData = item.data}))
	local Text_card_name = g_seekWidgetByName(item, 'Text_card_name')
	Text_card_name:setString(g_tab("TAB_Item", item.data.configid, 's_Name'))
	Text_card_name:setColor(g_convertColor(g_tab("TAB_Color",g_tab("TAB_Item", item.data.configid, 'Quality')+1,"s_Color")))
end

function UIDuelCardSell:suresell()
	dump(self.sellid)
	if #self.sellid > 0 then
		local reader = card_pb.MSG_CARD_DELETE_REQ()
		for i,v in ipairs(self.sellid) do
			reader.configid:append(v)
		end
		reader.count = 0
		NetWorkManager.sendMsg(msg_pb.MSGID_CARD_DELETE_REQ, reader)

		local synccard
		for i,v in ipairs(g_player.lineups) do
			if v[1].cards then
				for j,k in ipairs(v[1].cards) do
					if k > 0 and table.indexOf(self.sellid, k) then
						synccard = true
						break
					end
				end
			end
        end
        dump(synccard)
		if synccard then
			print('刷新镶嵌卡片')
			NetWorkManager.sendMsg(msg_pb.MSGID_LINEUP_LIST_REQ)
		end
	else
		self:close()
	end
end

function UIDuelCardSell:update()
	if self.selltime then
		if self.selltime - g_now_time() <= 0 then
			g_disGray(self.nodes.Button_sure)
			self.nodes.Text_sure:setString(g_getStrById(73))
		else
			g_gray(self.nodes.Button_sure)
			self.nodes.Text_sure:setString(self.selltime - g_now_time())
		end
	end
end

function UIDuelCardSell:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_CARD_DELETE_RESP and reader.returncode == 0 then
		g_award(reader)
		self:close()
	end
end

return UIDuelCardSell