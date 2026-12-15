local UIHeroUploadConfirm = class("UIHeroUploadConfirm",UIBase)

function UIHeroUploadConfirm:onInit()
		self.csbPath = "res/ccs/UIHeroUploadConfirm.csb"
		self:createNode()
		g_uiherouploadList = {}
		self.datalist = self._args.data
		-- dump(self.datalist)
		for i,v in ipairs(self.datalist) do
            for a,b in ipairs(v.actId) do
	            table.insert(g_uiherouploadList,b)
            end 
		end 
        local exist = {}
        for v, value in pairs(g_uiherouploadList) do
            exist[value] = true  
        end
        local newTable = {}
        for v, k in pairs(exist) do
            table.insert(newTable, v)
        end
        g_uiherouploadList = newTable
		self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.closeUi))
		self.Button_Close = g_seekWidgetByName(self._root,"Button_Close",handler(self,self.closeUi))
	    self.ListView_1 = g_seekWidgetByName(self._root,"ListView_1")
	    self.Panel_hero_item = g_seekWidgetByName(self._root,"Panel_hero_item")
	    self.Button_Sure = g_seekWidgetByName(self._root,"Button_Sure",handler(self,self.btnSure))
	    self.ListView_1:removeAllItems()
	    local layout = nil
		local boder = 0 
		boder = (self.ListView_1:getContentSize().width - self.Panel_hero_item:getContentSize().width * #self.datalist) / 2
		for i,v in ipairs(self.datalist) do
			local item = self.Panel_hero_item:clone()
			local Panel_item = item:getChildren()[1]
			local Text_item = (item:getChildren()[2]):getChildren()[1]:setString(g_tab("TAB_Item",v.selectId,"s_Name"))
			g_setLabelScale(Text_item)
            Panel_item.item = G_ItemAll:icon({ configid = v.selectId, netData = {count = v.typeNums}})
			Panel_item:addChild(Panel_item.item)
			g_showItemTips(Panel_item,{configid = v.selectId})
			if not layout then
				layout = ccui.Layout:create()
				layout:setContentSize(self.ListView_1:getContentSize().width,self.ListView_1:getContentSize().height)
				self.ListView_1:addChild(layout)
			end
			layout:addChild(item)
			local x = (i-1)*(item:getContentSize().width + 15) + boder - i*8
			item:setPosition(cc.p(x,0))
		end	
end

function UIHeroUploadConfirm:btnSure(...)
	local data = {}
	for i,v in ipairs(self.datalist)do
      for k,key in ipairs(v.heroidList)do
          table.insert(data,key)
      end
	end
   	local reader = herosave_pb.MSG_HEROSAVE_UPLOAD_REQ()
	for i,v in ipairs(data) do
		reader.heroid:append(v)
	end
	NetWorkManager.sendMsg(msg_pb.MSGID_HEROSAVE_UPLOAD_REQ,reader)
end


function UIHeroUploadConfirm:updateSucces(sender)
end

function UIHeroUploadConfirm:onMessage(msgId,reader)
   if msgId == msg_pb.MSGID_HEROSAVE_UPLOAD_RESP and reader.returncode == 0 then
       self:updateSucces(reader.herosave)
       -- local data = {}
       -- data[1] = 0
       -- data[2] = self.datalist[1].actId
       g_uiherouploadNum = #g_uiherouploadList
       g_uiherouploadReward = reader
       g_manager:find("UIHeroUpload"):circulate(0)
       NetWorkManager.sendMsg(msg_pb.MSGID_HEROSAVE_GETINFO_REQ)
       g_closeDlgWithName("UIHeroUploadSelect")
       g_closeDlgWithName("UIHeroUploadConfirm")
   end
end 

function UIHeroUploadConfirm:closeUi( ... )
	self:close()
end


return UIHeroUploadConfirm