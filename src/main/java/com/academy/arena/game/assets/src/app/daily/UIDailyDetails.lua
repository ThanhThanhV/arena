local UIDailyDetails = class("UIDailyDetails",UIBase)

function UIDailyDetails:onInit()
    self.csbPath = "res/ccs/UIDailyDetails.csb"
    self:createNode()
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_96.png",self)
    self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self._type = self._args._type
	self.data= g_tab("TAB_ActivityCalendar",self._type)
    self.Image_detailsbg = g_seekWidgetByName(self._root,"Image_detailsbg")
    self.Text_base = g_seekWidgetByName(self._root,"Text_base")
    self.Text_time = g_seekWidgetByName(self._root,"Text_time")
    self.Text_describe = g_seekWidgetByName(self._root,"Text_describe")
	self.Button_go = g_seekWidgetByName(self._root,"Button_go",handler(self,self.goTo))
	self.Text_time1 = g_seekWidgetByName(self._root,"Text_time1")
	self.Text_describe1 = g_seekWidgetByName(self._root,"Text_describe1")
	self.Text_base:setString(self.data.s_AcName)
	self.Text_time:setString(g_getStrById(1327))
	self.Text_describe:setString(g_getStrById(1328))
	self.Text_time1:setString(self.data.s_AcTime)
	self.Text_describe1:setString(self.data.s_AcDes)
    self.ListView_list = g_seekWidgetByName(self._root,"ListView_list")

    self.Panel_reword = g_seekWidgetByName(self._root,"Panel_reword")
	-- local  dataValue= {}
    -- for k,p in ipairs(g_tabSrc("TAB_Drop")) do
    --     if p.DropID == 101 then
    --         table.insert( dataValue,p )
    --     end
    -- end
    -- self.award = {}
    -- for i,v in ipairs(dataValue) do
    --     local data = {}
    --     data.configid = v.DropItemID
    --     data.count = v.MinDropNum
    --     table.insert( self.award,data )
	-- end
	dump(self.data)
	g_loadTextureByCode(self.Image_detailsbg,"res/icon/Daily/daily_"..self.data.Background..".png",self)
	self.award = {}
	for i,v in ipairs(self.data.u_Reward) do
		local data = {}
		data.configid = v
		data.count = 1
		table.insert( self.award,data )
	end
	local layout = nil
	local num = 5
	local boder = 0 
    local margin = self.ListView_list:getItemsMargin()
	local allMargin = (#self.award - 1)*margin
	boder = (self.ListView_list:getContentSize().width - allMargin - self.Panel_reword:getContentSize().width*(#self.award))/2
    if #self.award <5 then
		for i,v in ipairs(self.award ) do
			local cell = self.Panel_reword:clone()
			local data = {}
			data.count = v.count
			cell.data = v
			
			
			local itemData = g_tab("TAB_Item",v.configid)
			if itemData.ButtonType == 1 or itemData.ButtonType == 3 or itemData.ItemType == 1023 or itemData.ItemType == 5001 then
				data.star = itemData.Star
			end
			local nitem = G_ItemAll:icon({configid = v.configid,netData = data})
			if not layout then
				layout = ccui.Layout:create()
				layout:setContentSize(self.ListView_list:getContentSize().width,self.Panel_reword:getContentSize().height)
  				self.ListView_list:addChild(layout)
			end
			cell:addChild(nitem)
			g_seekWidgetByName(nitem,"Text_num"):hide()
			g_showItemTips(cell,{configid = v.configid})
			local x = (i-1)*(cell:getContentSize().width + margin +20) + boder
  			cell:setPosition(cc.p(x,0))
			  layout:addChild(cell)
		end	
	else
		g_createListViewItem(self,self.ListView_list,5,self.award,self.Panel_reword,handler(self,self.updateItem),#self.award,nil,nil,nil,nil)
	end
end
function UIDailyDetails:updateItem(item)
	
	local _root = item
	local data = item.data
	local allDatas = item.allDatas
	if not _root or not data then
		return
	end
	if not allDatas then
		return
	end
	local itemData = g_tab("TAB_Item",data.configid)
	if itemData.ButtonType == 1 or itemData.ButtonType == 3 or itemData.ItemType == 1023 or itemData.ItemType == 5001 then
		data.star = itemData.Star
	end
	local nitem = G_ItemAll:icon({configid = data.configid,netData = data})
	g_seekWidgetByName(nitem,"Text_num"):hide()
	_root:addChild(nitem)
	g_showItemTips(_root,{configid = data.configid})
end
function UIDailyDetails:goTo()
	-- body
	g_openUIBySouceType(self.data.Jumpid)
end

return UIDailyDetails