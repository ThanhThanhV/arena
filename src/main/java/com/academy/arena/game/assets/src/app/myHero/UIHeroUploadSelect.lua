local UIHeroUploadSelect = class("UIHeroUploadSelect",UIBase)

function UIHeroUploadSelect:onInit()
	self.csbPath = "res/ccs/UIHeroUploadSelect.csb"
	self:createNode()
	self.lvNumUp = self._args.lvNumUp
    self.nowUp = self._args.nowUp
    self.maxNum = self.lvNumUp - self.nowUp
	self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.closeUi))
    self.ListView_goods = g_seekWidgetByName(self._root,"ListView_goods")
    self.Panel_item_hero = g_seekWidgetByName(self._root,"Panel_item_hero")
    self.Text_upload_num = g_seekWidgetByName(self._root,"Text_upload_num")  
    self.Button_upload = g_seekWidgetByName(self._root,"Button_upload",handler(self,self.upLoad))
    self.nodes.Text_no_list_des:setString(g_getStrById(1398))
    self.selectNum = 0
    self.typeIndex = 0
    self.herolist = {}
    self.herosoul = table.clone(g_tabSrc("TAB_HeroSoul"))
	for i,v in ipairs(HeroCache.heroInfo) do
		for n,m in ipairs(self.herosoul)do 
           if m.HeroID == v.configid and v.star == 5 then
	            local cl = table.clone(v)
				cl.select = false
				table.insert(self.herolist, cl)
           end 
		end 
	end 
	self.Button_types = {}
	for i=1,6 do
		self.Button_types[i] = g_seekWidgetByName(self._root,"Button_type_"..i,handler(self,self.drawHeroList))
		self.Button_types[i].raceType = i
	end
	self:drawText()
    self:drawHeroList(self.nodes.Button_type_6)
end 

function UIHeroUploadSelect:upLoad( ... )
	-- print("上传")
	if self.selectNum > 0 then 
       local data = {}
       local selectData = {}
       for i,v in ipairs(self.herolist) do 
          if v.select == true then 
              local HeroRace = g_tab("TAB_Hero", v.configid, 'HeroRace')
	          if selectData[HeroRace] then 
	          	  table.insert(selectData[HeroRace].heroidList,v.id)
	          	  table.insert(selectData[HeroRace].actId,v.configid)
	              selectData[HeroRace].typeNums = selectData[HeroRace].typeNums + 1
	          else
	         	 local dataList = v
	         	 local configid = HeroRace + 10020
	          	  dataList.typeNums = 1
	          	  dataList.selectId = configid
	          	  dataList.actId = {}
	          	  table.insert(dataList.actId,v.configid)
	          	  dataList.heroidList = {}
	          	  table.insert(dataList.heroidList,v.id)
	          	  selectData[HeroRace] = dataList
	          end
          end 
       end
       for k,v in pairs(selectData) do
       	   table.insert(data, v)
       end
       g_openDlgWithName("UIHeroUploadConfirm",DlgManager._window,{data = data})
    else
       g_openTips(g_getStrById(1421))
	end 
end


function UIHeroUploadSelect:drawText( ... )
    self.Text_upload_num:setString(string.format(g_getStrById(349), self.selectNum,self.maxNum))
end

function UIHeroUploadSelect:drawList(sender)
	-- print("绘制列表")
   	self:stopAllActions()
	self.ListView_goods:removeAllChildren()
	local newdata = {}
	for i,v in ipairs(self.herolist) do 
       if g_tab("TAB_Hero", v.configid, 'HeroRace') == sender then
		    table.insert(newdata, v)
	   end
	end 
	if sender == 6 then
       newdata = self.herolist
	end 
	table.sort(self.herolist,function (a,b)
		return a.configid < b.configid
	end)
	if #newdata > 0 then 
       self.nodes.Image_no_list:hide()
    else
       self.nodes.Image_no_list:show()
	end
	local args = {
	    parentUI = self, -- 父节点
	    listView = self.ListView_goods, -- 列表
	    num = 5, --每行多少列
	    datas = newdata, --所有数据
	    item = self.Panel_item_hero, -- 需要多次创建的控件
	    updateFunc = handler(self,self.listItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = 25 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args)
end

function UIHeroUploadSelect:touchItem( ... )
	g_showListTips(2029)
end

function UIHeroUploadSelect:touchIsUsed(sender)
	g_openDlgWithName("UISureAgainUnloads",DlgManager._border,{heroids = {sender.data.id},callfun = function ( ... )
		 self.selectNum = self.selectNum + 1
	     self:drawText()
        for i,v in ipairs(self.herolist) do 
      	  local data = {}
      	  if sender.data.id == v.id then 
            v.select = true
            data = v
            self.herolist[i] = data
            break
      	  end  
        end 
		 self:drawList(self.typeIndex)
	end})
end

function UIHeroUploadSelect:touchUsed(sender)
   if sender.data.select then 
      -- print("取消")
      local Image_choose = sender.panel:getChildren()[2]:hide()
	  local Image_choose = sender.panel:getChildren()[3]:hide()
	  self.selectNum = self.selectNum - 1
	  self:drawText()
      for i,v in ipairs(self.herolist) do 
      	 local data = {}
      	 if sender.data.id == v.id then 
            v.select = false
            data = v
            self.herolist[i] = data
            break
      	 end  
      end 
   else
   	  if self.selectNum >= self.maxNum then 
	      g_openTips(g_getStrById(4781))
	      return
      end 
      -- print("选中")
	  local Image_choose = sender.panel:getChildren()[2]:show()
	  local Image_choose = sender.panel:getChildren()[3]:show()
	  self.selectNum = self.selectNum + 1
	  self:drawText()
      for i,v in ipairs(self.herolist) do 
      	 local data = {}
      	 if sender.data.id == v.id then 
            v.select = true
            data = v
            self.herolist[i] = data
            break
      	 end  
      end 
   end 
end

function UIHeroUploadSelect:listItem(panel)
	local Panel_hero = panel:getChildren()[1]
	local Image_cover = panel:getChildren()[2]:hide()
	local Image_choose = panel:getChildren()[3]:hide()
	local Image_lock = panel:getChildren()[4]:hide()
	Panel_hero.item = G_ItemAll:icon({configid = panel.data.configid, netData = panel.data})
	Panel_hero:addChild(Panel_hero.item)
	if panel.data.select then 
       	local Image_cover = panel:getChildren()[2]:show()
	    local Image_choose = panel:getChildren()[3]:show()
	else
        local Image_cover = panel:getChildren()[2]:hide()
	    local Image_choose = panel:getChildren()[3]:hide()
	end
	if UISureAgainUnloads:GcheckSureAgain({panel.data.id}) and panel.data.id ~= g_player.ready_prophet_heroid then
        Panel_hero.item:show_Image_lock()
        Panel_hero.data = panel.data
        Panel_hero.panel = panel
		self:addTouchEventListenerWithType(Panel_hero,handler(self,self.touchIsUsed))
		return
	end
	if panel.data.id == g_player.ready_prophet_heroid then 
        Panel_hero.item:show_Image_lock()
		self:addTouchEventListenerWithType(Panel_hero,handler(self,self.touchItem))
		return
	end
    Panel_hero.data = panel.data
    Panel_hero.panel = panel
	self:addTouchEventListenerWithType(Panel_hero,handler(self,self.touchUsed))
end

function UIHeroUploadSelect:drawHeroList(sender)
	if sender.raceType == self.typeIndex then
		return
	end
	for i=1,6 do
		if sender.raceType == i then 
            g_seekWidgetByName(self.nodes['Button_type_'..i], 'Image_select'):show()
		else
            g_seekWidgetByName(self.nodes['Button_type_'..i], 'Image_select'):hide()
		end
	end
	self.typeIndex = sender.raceType
	self:drawList(sender.raceType)
end

function UIHeroUploadSelect:closeUi( ... )
	self:close()
end

return UIHeroUploadSelect